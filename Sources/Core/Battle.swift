import Foundation

// MARK: - Battle unit

struct BattleUnit: Identifiable {
    let id: UUID
    let side: Int
    let slot: Int
    let defID: String
    let name: String
    let faction: Faction?
    let quality: Quality
    var atk: Int
    var hp: Int
    var maxHP: Int
    var armor: Int
    var shield: Int
    var traits: Set<Trait>
    var throwEffect: ThrowableEffect?
    var alive = true
    var hasDodged = false
    var stunned = 0
    var burnTurns = 0
    var burnDamage = 0
    var shieldBroken = false
    var isToken = false
}

// MARK: - Battle event

struct BattleEvent: Identifiable {
    enum Kind: String {
        case bond
        case throwable
        case strike
        case damage
        case heal
        case shield
        case death
        case summon
        case stun
        case tick
    }

    let id = UUID()
    var kind: Kind
    var actorSide: Int?
    var actorSlot: Int?
    var targetSide: Int?
    var targetSlot: Int?
    var amount: Int
    var targetHP: Int
    var targetMaxHP: Int
    var targetShield: Int
    var newDefID: String?
    var newQuality: Int?

    init(
        kind: Kind,
        actorSide: Int? = nil,
        actorSlot: Int? = nil,
        targetSide: Int? = nil,
        targetSlot: Int? = nil,
        amount: Int = 0,
        targetHP: Int = 0,
        targetMaxHP: Int = 0,
        targetShield: Int = 0,
        newDefID: String? = nil,
        newQuality: Int? = nil
    ) {
        self.kind = kind
        self.actorSide = actorSide
        self.actorSlot = actorSlot
        self.targetSide = targetSide
        self.targetSlot = targetSlot
        self.amount = amount
        self.targetHP = targetHP
        self.targetMaxHP = targetMaxHP
        self.targetShield = targetShield
        self.newDefID = newDefID
        self.newQuality = newQuality
    }
}

// MARK: - Outcome

struct BattleOutcome {
    var initial: [BattleUnit]
    var events: [BattleEvent]
    var winner: Int?
    var final: [BattleUnit]
    var damage: Int
    var isPVE = false

    var survivors: [BattleUnit] {
        guard let winner = winner else { return [] }
        return final.filter { $0.side == winner && $0.alive }
    }
}

// MARK: - Engine

enum BattleEngine {
    static func makeUnits(from board: [Unit?], side: Int) -> [BattleUnit] {
        var result: [BattleUnit] = []
        for slot in 0..<min(6, board.count) {
            guard let unit = board[slot] else { continue }
            let profile = unit.profile()
            result.append(
                BattleUnit(
                    id: unit.id,
                    side: side,
                    slot: slot,
                    defID: unit.defID,
                    name: unit.name,
                    faction: unit.faction,
                    quality: unit.quality,
                    atk: profile.atk,
                    hp: profile.maxHP,
                    maxHP: profile.maxHP,
                    armor: profile.armor,
                    shield: profile.shield,
                    traits: profile.traits,
                    throwEffect: unit.throwable?.def.throwEffect
                )
            )
        }
        return result
    }

    static func run(playerBoard: [Unit?], enemyBoard: [Unit?], round: Int, seed: UInt64, isPVE: Bool = false) -> BattleOutcome {
        var units = makeUnits(from: playerBoard, side: 0)
        units.append(contentsOf: makeUnits(from: enemyBoard, side: 1))
        var simulator = BattleSimulator(units: units, round: round, seed: seed)
        var outcome = simulator.run()
        outcome.isPVE = isPVE
        return outcome
    }

    static func monsterWave(round: Int, seed: UInt64) -> [Unit?] {
        var generator = SeededGenerator(seed: seed &+ UInt64(round) &* 7919)
        var board = [Unit?](repeating: nil, count: 6)
        let names = ["变异体", "绿巨人", "灵魂武者", "幽灵猎手"]
        let qualities: [Quality] = round >= 8 ? [.blue, .purple, .purple] : [.blue, .blue, .purple]
        for index in 0..<qualities.count {
            let slot = [1, 3, 0][index]
            let defID: String
            switch names[index] {
            case "绿巨人": defID = "c.hulk"
            case "灵魂武者": defID = "c.soul"
            case "幽灵猎手": defID = "c.ghosthunter"
            default: defID = "c.mutant"
            }
            var card = CardInstance(defID: defID, quality: qualities[index])
            card.bonusATK = round >= 8 ? 2 : 0
            board[slot] = Unit(card: card)
        }
        if generator.chance(50) {
            board[5] = Unit(card: CardInstance(defID: "c.phantom", quality: .blue))
        }
        return board
    }
}

// MARK: - Simulator

struct BattleSimulator {
    var units: [BattleUnit]
    var events: [BattleEvent] = []
    var round: Int
    var rng: SeededGenerator
    var bondTiers: [Int: [Faction: Int]] = [:]
    var ghostSummoned: Set<Int> = []

    init(units: [BattleUnit], round: Int, seed: UInt64) {
        self.units = units
        self.round = round
        self.rng = SeededGenerator(seed: seed &+ UInt64(round) &* 104_729)
    }

    mutating func run() -> BattleOutcome {
        computeBonds()
        applyBonds()

        let snapshot = units
        applyEyeStrikes()
        applyThrowables()
        var actions = 0
        let startSide = round % 2 == 0 ? 1 : 0
        let sideOrder = [startSide, 1 - startSide]

        while actions < 240 {
            let playerAlive = aliveCount(side: 0) > 0
            let enemyAlive = aliveCount(side: 1) > 0
            if !playerAlive || !enemyAlive { break }

            var actedAny = false
            for slot in 0..<6 {
                for side in sideOrder {
                    guard let index = indexOf(side: side, slot: slot), units[index].alive else { continue }
                    act(index: index)
                    actions += 1
                    actedAny = true
                    if aliveCount(side: 0) == 0 || aliveCount(side: 1) == 0 { break }
                }
                if aliveCount(side: 0) == 0 || aliveCount(side: 1) == 0 { break }
            }
            if !actedAny { break }
        }

        var winner: Int?
        let playerAlive = aliveCount(side: 0) > 0
        let enemyAlive = aliveCount(side: 1) > 0
        if playerAlive && !enemyAlive {
            winner = 0
        } else if enemyAlive && !playerAlive {
            winner = 1
        } else if playerAlive && enemyAlive {
            let playerShare = healthShare(side: 0)
            let enemyShare = healthShare(side: 1)
            if playerShare > enemyShare {
                winner = 0
            } else if enemyShare > playerShare {
                winner = 1
            }
        }

        var damage = 0
        if let winner = winner {
            let survivors = units.filter { $0.side == winner && $0.alive }
            damage = survivors.reduce(0) { $0 + $1.quality.threat }
            damage += max(0, round / 3)
            damage = min(32, damage)
        }

        return BattleOutcome(initial: snapshot, events: events, winner: winner, final: units, damage: damage)
    }

    // MARK: Setup

    private mutating func computeBonds() {
        for side in 0...1 {
            var counts: [Faction: Int] = [:]
            for unit in units where unit.side == side {
                if let faction = unit.faction {
                    counts[faction, default: 0] += 1
                }
            }
            var tiers: [Faction: Int] = [:]
            for (faction, count) in counts {
                if count >= 4 {
                    tiers[faction] = 4
                } else if count >= 2 {
                    tiers[faction] = 2
                }
            }
            bondTiers[side] = tiers
        }
    }

    private mutating func applyBonds() {
        for index in units.indices {
            guard let faction = units[index].faction,
                  let tier = bondTiers[units[index].side]?[faction]
            else { continue }

            switch faction {
            case .guardian:
                units[index].armor += tier == 4 ? 2 : 1
                if tier == 4 {
                    units[index].maxHP += 2
                    units[index].hp += 2
                }
                events.append(bondEvent(index: index, tier: tier))
            case .eye:
                continue
            case .infiltrator, .ghost, .intel:
                events.append(bondEvent(index: index, tier: tier))
            }
        }
    }

    private mutating func applyEyeStrikes() {
        for side in 0...1 {
            guard let tier = bondTiers[side]?[.eye] else { continue }
            let amount = tier == 4 ? 4 : 2
            let enemySide = 1 - side
            guard let target = frontmostIndex(side: enemySide) else { continue }
            events.append(
                BattleEvent(
                    kind: .throwable,
                    actorSide: side,
                    targetSide: enemySide,
                    targetSlot: units[target].slot,
                    amount: amount
                )
            )
            dealDamage(targetIndex: target, amount: amount, pierce: true, isAttack: false, sourceIndex: nil)
        }
    }

    private func bondEvent(index: Int, tier: Int) -> BattleEvent {
        BattleEvent(
            kind: .bond,
            targetSide: units[index].side,
            targetSlot: units[index].slot,
            amount: tier,
            targetHP: units[index].hp,
            targetMaxHP: units[index].maxHP
        )
    }

    private mutating func applyThrowables() {
        var index = 0
        while index < units.count {
            guard units[index].alive, let effect = units[index].throwEffect else {
                index += 1
                continue
            }
            let side = units[index].side
            let enemySide = 1 - side
            switch effect {
            case .grenade:
                var targets: [Int] = []
                var attempts = 0
                while targets.count < 2 && attempts < 12 {
                    attempts += 1
                    if let target = randomAliveIndex(side: enemySide), !targets.contains(target) {
                        targets.append(target)
                    }
                }
                for target in targets {
                    events.append(
                        BattleEvent(kind: .throwable, actorSide: side, actorSlot: units[index].slot, targetSide: enemySide, targetSlot: units[target].slot, amount: 3)
                    )
                    dealDamage(targetIndex: target, amount: 3, pierce: false, isAttack: false, sourceIndex: index)
                }
            case .flash:
                if let target = frontmostIndex(side: enemySide) {
                    units[target].stunned += 1
                    events.append(
                        BattleEvent(kind: .stun, actorSide: side, actorSlot: units[index].slot, targetSide: enemySide, targetSlot: units[target].slot, amount: 1, targetHP: units[target].hp, targetMaxHP: units[target].maxHP)
                    )
                }
            case .smoke:
                units[index].shield += 4
                events.append(
                    BattleEvent(kind: .shield, targetSide: side, targetSlot: units[index].slot, amount: 4, targetHP: units[index].hp, targetMaxHP: units[index].maxHP, targetShield: units[index].shield)
                )
            case .molotov:
                if let target = frontmostIndex(side: enemySide) {
                    units[target].burnTurns = 2
                    units[target].burnDamage = 2
                    events.append(
                        BattleEvent(kind: .throwable, actorSide: side, actorSlot: units[index].slot, targetSide: enemySide, targetSlot: units[target].slot, amount: 2, targetHP: units[target].hp, targetMaxHP: units[target].maxHP)
                    )
                }
            case .c4:
                if let target = frontmostIndex(side: enemySide) {
                    events.append(
                        BattleEvent(kind: .throwable, actorSide: side, actorSlot: units[index].slot, targetSide: enemySide, targetSlot: units[target].slot, amount: 6)
                    )
                    dealDamage(targetIndex: target, amount: 6, pierce: false, isAttack: false, sourceIndex: index)
                }
            case .shock:
                for allyIndex in units.indices where units[allyIndex].side == enemySide && units[allyIndex].alive {
                    units[allyIndex].atk = max(1, units[allyIndex].atk - 2)
                }
                events.append(
                    BattleEvent(kind: .throwable, actorSide: side, actorSlot: units[index].slot, targetSide: enemySide, amount: 2)
                )
            }
            index += 1
        }
    }

    // MARK: Actions

    private mutating func act(index: Int) {
        guard units[index].alive else { return }

        if units[index].stunned > 0 {
            units[index].stunned -= 1
            events.append(
                BattleEvent(kind: .stun, actorSide: units[index].side, actorSlot: units[index].slot, amount: 0, targetHP: units[index].hp, targetMaxHP: units[index].maxHP)
            )
            return
        }

        if units[index].burnTurns > 0 {
            units[index].burnTurns -= 1
            let damage = units[index].burnDamage
            dealDamage(targetIndex: index, amount: damage, pierce: true, isAttack: false, sourceIndex: nil)
            if !units[index].alive { return }
        }

        guard let target = frontmostIndex(side: 1 - units[index].side) else { return }

        events.append(
            BattleEvent(
                kind: .strike,
                actorSide: units[index].side,
                actorSlot: units[index].slot,
                targetSide: units[target].side,
                targetSlot: units[target].slot,
                amount: units[index].atk
            )
        )

        performAttack(attacker: index, target: target)

        if units[index].alive && units[target].alive && units[index].traits.contains(.rapid) {
            performAttack(attacker: index, target: target)
        }

        if units[index].alive && units[index].traits.contains(.heal) {
            healLowestAlly(side: units[index].side, amount: 2, sourceIndex: index)
        }

        if units[index].alive {
            if units[index].traits.contains(.growth) {
                units[index].atk += 2
            } else if units[index].traits.contains(.quick) {
                units[index].atk += 1
            }
        }
    }

    private mutating func performAttack(attacker: Int, target: Int) {
        guard units[attacker].alive, units[target].alive else { return }
        var damage = units[attacker].atk

        if units[attacker].traits.contains(.execute), units[target].hp * 100 / max(1, units[target].maxHP) < 35 {
            damage = damage * 3 / 2
        }

        let actual = dealDamage(
            targetIndex: target,
            amount: damage,
            pierce: units[attacker].traits.contains(.pierce),
            isAttack: true,
            sourceIndex: attacker
        )

        if units[attacker].alive && units[attacker].traits.contains(.drain) && actual > 0 {
            units[attacker].hp = min(units[attacker].maxHP, units[attacker].hp + actual)
            events.append(
                BattleEvent(kind: .heal, targetSide: units[attacker].side, targetSlot: units[attacker].slot, amount: actual, targetHP: units[attacker].hp, targetMaxHP: units[attacker].maxHP)
            )
        }

        if units[target].alive && units[target].traits.contains(.thorns) {
            dealDamage(targetIndex: attacker, amount: 2, pierce: false, isAttack: false, sourceIndex: target)
        }

        if units[attacker].alive && units[attacker].traits.contains(.splash) {
            let enemySide = 1 - units[attacker].side
            let baseSlot = units[target].slot
            for offset in [-1, 1] {
                let slot = baseSlot + offset
                guard let splashIndex = indexOf(side: enemySide, slot: slot), units[splashIndex].alive, splashIndex != target else { continue }
                dealDamage(targetIndex: splashIndex, amount: max(1, damage / 3), pierce: true, isAttack: false, sourceIndex: attacker)
            }
        }
    }

    @discardableResult
    private mutating func dealDamage(targetIndex: Int, amount: Int, pierce: Bool, isAttack: Bool, sourceIndex: Int?) -> Int {
        guard units.indices.contains(targetIndex), units[targetIndex].alive, amount > 0 else { return 0 }
        let targetSide = units[targetIndex].side
        var damage = amount

        if isAttack && units[targetIndex].traits.contains(.dodge) && !units[targetIndex].hasDodged {
            units[targetIndex].hasDodged = true
            events.append(
                BattleEvent(kind: .damage, targetSide: targetSide, targetSlot: units[targetIndex].slot, amount: 0, targetHP: units[targetIndex].hp, targetMaxHP: units[targetIndex].maxHP, targetShield: units[targetIndex].shield)
            )
            return 0
        }

        if units[targetIndex].shield > 0 {
            let absorbed = min(units[targetIndex].shield, damage)
            units[targetIndex].shield -= absorbed
            damage -= absorbed
            events.append(
                BattleEvent(kind: .shield, targetSide: targetSide, targetSlot: units[targetIndex].slot, amount: absorbed, targetHP: units[targetIndex].hp, targetMaxHP: units[targetIndex].maxHP, targetShield: units[targetIndex].shield)
            )
            if units[targetIndex].shield == 0 && !units[targetIndex].shieldBroken {
                units[targetIndex].shieldBroken = true
                if let faction = units[targetIndex].faction,
                   faction == .guardian,
                   let tier = bondTiers[targetSide]?[.guardian] {
                    units[targetIndex].atk += tier == 4 ? 2 : 1
                    events.append(bondEvent(index: targetIndex, tier: tier))
                }
            }
        }

        if damage > 0 {
            if !pierce {
                damage = max(1, damage - units[targetIndex].armor)
            }
            units[targetIndex].hp = max(0, units[targetIndex].hp - damage)
        }

        events.append(
            BattleEvent(kind: .damage, targetSide: targetSide, targetSlot: units[targetIndex].slot, amount: damage, targetHP: units[targetIndex].hp, targetMaxHP: units[targetIndex].maxHP, targetShield: units[targetIndex].shield)
        )

        if isAttack, let tier = bondTiers[targetSide]?[.intel], units[targetIndex].faction == .intel {
            let bonus = tier == 4 ? 2 : 1
            for allyIndex in units.indices where units[allyIndex].side == targetSide && units[allyIndex].alive {
                units[allyIndex].maxHP += bonus
                units[allyIndex].hp += bonus
            }
            events.append(bondEvent(index: targetIndex, tier: tier))
        }

        if units[targetIndex].hp <= 0 {
            units[targetIndex].alive = false
            handleDeath(index: targetIndex)
        }

        return damage
    }

    private mutating func handleDeath(index: Int) {
        let dead = units[index]
        events.append(
            BattleEvent(kind: .death, targetSide: dead.side, targetSlot: dead.slot, amount: 0, targetHP: 0, targetMaxHP: dead.maxHP)
        )

        if dead.traits.contains(.lastWord) {
            for allyIndex in units.indices where units[allyIndex].side == dead.side && units[allyIndex].alive {
                units[allyIndex].atk += 1
            }
        }

        if dead.faction == .infiltrator, let tier = bondTiers[dead.side]?[.infiltrator] {
            let bonus = tier == 4 ? 2 : 1
            for allyIndex in units.indices where units[allyIndex].side == dead.side && units[allyIndex].alive {
                units[allyIndex].atk += bonus
            }
            events.append(
                BattleEvent(kind: .bond, targetSide: dead.side, amount: tier, targetHP: 0, targetMaxHP: 0)
            )
        }

        if dead.traits.contains(.summon) {
            summonTerminator(side: dead.side, quality: .blue)
        }

        if dead.faction == .ghost && !dead.isToken && !ghostSummoned.contains(dead.side) {
            let ghostsAlive = units.contains { $0.side == dead.side && $0.alive && $0.faction == .ghost && !$0.isToken }
            if !ghostsAlive, let tier = bondTiers[dead.side]?[.ghost] {
                ghostSummoned.insert(dead.side)
                summonTerminator(side: dead.side, quality: tier == 4 ? .purple : .blue)
            }
        }
    }

    private mutating func summonTerminator(side: Int, quality: Quality) {
        let occupied = Set(units.filter { $0.side == side && $0.alive }.map { $0.slot })
        guard let slot = (0..<6).first(where: { !occupied.contains($0) }) else { return }
        let def = Catalog.def("t.terminator")
        let atk = def.atk + quality.atkBonus
        let hp = def.hp + quality.hpBonus
        var tokenTraits: Set<Trait> = []
        if let trait = def.trait {
            tokenTraits.insert(trait)
        }
        units.append(
            BattleUnit(
                id: UUID(),
                side: side,
                slot: slot,
                defID: def.id,
                name: def.name,
                faction: def.faction,
                quality: quality,
                atk: atk,
                hp: hp,
                maxHP: hp,
                armor: 0,
                shield: 0,
                traits: tokenTraits,
                throwEffect: nil,
                isToken: true
            )
        )
        events.append(
            BattleEvent(kind: .summon, targetSide: side, targetSlot: slot, amount: atk, targetHP: hp, targetMaxHP: hp, newDefID: def.id, newQuality: quality.rawValue)
        )
    }

    private mutating func healLowestAlly(side: Int, amount: Int, sourceIndex: Int) {
        var candidates: [(index: Int, ratio: Int)] = []
        for index in units.indices where units[index].side == side && units[index].alive {
            let ratio = units[index].hp * 100 / max(1, units[index].maxHP)
            candidates.append((index, ratio))
        }
        candidates.sort { $0.ratio < $1.ratio }
        guard let first = candidates.first else { return }
        units[first.index].hp = min(units[first.index].maxHP, units[first.index].hp + amount)
        events.append(
            BattleEvent(kind: .heal, targetSide: side, targetSlot: units[first.index].slot, amount: amount, targetHP: units[first.index].hp, targetMaxHP: units[first.index].maxHP)
        )
    }

    // MARK: Lookup

    private func indexOf(side: Int, slot: Int) -> Int? {
        units.firstIndex { $0.side == side && $0.slot == slot }
    }

    private func aliveCount(side: Int) -> Int {
        units.reduce(0) { $0 + (($1.side == side && $1.alive) ? 1 : 0) }
    }

    private func frontmostIndex(side: Int) -> Int? {
        var best: (index: Int, slot: Int)?
        for index in units.indices where units[index].side == side && units[index].alive {
            if let current = best {
                if units[index].slot < current.slot {
                    best = (index, units[index].slot)
                }
            } else {
                best = (index, units[index].slot)
            }
        }
        return best?.index
    }

    private mutating func randomAliveIndex(side: Int) -> Int? {
        var candidates: [Int] = []
        for index in units.indices where units[index].side == side && units[index].alive {
            candidates.append(index)
        }
        return rng.pick(candidates)
    }

    private func healthShare(side: Int) -> Int {
        var current = 0
        var total = 0
        for unit in units where unit.side == side && unit.alive {
            current += unit.hp
            total += unit.maxHP
        }
        guard total > 0 else { return 0 }
        return current * 100 / total
    }
}
