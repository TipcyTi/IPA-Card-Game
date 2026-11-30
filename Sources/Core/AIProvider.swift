import Combine
import Foundation
import Security

// MARK: - Settings

struct AISettings {
    var enabled = true
    var baseURL = "https://api.openai.com/v1"
    var model = "gpt-4o-mini"
    var apiKey = ""
}

enum AISettingsStore {
    private static let enabledKey = "youyou.ai.enabled"
    private static let baseKey = "youyou.ai.base"
    private static let modelKey = "youyou.ai.model"
    private static let secretAccount = "openai.api.key"

    static func load() -> AISettings {
        let defaults = UserDefaults.standard
        var settings = AISettings()
        if defaults.object(forKey: enabledKey) != nil {
            settings.enabled = defaults.bool(forKey: enabledKey)
        }
        if let base = defaults.string(forKey: baseKey), !base.isEmpty {
            settings.baseURL = base
        }
        if let model = defaults.string(forKey: modelKey), !model.isEmpty {
            settings.model = model
        }
        settings.apiKey = SecretStore.read(account: secretAccount) ?? ""
        return settings
    }

    static func save(_ settings: AISettings) {
        let defaults = UserDefaults.standard
        defaults.set(settings.enabled, forKey: enabledKey)
        defaults.set(settings.baseURL, forKey: baseKey)
        defaults.set(settings.model, forKey: modelKey)
        SecretStore.save(settings.apiKey, account: secretAccount)
    }
}

// MARK: - Secret storage

enum SecretStore {
    private static let service = "com.tipcyti.youyoucards.apikey"

    private static var folder: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let url = base.appendingPathComponent("YouyouCards", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private static func fileURL(_ account: String) -> URL {
        let safe = account.replacingOccurrences(of: "/", with: "-")
        return folder.appendingPathComponent("k-\(safe).sec")
    }

    static func save(_ value: String, account: String) {
        guard !value.isEmpty else {
            delete(account: account)
            return
        }
        if keychainSave(value, account: account) {
            try? FileManager.default.removeItem(at: fileURL(account))
        } else {
            keychainDelete(account: account)
            if let data = value.data(using: .utf8) {
                try? data.write(to: fileURL(account), options: [.atomic, .completeFileProtection])
            }
        }
    }

    static func read(account: String) -> String? {
        if let value = keychainRead(account: account) { return value }
        guard let data = try? Data(contentsOf: fileURL(account)) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func delete(account: String) {
        keychainDelete(account: account)
        try? FileManager.default.removeItem(at: fileURL(account))
    }

    private static func keychainSave(_ value: String, account: String) -> Bool {
        guard let data = value.data(using: .utf8) else { return false }
        keychainDelete(account: account)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]
        return SecItemAdd(query as CFDictionary, nil) == errSecSuccess
    }

    private static func keychainRead(account: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    private static func keychainDelete(account: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        _ = SecItemDelete(query as CFDictionary)
    }
}

// MARK: - OpenAI protocol client

@MainActor
final class AIAdvisor: ObservableObject {
    @Published var settings: AISettings {
        didSet { AISettingsStore.save(settings) }
    }
    @Published private(set) var online = false
    @Published private(set) var lastLatency: Double = 0
    @Published private(set) var lastNote = ""

    private let session: URLSession

    init() {
        self.settings = AISettingsStore.load()
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 12
        configuration.timeoutIntervalForResource = 18
        configuration.waitsForConnectivity = false
        configuration.httpAdditionalHeaders = ["User-Agent": "YouyouCards/1.0 (iOS)"]
        self.session = URLSession(configuration: configuration)
    }

    /// Ask the connected model for a short, validated plan for this shop round.
    func decide(match: Match, player index: Int) async -> AICommand? {
        guard settings.enabled, !settings.apiKey.isEmpty else {
            online = false
            return nil
        }
        guard let url = Self.chatURL(base: settings.baseURL) else {
            lastNote = "url"
            online = false
            return nil
        }

        let payload = Self.makePayload(match: match, player: index)
        guard let payloadData = try? JSONEncoder().encode(payload),
              let payloadText = String(data: payloadData, encoding: .utf8) else { return nil }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(settings.apiKey)", forHTTPHeaderField: "Authorization")

        let body: [String: Any] = [
            "model": settings.model,
            "messages": [
                ["role": "system", "content": Self.systemPrompt],
                ["role": "user", "content": "局面:\(payloadText)"]
            ],
            "temperature": 0.6,
            "max_tokens": 160
        ]
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)

        let started = Date()
        do {
            let (data, response) = try await session.data(for: request)
            lastLatency = Date().timeIntervalSince(started)
            guard let http = response as? HTTPURLResponse else {
                online = false
                lastNote = "noresponse"
                return nil
            }
            guard (200..<300).contains(http.statusCode) else {
                online = false
                lastNote = "http\(http.statusCode)"
                return nil
            }
            guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let choices = object["choices"] as? [[String: Any]],
                  let message = choices.first?["message"] as? [String: Any],
                  let content = message["content"] as? String else {
                online = false
                lastNote = "empty"
                return nil
            }
            online = true
            lastNote = ""
            return Self.parse(content)
        } catch {
            online = false
            lastLatency = Date().timeIntervalSince(started)
            lastNote = Self.describe(error)
            return nil
        }
    }

    // MARK: Prompt

    private static let systemPrompt = """
    你是手游《穿越火线》悠悠牌模式的 AI 指挥官，正在与玩家 1v1 自动对战。
    规则要点：
    - 每回合商店卖 4 张牌，用金币购买；金币留到下一回合有上限 3 的利息。
    - 角色上阵最多 6 个，可装备 1 把武器、2 件道具、1 个投掷物。
    - 三张同名同品质角色自动合成高一阶角色（绿<蓝<紫<橙<金）。
    - 阵营养成：保卫者加护甲、潜伏者阵亡增益、幽灵召唤终结者、谍报挨打成长、审判开战打击。
    - 战斗自动进行，存活方按品质对对手造成血量伤害。
    请根据局面做出本回合最优决策：是否升级商店等级(level_up)、是否刷新(reroll)、买哪几张(shop 里的 index)。
    优先成阵营养成、补齐装备、把握三连合成；血量低时保守，血量高时升级。
    只输出一行 JSON，不要任何解释：
    {"level_up":false,"reroll":false,"buy":[0,2],"faction":"潜伏者"}
    faction 取值：保卫者/潜伏者/幽灵/谍报/审判，也可为 null。
    """

    static func makePayload(match: Match, player index: Int) -> AIStatePayload {
        let state = match.players[index]
        let opponent = match.players[1 - index]
        var board: [String] = []
        for (slot, unit) in state.board.enumerated() {
            guard let unit = unit else { continue }
            let profile = unit.profile()
            let faction = unit.faction?.title ?? ""
            board.append("\(slot):\(unit.name) \(unit.quality.numeral) \(faction) \(profile.atk)/\(profile.maxHP) \(traitMarks(profile.traits))")
        }
        var hand: [String] = []
        for card in state.hand {
            hand.append("\(card.def.name) \(card.quality.numeral) \(card.def.kind.title)")
        }
        var shop: [AIShopItem] = []
        for (offerIndex, offer) in state.shop.enumerated() {
            guard let card = offer else { continue }
            shop.append(
                AIShopItem(
                    index: offerIndex,
                    name: card.def.name,
                    kind: card.def.kind.title,
                    quality: card.quality.numeral,
                    atk: card.def.atk,
                    hp: card.def.hp,
                    cost: card.price,
                    faction: card.def.faction?.title
                )
            )
        }
        var bonds: [String] = []
        var counts: [Faction: Int] = [:]
        for unit in state.units {
            if let faction = unit.faction {
                counts[faction, default: 0] += 1
            }
        }
        for (faction, count) in counts where count >= 2 {
            bonds.append("\(faction.title)x\(count)")
        }
        return AIStatePayload(
            round: match.round,
            hp: state.hp,
            enemyHP: opponent.hp,
            gold: state.gold,
            level: state.level,
            boardLimit: state.boardLimit,
            board: board,
            hand: hand,
            shop: shop,
            bonds: bonds
        )
    }

    private static func traitMarks(_ traits: Set<Trait>) -> String {
        traits.map { $0.mark }.sorted().joined()
    }

    // MARK: Parsing

    static func parse(_ content: String) -> AICommand? {
        guard let start = content.firstIndex(of: "{"),
              let end = content.lastIndex(of: "}"),
              start <= end else { return nil }
        let json = String(content[start...end])
        guard let data = json.data(using: .utf8),
              let raw = try? JSONDecoder().decode(AIRawReply.self, from: data) else { return nil }

        var command = AICommand()
        command.levelUp = raw.level_up ?? false
        command.reroll = raw.reroll ?? false
        command.buy = (raw.buy ?? []).filter { $0 >= 0 && $0 < ShopTable.shopSize }
        if let faction = raw.faction {
            command.faction = Faction.allCases.first { $0.title == faction || $0.rawValue == faction }
        }
        return command
    }

    static func chatURL(base: String) -> URL? {
        var value = base.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return nil }
        let lower = value.lowercased()
        if !lower.hasPrefix("http://") && !lower.hasPrefix("https://") {
            value = "https://" + value
        }
        while value.hasSuffix("/") { value.removeLast() }
        if value.lowercased().hasSuffix("/chat/completions") {
            return URL(string: value)
        }
        return URL(string: value + "/chat/completions")
    }

    static func describe(_ error: Error) -> String {
        if let error = error as? URLError {
            switch error.code {
            case .notConnectedToInternet: return "offline"
            case .timedOut: return "timeout"
            case .cannotFindHost: return "dns"
            case .cannotConnectToHost: return "connect"
            case .secureConnectionFailed, .serverCertificateUntrusted: return "tls"
            default: return "net-\(error.code.rawValue)"
            }
        }
        return "error"
    }
}

// MARK: - Payload

struct AIStatePayload: Codable {
    var round: Int
    var hp: Int
    var enemyHP: Int
    var gold: Int
    var level: Int
    var boardLimit: Int
    var board: [String]
    var hand: [String]
    var shop: [AIShopItem]
    var bonds: [String]
}

struct AIShopItem: Codable {
    var index: Int
    var name: String
    var kind: String
    var quality: String
    var atk: Int
    var hp: Int
    var cost: Int
    var faction: String?
}

private struct AIRawReply: Decodable {
    var level_up: Bool?
    var reroll: Bool?
    var buy: [Int]?
    var faction: String?
}
