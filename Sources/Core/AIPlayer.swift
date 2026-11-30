import Foundation

// MARK: - Command

struct AICommand {
    var levelUp = false
    var reroll = false
    var buy: [Int] = []
    var faction: Faction?
}

// MARK: - Opponent brain

enum AIPlayer {
    static func takeTurn(match: inout Match, player index: Int, command: AICommand?) {
        useConsumables(match: &match, player: index)
        let plan = command ?? localPlan(match: match, player: index)

        if plan.levelUp {
            _ = match.levelUp(player: index)
        }
        for offerIndex in plan.buy {
            _ = match.buy(offer: offerIndex, player: index)
        }
        if plan.reroll {
            _ = match.reroll(player: index)
        }

        spendGold(match: &match, player: index, preferred: plan.faction)
        deployAll(match: &match, player: index)
        equipAll(match: &match, player: index)
        useConsumables(match: &match, player: index)
        deployAll(match: &match, player: index)
        arrange(match: &match, player: index)
    }

    // MARK: Local plan

    static func localPlan(match: Match, player index: Int) -> AICommand {
        let state = match.players[index]
        var command = AICommand()
        var gold = state.gold
        let preferred = preferredFaction(state: state)
        command.faction = preferred

        if state.level < ShopTable.maxLevel {
            let cost = ShopTable.levelCost(from: state.level)
            let threshold = match.round <= 3 ? 2 : 5
            let roomOnBoard = state.boardCount < state.boardLimit
            if cost > 0, gold >= cost + threshold, !roomOnBoard {
                command.levelUp = true
                gold -= cost
            }
        }

        var ranked: [(index: Int, score: Int, price: Int)] = []
        for (offerIndex, offer) in state.shop.enumerated() {
            guard let card = offer else { continue }
            let value = score(card: card, state: state, preferred: preferred, round: match.round)
            ranked.append((offerIndex, value, card.price))
        }
        ranked.sort { lhs, rhs in
            let left = Double(lhs.score) / Double(max(1, lhs.price))
            let right = Double(rhs.score) / Double(max(1, rhs.price))
            if left != right { return left > right }
            return lhs.score > rhs.score
        }

        for item in ranked {
            guard gold >= item.price, item.score >= 22 else { continue }
            command.buy.append(item.index)
            gold -= item.price
        }

        if command.buy.isEmpty, gold >= 4, state.hand.count <= 2, match.round <= 5 {
            command.reroll = true
        }
        return command
    }

    static func score(card: CardInstance, state: PlayerState, preferred: Faction?, round: Int) -> Int {
        let definition = card.def
        var value = 20 + card.quality.rawValue * 14
        let boardShort = state.boardCount < state.boardLimit

        switch definition.kind {
        case .character:
            value += 18
            if boardShort { value += 14 }
            if let faction = definition.faction, faction == preferred {
                value += 16
            }
            let copies = state.hand.filter { $0.defID == card.defID }.count
                + state.units.filter { $0.defID == card.defID }.count
            if copies == 2 {
                value += 46
            } else if copies == 1 {
                value += 12
            }
            if let trait = definition.trait, [.income, .execute, .rapid, .drain].contains(trait) {
                value += 8
            }
            if round >= 6 && card.quality < .purple {
                value -= 8
            }
        case .weapon:
            value += 6
            value += state.units.contains(where: { $0.weapon == nil }) ? 16 : -10
        case .item:
            value += 4
            value += state.units.contains(where: { $0.items.count < 2 }) ? 14 : -8
        case .throwable:
            value += 2
            value += state.units.contains(where: { $0.throwable == nil }) ? 12 : -8
        case .consumable:
            value += 4
        }

        if state.units.isEmpty {
            value -= 18
        }
        return value
    }

    static func preferredFaction(state: PlayerState) -> Faction? {
        var counts: [Faction: Int] = [:]
        for unit in state.units {
            if let faction = unit.faction {
                counts[faction, default: 0] += 1
            }
        }
        return counts.max { lhs, rhs in lhs.value < rhs.value }?.key
    }

    // MARK: Spending

    static func spendGold(match: inout Match, player index: Int, preferred: Faction?) {
        var safety = 0
        while safety < 10 {
            safety += 1
            deployAll(match: &match, player: index)
            let state = match.players[index]
            guard state.hand.count < ShopTable.handLimit else { return }

            var candidates: [(index: Int, score: Int)] = []
            for (offerIndex, offer) in state.shop.enumerated() {
                guard let card = offer, card.price <= state.gold else { continue }
                let value = score(card: card, state: state, preferred: preferred, round: match.round)
                if value >= 24 {
                    candidates.append((offerIndex, value))
                }
            }
            guard let best = candidates.max(by: { $0.score < $1.score }) else { return }
            if !match.buy(offer: best.index, player: index) { return }
        }
    }

    // MARK: Board

    static func deployAll(match: inout Match, player index: Int) {
        var safety = 0
        while safety < 8 {
            safety += 1
            let state = match.players[index]
            guard state.boardCount < state.boardLimit else { return }
            guard let slot = state.firstEmptySlot() else { return }
            let characters = state.hand.filter { $0.def.kind == .character }
            guard let best = characters.max(by: { power($0) < power($1) }) else { return }
            if !match.deploy(cardID: best.id, slot: slot, player: index) { return }
        }
    }

    static func power(_ card: CardInstance) -> Int {
        let definition = card.def
        return definition.atk + card.quality.atkBonus
            + (definition.hp + card.quality.hpBonus) / 2
    }

    static func arrange(match: inout Match, player index: Int) {
        var state = match.players[index]
        var units = state.units
        guard units.count > 1 else { return }
        units.sort { $0.hp > $1.hp }

        var board = [Unit?](repeating: nil, count: 6)
        let frontSlots = [0, 1, 2]
        let backSlots = [3, 4, 5]
        var front = 0
        var back = 0
        for unit in units {
            if front < 3 {
                board[frontSlots[front]] = unit
                front += 1
            } else {
                board[backSlots[back]] = unit
                back += 1
            }
        }
        state.board = board
        match.players[index] = state
    }

    // MARK: Equipment

    static func equipAll(match: inout Match, player index: Int) {
        var safety = 0
        while safety < 12 {
            safety += 1
            let state = match.players[index]
            guard let card = state.hand.first(where: {
                $0.def.kind == .weapon || $0.def.kind == .item || $0.def.kind == .throwable
            }) else { return }
            guard let slot = equipTarget(card: card, state: state) else { return }
            if !match.equip(cardID: card.id, slot: slot, player: index) { return }
        }
    }

    static func equipTarget(card: CardInstance, state: PlayerState) -> Int? {
        var bestSlot: Int?
        var bestScore = Int.min
        for (slot, unit) in state.board.enumerated() {
            guard let unit = unit else { continue }
            var value: Int
            switch card.def.kind {
            case .weapon:
                guard unit.weapon == nil else { continue }
                value = unit.profile().atk * 2 + unit.profile().maxHP / 3
            case .item:
                guard unit.items.count < 2 else { continue }
                value = 120 - unit.items.count * 12 + unit.profile().maxHP / 4
            case .throwable:
                guard unit.throwable == nil else { continue }
                value = unit.profile().atk * 2
            default:
                continue
            }
            if value > bestScore {
                bestScore = value
                bestSlot = slot
            }
        }
        return bestSlot
    }

    static func useConsumables(match: inout Match, player index: Int) {
        var safety = 0
        while safety < 8 {
            safety += 1
            let state = match.players[index]
            guard let card = state.hand.first(where: { $0.def.kind == .consumable }) else { return }
            var slot: Int?
            if card.def.consumable == .atk || card.def.consumable == .hp {
                guard let target = bestBuffTarget(state: state) else { return }
                slot = target
            }
            if !match.useConsumable(cardID: card.id, slot: slot, player: index) { return }
        }
    }

    static func bestBuffTarget(state: PlayerState) -> Int? {
        var bestSlot: Int?
        var bestScore = Int.min
        for (slot, unit) in state.board.enumerated() {
            guard let unit = unit else { continue }
            let profile = unit.profile()
            let value = profile.atk * 3 + profile.maxHP
            if value > bestScore {
                bestScore = value
                bestSlot = slot
            }
        }
        return bestSlot
    }
}
