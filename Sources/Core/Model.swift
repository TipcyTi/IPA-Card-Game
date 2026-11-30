import Foundation

// MARK: - Quality

enum Quality: Int, CaseIterable, Comparable, Identifiable {
    case green = 0
    case blue = 1
    case purple = 2
    case orange = 3
    case gold = 4

    var id: Int { rawValue }

    var numeral: String {
        switch self {
        case .green: return "I"
        case .blue: return "II"
        case .purple: return "III"
        case .orange: return "IV"
        case .gold: return "V"
        }
    }

    var cost: Int {
        switch self {
        case .green: return 1
        case .blue: return 2
        case .purple: return 3
        case .orange: return 4
        case .gold: return 0
        }
    }

    /// Damage this card converts into when it survives a won round.
    var threat: Int {
        switch self {
        case .green: return 2
        case .blue: return 3
        case .purple: return 5
        case .orange: return 7
        case .gold: return 10
        }
    }

    var atkBonus: Int {
        switch self {
        case .green: return 0
        case .blue: return 2
        case .purple: return 4
        case .orange: return 7
        case .gold: return 11
        }
    }

    var hpBonus: Int {
        switch self {
        case .green: return 0
        case .blue: return 4
        case .purple: return 9
        case .orange: return 16
        case .gold: return 26
        }
    }

    var isPurchasable: Bool { self != .gold }

    var next: Quality? {
        switch self {
        case .green: return .blue
        case .blue: return .purple
        case .purple: return .orange
        case .orange: return .gold
        case .gold: return nil
        }
    }

    static func < (lhs: Quality, rhs: Quality) -> Bool { lhs.rawValue < rhs.rawValue }
}

// MARK: - Faction

enum Faction: String, CaseIterable, Identifiable {
    case guardian
    case infiltrator
    case ghost
    case intel
    case eye

    var id: String { rawValue }

    var title: String {
        switch self {
        case .guardian: return "保卫者"
        case .infiltrator: return "潜伏者"
        case .ghost: return "幽灵"
        case .intel: return "谍报"
        case .eye: return "审判"
        }
    }

    var mark: String {
        switch self {
        case .guardian: return "保"
        case .infiltrator: return "潜"
        case .ghost: return "幽"
        case .intel: return "谍"
        case .eye: return "审"
        }
    }
}

// MARK: - Card kind

enum CardKind: String, CaseIterable {
    case character
    case weapon
    case item
    case throwable
    case consumable

    var title: String {
        switch self {
        case .character: return "角色"
        case .weapon: return "武器"
        case .item: return "道具"
        case .throwable: return "投掷物"
        case .consumable: return "消耗"
        }
    }

    var symbol: String {
        switch self {
        case .character: return "person.fill"
        case .weapon: return "scope"
        case .item: return "shield.fill"
        case .throwable: return "flame.fill"
        case .consumable: return "bolt.fill"
        }
    }
}

// MARK: - Traits

enum Trait: String, CaseIterable, Identifiable {
    case pierce
    case rapid
    case shield
    case heal
    case thorns
    case execute
    case dodge
    case summon
    case drain
    case lastWord
    case income
    case growth
    case quick
    case splash
    case burn
    case stun

    var id: String { rawValue }

    var mark: String {
        switch self {
        case .pierce: return "透"
        case .rapid: return "连"
        case .shield: return "盾"
        case .heal: return "医"
        case .thorns: return "反"
        case .execute: return "终"
        case .dodge: return "隐"
        case .summon: return "召"
        case .drain: return "吸"
        case .lastWord: return "遗"
        case .income: return "金"
        case .growth: return "成"
        case .quick: return "快"
        case .splash: return "溅"
        case .burn: return "燃"
        case .stun: return "晕"
        }
    }

    var title: String {
        switch self {
        case .pierce: return "穿透"
        case .rapid: return "连射"
        case .shield: return "护盾"
        case .heal: return "医疗"
        case .thorns: return "反击"
        case .execute: return "终结"
        case .dodge: return "隐匿"
        case .summon: return "召唤"
        case .drain: return "吸血"
        case .lastWord: return "遗言"
        case .income: return "理财"
        case .growth: return "成长"
        case .quick: return "快手"
        case .splash: return "溅射"
        case .burn: return "燃烧"
        case .stun: return "眩晕"
        }
    }
}

// MARK: - Effects

enum ThrowableEffect: String, CaseIterable {
    case grenade
    case flash
    case smoke
    case molotov
    case c4
    case shock

    var title: String {
        switch self {
        case .grenade: return "破片手雷"
        case .flash: return "闪光弹"
        case .smoke: return "烟雾弹"
        case .molotov: return "燃烧瓶"
        case .c4: return "C4"
        case .shock: return "震撼弹"
        }
    }
}

enum ConsumableEffect: String, CaseIterable {
    case gold
    case atk
    case hp
    case copy
    case reroll
    case supply

    var title: String {
        switch self {
        case .gold: return "金币袋"
        case .atk: return "强化血清"
        case .hp: return "战术手册"
        case .copy: return "复制卡"
        case .reroll: return "刷新券"
        case .supply: return "补给箱"
        }
    }
}

// MARK: - Card definition

struct CardDef: Identifiable, Hashable {
    let id: String
    let name: String
    let kind: CardKind
    let faction: Faction?
    let atk: Int
    let hp: Int
    let armor: Int
    let shield: Int
    let trait: Trait?
    let throwEffect: ThrowableEffect?
    let consumable: ConsumableEffect?
    let tokenOnly: Bool

    init(
        id: String,
        name: String,
        kind: CardKind,
        faction: Faction? = nil,
        atk: Int = 0,
        hp: Int = 0,
        armor: Int = 0,
        shield: Int = 0,
        trait: Trait? = nil,
        throwEffect: ThrowableEffect? = nil,
        consumable: ConsumableEffect? = nil,
        tokenOnly: Bool = false
    ) {
        self.id = id
        self.name = name
        self.kind = kind
        self.faction = faction
        self.atk = atk
        self.hp = hp
        self.armor = armor
        self.shield = shield
        self.trait = trait
        self.throwEffect = throwEffect
        self.consumable = consumable
        self.tokenOnly = tokenOnly
    }
}

// MARK: - Owned card

struct CardInstance: Identifiable, Hashable {
    var id = UUID()
    var defID: String
    var quality: Quality
    var bonusATK = 0
    var bonusHP = 0

    var def: CardDef { Catalog.def(defID) }

    var price: Int {
        def.kind == .consumable ? 1 : quality.cost
    }
}

// MARK: - Unit on the board

struct Unit: Identifiable, Hashable {
    var id = UUID()
    var defID: String
    var quality: Quality
    var atk: Int
    var hp: Int
    var weapon: CardInstance?
    var items: [CardInstance] = []
    var throwable: CardInstance?

    var def: CardDef { Catalog.def(defID) }
    var name: String { def.name }
    var faction: Faction? { def.faction }

    init(card: CardInstance) {
        let definition = Catalog.def(card.defID)
        self.defID = card.defID
        self.quality = card.quality
        self.atk = definition.atk + card.quality.atkBonus + card.bonusATK
        self.hp = definition.hp + card.quality.hpBonus + card.bonusHP
    }

    func profile() -> UnitProfile {
        var profile = UnitProfile(
            atk: atk,
            maxHP: hp,
            armor: def.armor,
            shield: def.shield,
            traits: []
        )
        if let trait = def.trait {
            profile.traits.insert(trait)
        }
        if let weapon = weapon {
            let definition = Catalog.def(weapon.defID)
            profile.atk += definition.atk + weapon.quality.rawValue
            profile.maxHP += definition.hp + weapon.quality.rawValue * 2
            profile.armor += definition.armor
            profile.shield += definition.shield
            if let trait = definition.trait {
                profile.traits.insert(trait)
            }
        }
        for item in items {
            let definition = Catalog.def(item.defID)
            profile.atk += definition.atk + item.quality.rawValue
            profile.maxHP += definition.hp + item.quality.rawValue * 2
            profile.armor += definition.armor
            profile.shield += definition.shield
            if let trait = definition.trait {
                profile.traits.insert(trait)
            }
        }
        if let throwable = throwable {
            let definition = Catalog.def(throwable.defID)
            profile.atk += definition.atk
            profile.maxHP += definition.hp
            profile.armor += definition.armor
            profile.shield += definition.shield
            if let trait = definition.trait {
                profile.traits.insert(trait)
            }
        }
        return profile
    }

    var equippedCount: Int {
        var count = items.count
        if weapon != nil { count += 1 }
        if throwable != nil { count += 1 }
        return count
    }
}

struct UnitProfile {
    var atk: Int
    var maxHP: Int
    var armor: Int
    var shield: Int
    var traits: Set<Trait>
}

// MARK: - Player state

struct PlayerState {
    var hp = 80
    var gold = 8
    var level = 2
    var streak = 0
    var board: [Unit?] = [Unit?](repeating: nil, count: 6)
    var hand: [CardInstance] = []
    var shop: [CardInstance?] = [CardInstance?](repeating: nil, count: 4)

    var units: [Unit] {
        board.compactMap { $0 }
    }

    var boardCount: Int {
        board.filter { $0 != nil }.count
    }

    var boardLimit: Int { min(6, level) }

    func firstEmptySlot(frontFirst: Bool = true) -> Int? {
        let order = frontFirst ? [0, 1, 2, 3, 4, 5] : [3, 4, 5, 0, 1, 2]
        for slot in order where board[slot] == nil {
            return slot
        }
        return nil
    }
}

// MARK: - Match

enum MatchPhase: String {
    case prep
    case battle
    case result
}

struct Match {
    var round = 1
    var phase: MatchPhase = .prep
    var players: [PlayerState] = [PlayerState(), PlayerState()]
    var rng: SeededGenerator
    var isPVE = false
    var lastWinner: Int?
    var lastDamage = 0
    var lastNote: String?

    init(seed: UInt64 = 0x5EED_2026) {
        self.rng = SeededGenerator(seed: seed)
    }

    var player: PlayerState {
        get { players[0] }
        set { players[0] = newValue }
    }

    var enemy: PlayerState {
        get { players[1] }
        set { players[1] = newValue }
    }
}

// MARK: - Deterministic RNG

struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        self.state = seed == 0 ? 0x9E37_79B9_7F4A_7C15 : seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    mutating func int(_ range: ClosedRange<Int>) -> Int {
        let span = UInt64(range.upperBound - range.lowerBound + 1)
        return range.lowerBound + Int(next() % span)
    }

    mutating func chance(_ percent: Int) -> Bool {
        int(1...100) <= percent
    }

    mutating func pick<T>(_ items: [T]) -> T? {
        guard !items.isEmpty else { return nil }
        return items[int(0...(items.count - 1))]
    }
}
