import Foundation
import SwiftUI

// MARK: - Tile model

struct TileModel: Identifiable {
    let id: String
    let name: String
    let quality: Quality
    let faction: Faction?
    let traitMark: String
    let atk: Int
    let hp: Int
    let maxHP: Int
    let pips: Int
    let alive: Bool
    let shield: Int

    static func from(unit: Unit) -> TileModel {
        let profile = unit.profile()
        return TileModel(
            id: unit.id.uuidString,
            name: unit.name,
            quality: unit.quality,
            faction: unit.faction,
            traitMark: unit.def.trait?.mark ?? unit.faction?.mark ?? "·",
            atk: profile.atk,
            hp: profile.maxHP,
            maxHP: profile.maxHP,
            pips: unit.equippedCount,
            alive: true,
            shield: profile.shield
        )
    }

    static func from(battle: BattleUnit) -> TileModel {
        TileModel(
            id: battle.id.uuidString,
            name: battle.name,
            quality: battle.quality,
            faction: battle.faction,
            traitMark: Catalog.def(battle.defID).trait?.mark ?? battle.faction?.mark ?? "·",
            atk: battle.atk,
            hp: battle.hp,
            maxHP: battle.maxHP,
            pips: 0,
            alive: battle.alive,
            shield: battle.shield
        )
    }
}

// MARK: - Team board

struct TeamBoard: View {
    let tiles: [Int: TileModel]
    var side: Int
    var cardWidth: CGFloat
    var showBar: Bool
    var selectedSlot: Int?
    var activeKey: String?
    var popup: BattlePopup?
    var onTap: ((Int) -> Void)?
    var onSell: ((Int) -> Void)?
    var targetHint = false

    private var rows: [[Int]] {
        side == 0 ? [[0, 1, 2], [3, 4, 5]] : [[3, 4, 5], [0, 1, 2]]
    }

    var body: some View {
        VStack(spacing: 7) {
            ForEach(rows, id: \.self) { row in
                HStack(spacing: 8) {
                    ForEach(row, id: \.self) { slot in
                        slotView(slot)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func slotView(_ slot: Int) -> some View {
        ZStack {
            if let tile = tiles[slot] {
                UnitTile(
                    name: tile.name,
                    quality: tile.quality,
                    faction: tile.faction,
                    traitMark: tile.traitMark,
                    atk: tile.atk,
                    hp: tile.hp,
                    maxHP: tile.maxHP,
                    width: cardWidth,
                    selected: selectedSlot == slot,
                    active: activeKey == "\(side)-\(slot)",
                    dead: !tile.alive,
                    pips: tile.pips,
                    showBar: showBar,
                    shield: tile.shield
                )
                .overlay(alignment: .top) {
                    if let popup = popup, popup.side == side, popup.slot == slot {
                        Text(popup.text)
                            .font(Typo.numeral(max(10, cardWidth * 0.19), weight: .semibold))
                            .foregroundStyle(popup.positive ? Ink.text : Ink.text)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(Capsule().fill(Ink.deep.opacity(0.9)))
                            .overlay(Capsule().stroke(Ink.line, lineWidth: 0.6))
                            .offset(y: -cardWidth * 0.12)
                            .transition(.opacity.combined(with: .offset(y: -6)))
                    }
                }
            } else {
                EmptySlot(width: cardWidth, active: targetHint)
            }

            if selectedSlot == slot, onSell != nil {
                VStack {
                    HStack {
                        Spacer()
                        Button {
                            onSell?(slot)
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: max(7, cardWidth * 0.1), weight: .bold))
                                .foregroundStyle(Ink.deep)
                                .frame(width: cardWidth * 0.28, height: cardWidth * 0.28)
                                .background(Circle().fill(Ink.text))
                        }
                        .buttonStyle(.plain)
                        .offset(x: cardWidth * 0.1, y: -cardWidth * 0.1)
                    }
                    Spacer()
                }
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            onTap?(slot)
        }
    }
}

// MARK: - Game screen

struct GameScreen: View {
    @ObservedObject var session: GameSession

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let height = geo.size.height
            let boardHeight = max(150, (height - 330) / 2)
            let cardWidth = max(52, min(82, min((width - 56) / 3, boardHeight / 2 / 1.36 - 4)))
            let shopWidth = min(80, (width - 56) / 4)

            ZStack {
                Ink.base.ignoresSafeArea()

                VStack(spacing: 0) {
                    topBar
                        .frame(height: 40)

                    if let battle = session.battle {
                        battleBody(battle: battle, cardWidth: cardWidth)
                    } else {
                        prepBody(cardWidth: cardWidth, shopWidth: shopWidth)
                    }
                }
                .padding(.bottom, 6)

                if let winner = session.resultWinner, session.match.phase == .result {
                    ResultOverlay(
                        won: winner == 0,
                        playerHP: session.player.hp,
                        enemyHP: session.enemy.hp,
                        onRestart: { session.restart() },
                        onHome: { session.goHome() }
                    )
                }

                if session.busy && session.battle == nil {
                    thinkingVeil
                }
            }
            .overlay(alignment: .bottom) {
                if session.battle != nil {
                    Button {
                        session.skipBattle()
                    } label: {
                        Image(systemName: "forward.end")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(Ink.dim)
                            .frame(width: 44, height: 30)
                    }
                    .buttonStyle(.plain)
                    .padding(.bottom, 4)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: Top bar

    private var topBar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 6) {
                Circle()
                    .fill(session.advisor.online ? Ink.text : Ink.faint)
                    .frame(width: 4, height: 4)
                Text("\(session.enemy.hp)")
                    .font(Typo.numeral(13, weight: .semibold))
                    .foregroundStyle(Ink.text)
                HealthBar(hp: session.enemy.hp, maxHP: 80, width: 60)
            }

            Spacer(minLength: 4)

            RoundMarker(round: session.match.round, isPVE: session.match.isPVE)

            Spacer(minLength: 4)

            HStack(spacing: 6) {
                HealthBar(hp: session.player.hp, maxHP: 80, width: 60, alignTrailing: true)
                Text("\(session.player.hp)")
                    .font(Typo.numeral(13, weight: .semibold))
                    .foregroundStyle(Ink.text)
            }

            Button {
                session.showSettings = true
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 15, weight: .regular))
                    .foregroundStyle(Ink.dim)
                    .frame(width: 26, height: 26)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.top, 2)
    }

    // MARK: Prep

    private func prepBody(cardWidth: CGFloat, shopWidth: CGFloat) -> some View {
        VStack(spacing: 0) {
            TeamBoard(
                tiles: enemyTiles,
                side: 1,
                cardWidth: cardWidth,
                showBar: false,
                selectedSlot: nil,
                activeKey: nil,
                popup: nil,
                onTap: nil
            )
            .padding(.top, 6)

            centerRule

            TeamBoard(
                tiles: playerTiles,
                side: 0,
                cardWidth: cardWidth,
                showBar: false,
                selectedSlot: selectedSlot,
                activeKey: nil,
                popup: nil,
                onTap: { slot in
                    session.tapSlot(slot)
                },
                onSell: { _ in
                    session.sellSelected()
                }
            )
            .padding(.bottom, 4)

            Spacer(minLength: 0)

            handStrip
            shopRow(shopWidth: shopWidth)
            actionBar
        }
    }

    private var enemyTiles: [Int: TileModel] {
        var result: [Int: TileModel] = [:]
        for (slot, unit) in session.enemy.board.enumerated() {
            if let unit = unit {
                result[slot] = TileModel.from(unit: unit)
            }
        }
        return result
    }

    private var playerTiles: [Int: TileModel] {
        var result: [Int: TileModel] = [:]
        for (slot, unit) in session.player.board.enumerated() {
            if let unit = unit {
                result[slot] = TileModel.from(unit: unit)
            }
        }
        return result
    }

    private var selectedSlot: Int? {
        if case .unit(let slot) = session.selection { return slot }
        return nil
    }

    private var centerRule: some View {
        HStack(spacing: 10) {
            Rectangle().fill(Ink.line).frame(height: 0.6)
            Image(systemName: "diamond")
                .font(.system(size: 5, weight: .regular))
                .foregroundStyle(Ink.faint)
            Rectangle().fill(Ink.line).frame(height: 0.6)
        }
        .padding(.horizontal, 46)
        .frame(height: 22)
    }

    // MARK: Hand

    private var handStrip: some View {
        Group {
            if session.player.hand.isEmpty {
                Color.clear.frame(height: 6)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 7) {
                        ForEach(session.player.hand) { card in
                            CardFace(
                                card: card,
                                width: 54,
                                selected: session.selection == .hand(card.id)
                            )
                            .overlay(alignment: .topTrailing) {
                                if session.selection == .hand(card.id) {
                                    Button {
                                        session.sellSelected()
                                    } label: {
                                        Image(systemName: "xmark")
                                            .font(.system(size: 6, weight: .bold))
                                            .foregroundStyle(Ink.deep)
                                            .frame(width: 14, height: 14)
                                            .background(Circle().fill(Ink.text))
                                    }
                                    .buttonStyle(.plain)
                                    .offset(x: 4, y: -4)
                                }
                            }
                            .onTapGesture {
                                session.tapHand(card.id)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 6)
                }
                .frame(height: 86)
            }
        }
    }

    // MARK: Shop

    private func shopRow(shopWidth: CGFloat) -> some View {
        HStack(spacing: 8) {
            ForEach(0..<ShopTable.shopSize, id: \.self) { index in
                if let card = session.player.shop[index] {
                    CardFace(
                        card: card,
                        width: shopWidth,
                        dimmed: session.player.gold < card.price,
                        showPrice: true
                    )
                    .onTapGesture {
                        session.tapShop(index)
                    }
                } else {
                    EmptySlot(width: shopWidth)
                }
            }
        }
        .frame(height: shopWidth * 1.36 + 2)
        .padding(.top, 2)
    }

    // MARK: Action bar

    private var actionBar: some View {
        HStack(spacing: 12) {
            Button {
                session.reroll()
            } label: {
                IconButton(symbol: "arrow.clockwise", size: 16, badge: "\(ShopTable.rerollCost)", enabled: session.canReroll)
            }
            .buttonStyle(.plain)

            Button {
                session.levelUp()
            } label: {
                IconButton(
                    symbol: "arrow.up",
                    size: 16,
                    badge: session.canLevel ? "\(session.levelCost)" : nil,
                    enabled: session.canLevel
                )
            }
            .buttonStyle(.plain)

            Spacer(minLength: 0)

            HStack(spacing: 4) {
                Image(systemName: "diamond.fill")
                    .font(.system(size: 8, weight: .regular))
                    .foregroundStyle(Ink.dim)
                Text("\(session.player.gold)")
                    .font(Typo.numeral(15, weight: .semibold))
                    .foregroundStyle(Ink.text)
            }

            HStack(spacing: 4) {
                Image(systemName: "heart.fill")
                    .font(.system(size: 8, weight: .regular))
                    .foregroundStyle(Ink.dim)
                Text("\(session.player.hp)")
                    .font(Typo.numeral(15, weight: .semibold))
                    .foregroundStyle(Ink.text)
            }

            Spacer(minLength: 0)

            Button {
                session.ready()
            } label: {
                PrimaryButton(symbol: "play.fill", size: 18)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .frame(height: 52)
    }

    // MARK: Battle

    private func battleBody(battle: BattleDisplay, cardWidth: CGFloat) -> some View {
        VStack(spacing: 0) {
            TeamBoard(
                tiles: battleTiles(battle: battle, side: 1),
                side: 1,
                cardWidth: cardWidth,
                showBar: true,
                selectedSlot: nil,
                activeKey: battle.actorKey,
                popup: battle.popup,
                onTap: nil
            )
            .padding(.top, 6)

            centerRule

            TeamBoard(
                tiles: battleTiles(battle: battle, side: 0),
                side: 0,
                cardWidth: cardWidth,
                showBar: true,
                selectedSlot: nil,
                activeKey: battle.actorKey,
                popup: battle.popup,
                onTap: nil
            )

            Spacer(minLength: 0)

            HStack(spacing: 10) {
                if let winner = battle.outcome.winner {
                    Image(systemName: winner == 0 ? "checkmark" : "xmark")
                        .font(.system(size: 13, weight: .light))
                        .foregroundStyle(Ink.dim)
                } else {
                    Image(systemName: "minus")
                        .font(.system(size: 13, weight: .light))
                        .foregroundStyle(Ink.dim)
                }
            }
            .frame(height: 70)
        }
        .contentShape(Rectangle())
        .onTapGesture {
            session.skipBattle()
        }
    }

    private func battleTiles(battle: BattleDisplay, side: Int) -> [Int: TileModel] {
        var result: [Int: TileModel] = [:]
        for unit in battle.units where unit.side == side {
            result[unit.slot] = TileModel.from(battle: unit)
        }
        return result
    }

    // MARK: Veil

    private var thinkingVeil: some View {
        ZStack {
            Ink.deep.opacity(0.55).ignoresSafeArea()
            ProgressView()
                .progressViewStyle(.circular)
                .tint(Ink.text)
                .scaleEffect(0.9)
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Result overlay

struct ResultOverlay: View {
    let won: Bool
    let playerHP: Int
    let enemyHP: Int
    let onRestart: () -> Void
    let onHome: () -> Void

    var body: some View {
        ZStack {
            Ink.deep.opacity(0.96).ignoresSafeArea()
            VStack(spacing: 30) {
                Image(systemName: won ? "checkmark" : "xmark")
                    .font(.system(size: 58, weight: .ultraLight))
                    .foregroundStyle(Ink.text)

                HStack(spacing: 14) {
                    Text("\(playerHP)")
                        .font(Typo.numeral(22, weight: .semibold))
                        .foregroundStyle(Ink.text)
                    Rectangle()
                        .fill(Ink.strong)
                        .frame(width: 1, height: 14)
                    Text("\(enemyHP)")
                        .font(Typo.numeral(22, weight: .regular))
                        .foregroundStyle(Ink.dim)
                }

                HStack(spacing: 16) {
                    Button(action: onHome) {
                        IconButton(symbol: "house", size: 18)
                    }
                    .buttonStyle(.plain)

                    Button(action: onRestart) {
                        PrimaryButton(symbol: "arrow.counterclockwise", size: 18)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
