import Foundation
import SwiftUI

// MARK: - Battle display

struct BattlePopup: Identifiable {
    let id = UUID()
    var side: Int
    var slot: Int
    var text: String
    var positive: Bool
}

struct BattleDisplay {
    var units: [BattleUnit]
    var outcome: BattleOutcome
    var actorKey: String?
    var popup: BattlePopup?

    init(outcome: BattleOutcome) {
        self.units = outcome.initial
        self.outcome = outcome
    }

    static func key(side: Int?, slot: Int?) -> String? {
        guard let side = side, let slot = slot else { return nil }
        return "\(side)-\(slot)"
    }

    mutating func apply(_ event: BattleEvent) {
        if event.kind == .strike {
            actorKey = BattleDisplay.key(side: event.actorSide, slot: event.actorSlot)
            return
        }

        if event.kind == .summon,
           let defID = event.newDefID,
           let rawQuality = event.newQuality,
           let quality = Quality(rawValue: rawQuality),
           let side = event.targetSide,
           let slot = event.targetSlot {
            let definition = Catalog.def(defID)
            units.append(
                BattleUnit(
                    id: UUID(),
                    side: side,
                    slot: slot,
                    defID: defID,
                    name: definition.name,
                    faction: definition.faction,
                    quality: quality,
                    atk: event.amount,
                    hp: event.targetHP,
                    maxHP: event.targetMaxHP,
                    armor: 0,
                    shield: 0,
                    traits: [],
                    throwEffect: nil,
                    isToken: true
                )
            )
            popup = BattlePopup(side: side, slot: slot, text: "+", positive: true)
            return
        }

        guard let unitIndex = units.firstIndex(where: {
            $0.side == event.targetSide && $0.slot == event.targetSlot
        }) else { return }

        switch event.kind {
        case .damage, .heal, .tick, .shield:
            units[unitIndex].hp = event.targetHP
            units[unitIndex].maxHP = event.targetMaxHP
            units[unitIndex].shield = event.targetShield
            if event.kind == .damage, event.amount > 0 {
                popup = BattlePopup(
                    side: units[unitIndex].side,
                    slot: units[unitIndex].slot,
                    text: "−\(event.amount)",
                    positive: false
                )
            }
            if event.kind == .heal {
                popup = BattlePopup(
                    side: units[unitIndex].side,
                    slot: units[unitIndex].slot,
                    text: "+\(event.amount)",
                    positive: true
                )
            }
        case .death:
            units[unitIndex].hp = 0
            units[unitIndex].alive = false
        case .stun:
            popup = BattlePopup(
                side: units[unitIndex].side,
                slot: units[unitIndex].slot,
                text: "×",
                positive: false
            )
        default:
            break
        }
    }
}

// MARK: - Session

@MainActor
final class GameSession: ObservableObject {
    enum Screen {
        case home
        case game
    }

    enum Selection: Equatable {
        case none
        case hand(UUID)
        case unit(Int)
    }

    @Published private(set) var match = Match.newGame(seed: 0x2026_1130)
    @Published var screen: Screen = .home
    @Published var selection: Selection = .none
    @Published private(set) var busy = false
    @Published var showSettings = false
    @Published private(set) var battle: BattleDisplay?
    @Published private(set) var demo = false

    let advisor = AIAdvisor()

    private var skipRequested = false

    // MARK: Derived

    var player: PlayerState { match.player }
    var enemy: PlayerState { match.enemy }
    var levelCost: Int { match.levelUpCost(for: 0) }
    var canReroll: Bool { match.player.gold >= ShopTable.rerollCost }
    var canLevel: Bool { match.player.level < ShopTable.maxLevel && match.player.gold >= levelCost }
    var isOver: Bool { match.phase == .result }

    var resultWinner: Int? {
        if match.players[0].hp <= 0 { return 1 }
        if match.players[1].hp <= 0 { return 0 }
        return nil
    }

    // MARK: Flow

    func startGame() {
        match = Match.newGame(seed: UInt64(Date().timeIntervalSince1970 * 1000))
        selection = .none
        battle = nil
        busy = false
        skipRequested = false
        screen = .game
    }

    func restart() {
        startGame()
    }

    func goHome() {
        screen = .home
        battle = nil
        busy = false
        selection = .none
    }

    // MARK: Interaction

    func tapShop(_ index: Int) {
        guard match.phase == .prep, !busy else { return }
        if match.buy(offer: index, player: 0) {
            selection = .none
        }
    }

    func tapHand(_ cardID: UUID) {
        guard match.phase == .prep, !busy else { return }
        guard let card = match.player.hand.first(where: { $0.id == cardID }) else {
            selection = .none
            return
        }

        if card.def.kind == .consumable {
            var target: Int?
            if card.def.consumable == .atk || card.def.consumable == .hp {
                target = AIPlayer.bestBuffTarget(state: match.player)
            }
            _ = match.useConsumable(cardID: cardID, slot: target, player: 0)
            selection = .none
            return
        }

        if selection == .hand(cardID) {
            selection = .none
        } else {
            selection = .hand(cardID)
        }
    }

    func tapSlot(_ slot: Int) {
        guard match.phase == .prep, !busy else { return }

        switch selection {
        case .hand(let cardID):
            guard let card = match.player.hand.first(where: { $0.id == cardID }) else {
                selection = .none
                return
            }
            if card.def.kind == .character {
                if match.deploy(cardID: cardID, slot: slot, player: 0) {
                    selection = .none
                } else if match.player.board[slot] != nil {
                    selection = .unit(slot)
                }
            } else if match.equip(cardID: cardID, slot: slot, player: 0) {
                selection = .none
            }
        case .unit(let from):
            if from == slot {
                selection = .none
                return
            }
            if match.moveUnit(from: from, to: slot, player: 0) {
                selection = .none
            } else if match.player.board[slot] != nil {
                selection = .unit(slot)
            } else {
                selection = .none
            }
        case .none:
            if match.player.board[slot] != nil {
                selection = .unit(slot)
            } else {
                selection = .none
            }
        }
    }

    func sellSelected() {
        guard match.phase == .prep, !busy else { return }
        switch selection {
        case .hand(let cardID):
            _ = match.sell(cardID: cardID, player: 0)
        case .unit(let slot):
            _ = match.sell(slot: slot, player: 0)
        case .none:
            break
        }
        selection = .none
    }

    func reroll() {
        guard match.phase == .prep, !busy else { return }
        if match.reroll(player: 0) {
            selection = .none
        }
    }

    func levelUp() {
        guard match.phase == .prep, !busy else { return }
        _ = match.levelUp(player: 0)
    }

    func ready() {
        guard match.phase == .prep, !busy else { return }
        busy = true
        skipRequested = false
        selection = .none
        Task { await runRound() }
    }

    func skipBattle() {
        skipRequested = true
    }

    // MARK: Round

    private func runRound() async {
        let round = match.round
        let pve = match.isPVE

        let command: AICommand?
        if pve {
            command = nil
        } else {
            command = await advisor.decide(match: match, player: 1)
        }
        AIPlayer.takeTurn(match: &match, player: 1, command: command)

        match.phase = .battle

        let seed = UInt64(round) &* 7919 &+ 31
        var outcome: BattleOutcome
        var aiPVE: BattleOutcome?

        if pve {
            let wave = BattleEngine.monsterWave(round: round, seed: seed)
            outcome = BattleEngine.run(
                playerBoard: match.players[0].board,
                enemyBoard: wave,
                round: round,
                seed: seed,
                isPVE: true
            )
            aiPVE = BattleEngine.run(
                playerBoard: match.players[1].board,
                enemyBoard: wave,
                round: round,
                seed: seed &+ 7,
                isPVE: true
            )
        } else {
            outcome = BattleEngine.run(
                playerBoard: match.players[0].board,
                enemyBoard: match.players[1].board,
                round: round,
                seed: seed
            )
        }

        await play(outcome)

        if pve {
            applyPVE(outcome: outcome, aiOutcome: aiPVE)
        } else {
            match.concludeRound(winner: outcome.winner, damage: outcome.damage)
        }

        battle = nil
        busy = false
    }

    private func play(_ outcome: BattleOutcome) async {
        battle = BattleDisplay(outcome: outcome)
        try? await Task.sleep(nanoseconds: 380_000_000)

        if skipRequested {
            battle?.units = outcome.final
            return
        }

        let step: UInt64
        if outcome.events.count > 80 {
            step = 45_000_000
        } else if outcome.events.count > 40 {
            step = 75_000_000
        } else {
            step = 105_000_000
        }

        for event in outcome.events {
            if skipRequested { break }
            battle?.apply(event)
            try? await Task.sleep(nanoseconds: step)
        }

        battle?.units = outcome.final
        battle?.actorKey = nil
        try? await Task.sleep(nanoseconds: 460_000_000)
    }

    private func applyPVE(outcome: BattleOutcome, aiOutcome: BattleOutcome?) {
        var playerDamage = 0
        if outcome.winner == 1 {
            playerDamage = outcome.damage
        } else if outcome.winner == 0 {
            match.grantPVEReward(player: 0)
        }

        var aiDamage = 0
        if let aiOutcome = aiOutcome {
            if aiOutcome.winner == 1 {
                aiDamage = aiOutcome.damage
            } else if aiOutcome.winner == 0 {
                match.grantPVEReward(player: 1)
            }
        }

        match.players[0].hp = max(0, match.players[0].hp - playerDamage)
        match.players[1].hp = max(0, match.players[1].hp - aiDamage)
        match.lastWinner = outcome.winner == 0 ? 0 : (outcome.winner == 1 ? 1 : nil)
        match.lastDamage = playerDamage

        if match.players[0].hp <= 0 || match.players[1].hp <= 0 {
            match.phase = .result
        } else {
            match.round += 1
            match.startRound()
        }
    }

    // MARK: Demo states

    func loadDemo(_ mode: String) {
        demo = true
        switch mode {
        case "home":
            screen = .home
        case "prep":
            screen = .game
            match = Self.demoMatch()
            selection = .hand(Self.demoHandID)
        case "battle":
            screen = .game
            match = Self.demoMatch()
            match.phase = .battle
            let outcome = BattleEngine.run(
                playerBoard: match.players[0].board,
                enemyBoard: match.players[1].board,
                round: match.round,
                seed: 991
            )
            var display = BattleDisplay(outcome: outcome)
            let limit = max(1, outcome.events.count / 2)
            for event in outcome.events.prefix(limit) {
                display.apply(event)
            }
            display.actorKey = nil
            battle = display
            selection = .none
        case "result":
            screen = .game
            match = Self.demoMatch()
            match.players[1].hp = 0
            match.phase = .result
            selection = .none
        case "settings":
            screen = .game
            match = Self.demoMatch()
            selection = .none
        default:
            screen = .home
        }
    }

    static var demoHandID: UUID {
        UUID(uuidString: "00000000-0000-0000-0000-000000000001") ?? UUID()
    }

    static func demoMatch() -> Match {
        var match = Match.newGame(seed: 20261130)
        match.round = 5
        match.players[0].hp = 74
        match.players[1].hp = 62
        match.players[0].level = 4
        match.players[1].level = 4
        match.players[0].gold = 9

        var swat = Unit(card: CardInstance(defID: "c.swat", quality: .purple))
        swat.weapon = CardInstance(defID: "w.m4", quality: .blue)
        swat.items = [CardInstance(defID: "i.vest", quality: .green)]
        match.players[0].board[0] = swat

        var blade = Unit(card: CardInstance(defID: "c.blade", quality: .blue))
        blade.throwable = CardInstance(defID: "t.grenade", quality: .green)
        match.players[0].board[1] = blade

        var hulk = Unit(card: CardInstance(defID: "c.hulk", quality: .orange))
        hulk.items = [CardInstance(defID: "i.helmet", quality: .blue)]
        match.players[0].board[3] = hulk

        match.players[0].board[4] = Unit(card: CardInstance(defID: "c.mandala", quality: .blue))

        var judge = Unit(card: CardInstance(defID: "c.judge", quality: .purple))
        judge.weapon = CardInstance(defID: "w.awm", quality: .green)
        match.players[1].board[0] = judge

        var phantom = Unit(card: CardInstance(defID: "c.phantom", quality: .blue))
        phantom.items = [CardInstance(defID: "i.mag", quality: .green)]
        match.players[1].board[1] = phantom

        match.players[1].board[3] = Unit(card: CardInstance(defID: "c.wasp", quality: .orange))
        match.players[1].board[4] = Unit(card: CardInstance(defID: "c.fox", quality: .green))

        var first = CardInstance(defID: "c.nightrose", quality: .blue)
        first.id = demoHandID
        match.players[0].hand = [
            first,
            CardInstance(defID: "c.swat", quality: .blue),
            CardInstance(defID: "w.knife", quality: .green),
            CardInstance(defID: "t.flash", quality: .green)
        ]

        match.players[0].shop = [
            CardInstance(defID: "c.ghosthunter", quality: .purple),
            CardInstance(defID: "c.seth", quality: .blue),
            CardInstance(defID: "i.medkit", quality: .blue),
            CardInstance(defID: "t.c4", quality: .green)
        ]
        match.players[1].shop = [
            CardInstance(defID: "c.shadow", quality: .purple),
            CardInstance(defID: "i.backpack", quality: .green),
            nil,
            CardInstance(defID: "c.light", quality: .blue)
        ]
        return match
    }
}
