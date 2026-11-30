import Foundation

// MARK: - Shop

enum GameEngine {
    static func makeShop(level: Int, owned: [String], rng: inout SeededGenerator) -> [CardInstance?] {
        var offers = [CardInstance?](repeating: nil, count: ShopTable.shopSize)
        for index in offers.indices {
            offers[index] = makeOffer(level: level, owned: owned, rng: &rng)
        }
        return offers
    }

    static func makeOffer(level: Int, owned: [String], rng: inout SeededGenerator) -> CardInstance {
        let kindRoll = rng.int(1...100)
        let kind: CardKind
        switch kindRoll {
        case 1...55:
            kind = .character
        case 56...70:
            kind = .weapon
        case 71...85:
            kind = .item
        case 86...95:
            kind = .throwable
        default:
            kind = .consumable
        }

        var quality = rollQuality(level: level, rng: &rng)
        if kind == .consumable {
            quality = .green
        }

        let definition: CardDef
        if kind == .character, !owned.isEmpty, rng.chance(38) {
            definition = Catalog.def(rng.pick(owned) ?? Catalog.characters[0].id)
        } else {
            let pool = Catalog.pool(for: kind)
            definition = rng.pick(pool) ?? Catalog.characters[0]
        }
        return CardInstance(defID: definition.id, quality: quality)
    }

    static func rollQuality(level: Int, rng: inout SeededGenerator) -> Quality {
        let weights = ShopTable.weights(level: level)
        var roll = rng.int(1...100)
        for (index, weight) in weights.enumerated() {
            roll -= weight
            if roll <= 0 {
                return Quality(rawValue: index) ?? .green
            }
        }
        return .green
    }
}

// MARK: - Match mutations

extension Match {
    static func newGame(seed: UInt64 = 0x5EED_2026) -> Match {
        var match = Match(seed: seed)
        match.players[0].gold = 0
        match.players[1].gold = 0
        match.players[0].level = 2
        match.players[1].level = 2
        match.startRound()
        return match
    }

    mutating func startRound() {
        phase = .prep
        isPVE = (round == 4 || round == 8)
        for index in players.indices {
            var state = players[index]
            state.gold += income(for: index)
            state.shop = GameEngine.makeShop(level: state.level, owned: ownedCharacterIDs(for: index), rng: &rng)
            if round == 1 {
                Match.ensureOpeningShop(shop: &state.shop, rng: &rng)
            }
            players[index] = state
        }
        lastWinner = nil
        lastDamage = 0
        lastNote = nil
    }

    func income(for index: Int) -> Int {
        let state = players[index]
        var total = 5
        total += min(3, state.gold / 10)
        if state.streak > 0 {
            total += 1
        }
        let goldTraits = state.units.filter { $0.profile().traits.contains(.income) }.count
        total += min(3, goldTraits)
        return total
    }

    func levelUpCost(for index: Int) -> Int {
        ShopTable.levelCost(from: players[index].level)
    }

    func ownedCharacterIDs(for index: Int) -> [String] {
        var ids: [String] = []
        for unit in players[index].units {
            ids.append(unit.defID)
        }
        for card in players[index].hand where Catalog.isCharacter(card.defID) {
            ids.append(card.defID)
        }
        return ids
    }

    private static func ensureOpeningShop(shop: inout [CardInstance?], rng: inout SeededGenerator) {
        let present = shop.compactMap { $0 }.filter { $0.def.kind == .character }.count
        var needed = max(0, 2 - present)
        guard needed > 0 else { return }
        for index in shop.indices where needed > 0 {
            if shop[index]?.def.kind == .character { continue }
            guard let definition = rng.pick(Catalog.characters) else { break }
            shop[index] = CardInstance(defID: definition.id, quality: .green)
            needed -= 1
        }
    }

    mutating func levelUp(player index: Int) -> Bool {
        let state = players[index]
        let cost = ShopTable.levelCost(from: state.level)
        guard state.level < ShopTable.maxLevel, cost > 0, state.gold >= cost else { return false }
        players[index].gold -= cost
        players[index].level += 1
        return true
    }

    mutating func reroll(player index: Int, free: Bool = false) -> Bool {
        let cost = free ? 0 : ShopTable.rerollCost
        guard players[index].gold >= cost else { return false }
        let level = players[index].level
        let owned = ownedCharacterIDs(for: index)
        players[index].gold -= cost
        players[index].shop = GameEngine.makeShop(level: level, owned: owned, rng: &rng)
        return true
    }

    mutating func buy(offer index: Int, player playerIndex: Int) -> Bool {
        guard players[playerIndex].shop.indices.contains(index) else { return false }
        guard let card = players[playerIndex].shop[index] else { return false }
        guard players[playerIndex].gold >= card.price else { return false }
        guard players[playerIndex].hand.count < ShopTable.handLimit else { return false }

        players[playerIndex].gold -= card.price
        players[playerIndex].shop[index] = nil
        players[playerIndex].hand.append(card)
        mergeCards(player: playerIndex)
        return true
    }

    mutating func deploy(cardID: UUID, slot: Int, player playerIndex: Int) -> Bool {
        guard players[playerIndex].hand.contains(where: { $0.id == cardID }) else { return false }
        guard let handIndex = players[playerIndex].hand.firstIndex(where: { $0.id == cardID }) else { return false }
        let card = players[playerIndex].hand[handIndex]
        guard Catalog.isCharacter(card.defID) else { return false }
        guard (0..<6).contains(slot), players[playerIndex].board[slot] == nil else { return false }
        guard players[playerIndex].boardCount < players[playerIndex].boardLimit else { return false }

        players[playerIndex].hand.remove(at: handIndex)
        players[playerIndex].board[slot] = Unit(card: card)
        mergeCards(player: playerIndex)
        return true
    }

    mutating func equip(cardID: UUID, slot: Int, player playerIndex: Int) -> Bool {
        guard let handIndex = players[playerIndex].hand.firstIndex(where: { $0.id == cardID }) else { return false }
        let card = players[playerIndex].hand[handIndex]
        guard (0..<6).contains(slot), var unit = players[playerIndex].board[slot] else { return false }

        switch card.def.kind {
        case .weapon:
            guard unit.weapon == nil else { return false }
            unit.weapon = card
        case .item:
            guard unit.items.count < 2 else { return false }
            unit.items.append(card)
        case .throwable:
            guard unit.throwable == nil else { return false }
            unit.throwable = card
        default:
            return false
        }

        players[playerIndex].hand.remove(at: handIndex)
        players[playerIndex].board[slot] = unit
        return true
    }

    mutating func moveUnit(from: Int, to: Int, player playerIndex: Int) -> Bool {
        guard (0..<6).contains(from), (0..<6).contains(to), from != to else { return false }
        guard players[playerIndex].board[from] != nil else { return false }
        guard players[playerIndex].board[to] == nil else { return false }
        players[playerIndex].board[to] = players[playerIndex].board[from]
        players[playerIndex].board[from] = nil
        return true
    }

    mutating func sell(cardID: UUID, player playerIndex: Int) -> Bool {
        guard let handIndex = players[playerIndex].hand.firstIndex(where: { $0.id == cardID }) else { return false }
        let card = players[playerIndex].hand[handIndex]
        players[playerIndex].hand.remove(at: handIndex)
        players[playerIndex].gold += card.price
        return true
    }

    mutating func sell(slot: Int, player playerIndex: Int) -> Bool {
        guard (0..<6).contains(slot), let unit = players[playerIndex].board[slot] else { return false }
        players[playerIndex].board[slot] = nil

        var refund = unit.quality.cost
        if let weapon = unit.weapon {
            refund += weapon.price
        }
        for item in unit.items {
            refund += item.price
        }
        if let throwable = unit.throwable {
            refund += throwable.price
        }
        players[playerIndex].gold += refund
        return true
    }

    mutating func useConsumable(cardID: UUID, slot: Int?, player playerIndex: Int) -> Bool {
        guard let handIndex = players[playerIndex].hand.firstIndex(where: { $0.id == cardID }) else { return false }
        let card = players[playerIndex].hand[handIndex]
        guard let effect = card.def.consumable else { return false }

        switch effect {
        case .gold:
            players[playerIndex].gold += 3
        case .reroll:
            players[playerIndex].gold += ShopTable.rerollCost
        case .supply:
            guard players[playerIndex].hand.count < ShopTable.handLimit else { return false }
            let level = players[playerIndex].level
            let owned = ownedCharacterIDs(for: playerIndex)
            players[playerIndex].hand.append(GameEngine.makeOffer(level: level, owned: owned, rng: &rng))
        case .copy:
            var sourcePool: [CardInstance] = players[playerIndex].hand.filter { Catalog.isCharacter($0.defID) }
            for unit in players[playerIndex].units {
                sourcePool.append(CardInstance(defID: unit.defID, quality: unit.quality))
            }
            guard let source = rng.pick(sourcePool) else { return false }
            guard players[playerIndex].hand.count < ShopTable.handLimit else { return false }
            var copy = CardInstance(defID: source.defID, quality: source.quality)
            copy.bonusATK = 0
            copy.bonusHP = 0
            players[playerIndex].hand.append(copy)
            mergeCards(player: playerIndex)
        case .atk:
            guard let slot = slot, (0..<6).contains(slot), var unit = players[playerIndex].board[slot] else { return false }
            unit.atk += 2
            players[playerIndex].board[slot] = unit
        case .hp:
            guard let slot = slot, (0..<6).contains(slot), var unit = players[playerIndex].board[slot] else { return false }
            unit.hp += 6
            players[playerIndex].board[slot] = unit
        }

        if let index = players[playerIndex].hand.firstIndex(where: { $0.id == cardID }) {
            players[playerIndex].hand.remove(at: index)
        }
        return true
    }

    // MARK: Merge

    mutating func mergeCards(player playerIndex: Int) {
        var safety = 0
        while safety < 24 {
            safety += 1
            guard let plan = mergePlan(player: playerIndex) else { return }
            applyMerge(plan: plan, player: playerIndex)
        }
    }

    private func mergePlan(player playerIndex: Int) -> MergePlan? {
        let state = players[playerIndex]
        var combos = Set<String>()
        for card in state.hand where Catalog.isCharacter(card.defID) {
            combos.insert("\(card.defID)#\(card.quality.rawValue)")
        }
        for unit in state.units {
            combos.insert("\(unit.defID)#\(unit.quality.rawValue)")
        }

        for combo in combos.sorted() {
            let pieces = combo.split(separator: "#")
            guard pieces.count == 2,
                  let qualityRaw = Int(pieces[1]),
                  let quality = Quality(rawValue: qualityRaw),
                  let upgraded = quality.next
            else { continue }
            let defID = String(pieces[0])

            let handMatches = state.hand.filter { $0.defID == defID && $0.quality == quality }
            let boardMatches = state.units.filter { $0.defID == defID && $0.quality == quality }
            guard handMatches.count + boardMatches.count >= 3 else { continue }

            let bonusATK = (handMatches.map { $0.bonusATK } + boardMatches.map { _ in 0 }).max() ?? 0
            let bonusHP = (handMatches.map { $0.bonusHP } + boardMatches.map { _ in 0 }).max() ?? 0
            return MergePlan(
                defID: defID,
                quality: quality,
                upgraded: upgraded,
                handIDs: handMatches.map { $0.id },
                boardSlots: boardMatches.compactMap { unit in state.board.firstIndex(where: { $0?.id == unit.id }) },
                bonusATK: bonusATK,
                bonusHP: bonusHP
            )
        }
        return nil
    }

    private mutating func applyMerge(plan: MergePlan, player playerIndex: Int) {
        var remainingHandIDs = plan.handIDs
        var remainingSlots = plan.boardSlots
        var usedBoardSlot: Int?
        var equipmentGained: [CardInstance] = []
        var consumed = 0
        var newBonusATK = plan.bonusATK
        var newBonusHP = plan.bonusHP

        while consumed < 3 {
            if let id = remainingHandIDs.first {
                remainingHandIDs.removeFirst()
                if let index = players[playerIndex].hand.firstIndex(where: { $0.id == id }) {
                    let card = players[playerIndex].hand[index]
                    newBonusATK = max(newBonusATK, card.bonusATK)
                    newBonusHP = max(newBonusHP, card.bonusHP)
                    players[playerIndex].hand.remove(at: index)
                    consumed += 1
                    continue
                }
            }
            if let slot = remainingSlots.first {
                remainingSlots.removeFirst()
                if let unit = players[playerIndex].board[slot] {
                    if let weapon = unit.weapon { equipmentGained.append(weapon) }
                    equipmentGained.append(contentsOf: unit.items)
                    if let throwable = unit.throwable { equipmentGained.append(throwable) }
                    players[playerIndex].board[slot] = nil
                    if usedBoardSlot == nil { usedBoardSlot = slot }
                    consumed += 1
                    continue
                }
            }
            break
        }

        guard consumed == 3 else { return }

        var upgradedCard = CardInstance(defID: plan.defID, quality: plan.upgraded)
        upgradedCard.bonusATK = newBonusATK
        upgradedCard.bonusHP = newBonusHP

        if let slot = usedBoardSlot {
            players[playerIndex].board[slot] = Unit(card: upgradedCard)
        } else if players[playerIndex].hand.count < ShopTable.handLimit {
            players[playerIndex].hand.append(upgradedCard)
        } else if let empty = players[playerIndex].firstEmptySlot() {
            players[playerIndex].board[empty] = Unit(card: upgradedCard)
        }

        for equipment in equipmentGained {
            if players[playerIndex].hand.count < ShopTable.handLimit {
                players[playerIndex].hand.append(equipment)
            } else {
                players[playerIndex].gold += equipment.price
            }
        }
    }

    // MARK: Round resolution

    mutating func concludeRound(winner: Int?, damage: Int) {
        if let winner = winner {
            let loser = 1 - winner
            players[winner].streak += 1
            players[loser].streak = 0
            players[loser].hp = max(0, players[loser].hp - damage)
            lastWinner = winner
            lastDamage = damage
        } else {
            lastWinner = nil
            lastDamage = 0
        }

        if players[0].hp <= 0 || players[1].hp <= 0 {
            phase = .result
        } else {
            round += 1
            startRound()
        }
    }

    mutating func grantPVEReward(player index: Int) {
        guard players[index].hand.count < ShopTable.handLimit else { return }
        let level = round >= 8 ? min(6, players[index].level + 1) : players[index].level
        let owned = ownedCharacterIDs(for: index)
        players[index].hand.append(GameEngine.makeOffer(level: level, owned: owned, rng: &rng))
    }
}

// MARK: - Merge support

struct MergePlan {
    let defID: String
    let quality: Quality
    let upgraded: Quality
    let handIDs: [UUID]
    let boardSlots: [Int]
    let bonusATK: Int
    let bonusHP: Int
}
