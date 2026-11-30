import Darwin
import Foundation

/// Headless balance / invariant check, run by CI with `-selftest`.
enum SelfTest {
    static func run() {
        var games = 0
        var playerWins = 0
        var enemyWins = 0
        var draws = 0
        var totalRounds = 0
        var failures: [String] = []

        for index in 0..<40 {
            var match = Match.newGame(seed: UInt64(index) &* 7919 &+ 3)
            var guardCount = 0

            while match.phase != .result && guardCount < 30 {
                guardCount += 1
                AIPlayer.takeTurn(match: &match, player: 0, command: nil)
                AIPlayer.takeTurn(match: &match, player: 1, command: nil)
                validate(match: match, failures: &failures, tag: "g\(index)r\(match.round)")

                let round = match.round
                let seed = UInt64(round) &* 7919 &+ 31

                if match.isPVE {
                    let wave = BattleEngine.monsterWave(round: round, seed: seed)
                    let playerOutcome = BattleEngine.run(
                        playerBoard: match.players[0].board,
                        enemyBoard: wave,
                        round: round,
                        seed: seed,
                        isPVE: true
                    )
                    let enemyOutcome = BattleEngine.run(
                        playerBoard: match.players[1].board,
                        enemyBoard: wave,
                        round: round,
                        seed: seed &+ 7,
                        isPVE: true
                    )

                    var playerDamage = 0
                    if playerOutcome.winner == 1 { playerDamage = playerOutcome.damage }
                    if playerOutcome.winner == 0 { match.grantPVEReward(player: 0) }

                    var enemyDamage = 0
                    if enemyOutcome.winner == 1 { enemyDamage = enemyOutcome.damage }
                    if enemyOutcome.winner == 0 { match.grantPVEReward(player: 1) }

                    match.players[0].hp = max(0, match.players[0].hp - playerDamage)
                    match.players[1].hp = max(0, match.players[1].hp - enemyDamage)

                    if match.players[0].hp <= 0 || match.players[1].hp <= 0 {
                        match.phase = .result
                    } else {
                        match.round += 1
                        match.startRound()
                    }
                } else {
                    let outcome = BattleEngine.run(
                        playerBoard: match.players[0].board,
                        enemyBoard: match.players[1].board,
                        round: round,
                        seed: seed
                    )
                    if outcome.events.isEmpty {
                        failures.append("g\(index)r\(round) empty battle log")
                    }
                    match.concludeRound(winner: outcome.winner, damage: outcome.damage)
                }
            }

            games += 1
            totalRounds += guardCount

            if match.players[0].hp <= 0 && match.players[1].hp <= 0 {
                draws += 1
            } else if match.players[1].hp <= 0 {
                playerWins += 1
            } else if match.players[0].hp <= 0 {
                enemyWins += 1
            } else {
                draws += 1
            }
        }

        let average = games > 0 ? Double(totalRounds) / Double(games) : 0
        let payload: [String: Any] = [
            "games": games,
            "playerWins": playerWins,
            "enemyWins": enemyWins,
            "draws": draws,
            "averageRounds": (average * 100).rounded() / 100,
            "failures": Array(failures.prefix(8)),
            "failureCount": failures.count
        ]

        if let data = try? JSONSerialization.data(withJSONObject: payload),
           let text = String(data: data, encoding: .utf8) {
            print("SELFTEST " + text)
        }
        fflush(stdout)
    }

    private static func validate(match: Match, failures: inout [String], tag: String) {
        for (index, player) in match.players.enumerated() {
            if player.gold < 0 {
                failures.append("\(tag) p\(index) negative gold")
            }
            if player.boardCount > player.boardLimit {
                failures.append("\(tag) p\(index) board overflow")
            }
            if player.hand.count > ShopTable.handLimit {
                failures.append("\(tag) p\(index) hand overflow")
            }
            if player.shop.count != ShopTable.shopSize {
                failures.append("\(tag) p\(index) shop size")
            }
            for (slot, unit) in player.board.enumerated() {
                guard let unit = unit else { continue }
                if unit.hp <= 0 || unit.atk <= 0 {
                    failures.append("\(tag) p\(index) s\(slot) bad stats")
                }
                let profile = unit.profile()
                if profile.maxHP <= 0 || profile.atk <= 0 {
                    failures.append("\(tag) p\(index) s\(slot) bad profile")
                }
                if unit.items.count > 2 {
                    failures.append("\(tag) p\(index) s\(slot) item overflow")
                }
            }
        }
    }
}
