import Foundation
import SwiftUI

// MARK: - Card face (shop / hand)

struct CardFace: View {
    let card: CardInstance
    var width: CGFloat = 76
    var selected = false
    var dimmed = false
    var showPrice = false
    var showName = true

    private var definition: CardDef { card.def }
    private var corner: CGFloat { width * 0.09 }
    private var nameSize: CGFloat { max(7, width * 0.13) }
    private var glyphSize: CGFloat { width * 0.34 }

    private var effectiveATK: Int {
        definition.atk + card.quality.atkBonus + card.bonusATK
    }

    private var effectiveHP: Int {
        definition.hp + card.quality.hpBonus + card.bonusHP
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 0) {
                Text(card.quality.numeral)
                    .font(Typo.numeral(max(7, width * 0.125), weight: .medium))
                    .foregroundStyle(Ink.dim)
                Spacer(minLength: 0)
                if let faction = definition.faction {
                    Text(faction.mark)
                        .font(Typo.label(max(7, width * 0.125), weight: .medium))
                        .foregroundStyle(Ink.faint)
                }
            }
            Spacer(minLength: 0)
            glyph
            Spacer(minLength: 0)
            if showName {
                Text(definition.name)
                    .font(Typo.label(nameSize, weight: .medium))
                    .foregroundStyle(Ink.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                    .frame(maxWidth: .infinity)
            }
            Spacer().frame(height: max(1, width * 0.035))
            stats
                .frame(height: max(9, width * 0.16))
        }
        .padding(width * 0.075)
        .frame(width: width, height: width * 1.36)
        .background(
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .fill(Color(white: 0.085 + card.quality.fillLift))
        )
        .overlay(
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .strokeBorder(
                    Ink.text.opacity(selected ? 0.95 : card.quality.lineOpacity),
                    lineWidth: selected ? 1.8 : card.quality.lineWidth
                )
        )
        .overlay(alignment: .bottomTrailing) {
            if showPrice {
                Text("\(card.price)")
                    .font(Typo.numeral(max(8, width * 0.135), weight: .semibold))
                    .foregroundStyle(Ink.text)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 0.5)
                    .background(Capsule().fill(Ink.deep))
                    .overlay(Capsule().stroke(Ink.line, lineWidth: 0.6))
                    .offset(x: width * 0.05, y: width * 0.05)
            }
        }
        .shadow(color: selected ? Ink.text.opacity(0.16) : .clear, radius: width * 0.14)
        .opacity(dimmed ? 0.4 : 1)
    }

    @ViewBuilder
    private var glyph: some View {
        if definition.kind == .character {
            Text(definition.trait?.mark ?? "·")
                .font(.system(size: glyphSize, weight: .ultraLight))
                .foregroundStyle(Ink.text.opacity(0.92))
        } else {
            Image(systemName: definition.kind.symbol)
                .font(.system(size: glyphSize * 0.74, weight: .ultraLight))
                .foregroundStyle(Ink.text.opacity(0.86))
        }
    }

    @ViewBuilder
    private var stats: some View {
        if definition.kind == .character {
            HStack(spacing: width * 0.05) {
                Text("\(effectiveATK)")
                    .font(Typo.numeral(max(8, width * 0.17), weight: .semibold))
                    .foregroundStyle(Ink.text)
                Text("/")
                    .font(Typo.numeral(max(7, width * 0.12)))
                    .foregroundStyle(Ink.faint)
                Text("\(effectiveHP)")
                    .font(Typo.numeral(max(8, width * 0.17), weight: .regular))
                    .foregroundStyle(Ink.dim)
            }
        } else {
            Text(bonusText)
                .font(Typo.label(max(8, width * 0.13), weight: .medium))
                .foregroundStyle(Ink.dim)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
    }

    private var bonusText: String {
        let qualityBonus = card.quality.rawValue
        switch definition.kind {
        case .weapon:
            return "+\(definition.atk + qualityBonus)"
        case .item:
            if definition.armor > 0 {
                return "甲\(definition.armor + qualityBonus)"
            }
            if definition.shield > 0 {
                return "盾\(definition.shield + qualityBonus)"
            }
            if definition.hp > 0 {
                return "+\(definition.hp + qualityBonus * 2)"
            }
            return "+\(definition.atk + qualityBonus)"
        case .throwable, .consumable:
            return ""
        case .character:
            return ""
        }
    }
}

// MARK: - Board unit tile

struct UnitTile: View {
    let name: String
    let quality: Quality
    let faction: Faction?
    let traitMark: String
    let atk: Int
    let hp: Int
    let maxHP: Int
    var width: CGFloat = 76
    var selected = false
    var dimmed = false
    var active = false
    var dead = false
    var pips = 0
    var showBar = true
    var shield = 0

    private var corner: CGFloat { width * 0.09 }
    private var ratio: Double {
        guard maxHP > 0 else { return 0 }
        return max(0, min(1, Double(hp) / Double(maxHP)))
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 0) {
                Text(quality.numeral)
                    .font(Typo.numeral(max(7, width * 0.115), weight: .medium))
                    .foregroundStyle(Ink.dim)
                Spacer(minLength: 0)
                if shield > 0 {
                    Text("\(shield)")
                        .font(Typo.numeral(max(7, width * 0.115), weight: .semibold))
                        .foregroundStyle(Ink.text.opacity(0.75))
                } else if let faction = faction {
                    Text(faction.mark)
                        .font(Typo.label(max(7, width * 0.115), weight: .medium))
                        .foregroundStyle(Ink.faint)
                }
            }
            Spacer(minLength: 0)
            Text(traitMark)
                .font(.system(size: width * 0.31, weight: .ultraLight))
                .foregroundStyle(Ink.text.opacity(0.9))
            Spacer(minLength: 0)
            Text(name)
                .font(Typo.label(max(7, width * 0.12), weight: .medium))
                .foregroundStyle(Ink.text)
                .lineLimit(1)
                .minimumScaleFactor(0.55)
                .frame(maxWidth: .infinity)
            Spacer().frame(height: max(1, width * 0.03))
            HStack(spacing: width * 0.04) {
                Text("\(atk)")
                    .font(Typo.numeral(max(8, width * 0.155), weight: .semibold))
                    .foregroundStyle(Ink.text)
                Text("/")
                    .font(Typo.numeral(max(7, width * 0.11)))
                    .foregroundStyle(Ink.faint)
                Text("\(hp)")
                    .font(Typo.numeral(max(8, width * 0.155), weight: .regular))
                    .foregroundStyle(Ink.dim)
                Spacer(minLength: 0)
                if pips > 0 {
                    HStack(spacing: 1.2) {
                        ForEach(0..<min(4, pips), id: \.self) { _ in
                            Circle()
                                .fill(Ink.dim)
                                .frame(width: max(1.6, width * 0.026), height: max(1.6, width * 0.026))
                        }
                    }
                }
            }
            if showBar {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Ink.ghost)
                        Capsule()
                            .fill(Ink.text.opacity(dead ? 0 : 0.72))
                            .frame(width: geo.size.width * ratio)
                    }
                }
                .frame(height: max(2, width * 0.035))
                .padding(.top, max(1.5, width * 0.025))
            }
        }
        .padding(width * 0.07)
        .frame(width: width, height: width * 1.36)
        .background(
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .fill(Color(white: 0.09 + quality.fillLift))
        )
        .overlay(
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .strokeBorder(
                    Ink.text.opacity(selected ? 0.95 : (active ? 0.85 : quality.lineOpacity)),
                    lineWidth: selected ? 1.8 : (active ? 1.6 : quality.lineWidth)
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .fill(Ink.text.opacity(active ? 0.08 : 0))
        )
        .opacity(dead ? 0.22 : (dimmed ? 0.45 : 1))
        .shadow(color: active ? Ink.text.opacity(0.2) : .clear, radius: width * 0.18)
    }
}

// MARK: - Empty board slot

struct EmptySlot: View {
    var width: CGFloat = 76
    var active = false

    var body: some View {
        RoundedRectangle(cornerRadius: width * 0.09, style: .continuous)
            .strokeBorder(
                active ? Ink.text.opacity(0.5) : Ink.faint.opacity(0.55),
                style: StrokeStyle(lineWidth: active ? 1.2 : 0.8, dash: [3, 4])
            )
            .frame(width: width, height: width * 1.36)
    }
}

// MARK: - Small chrome

struct HealthBar: View {
    let hp: Int
    let maxHP: Int
    var width: CGFloat = 120
    var alignTrailing = false

    private var ratio: Double {
        guard maxHP > 0 else { return 0 }
        return max(0, min(1, Double(hp) / Double(maxHP)))
    }

    var body: some View {
        ZStack(alignment: alignTrailing ? .trailing : .leading) {
            Capsule().fill(Ink.ghost).frame(width: width, height: 3)
            Capsule().fill(Ink.text.opacity(0.78)).frame(width: width * ratio, height: 3)
        }
    }
}

struct RoundMarker: View {
    let round: Int
    let isPVE: Bool

    var body: some View {
        HStack(spacing: 5) {
            Text(String(format: "%02d", round))
                .font(Typo.numeral(13, weight: .semibold))
                .foregroundStyle(Ink.text)
            if isPVE {
                Image(systemName: "figure.walk")
                    .font(.system(size: 8, weight: .medium))
                    .foregroundStyle(Ink.dim)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 2)
        .background(Capsule().fill(Ink.surface))
        .overlay(Capsule().stroke(Ink.line, lineWidth: 0.6))
    }
}
