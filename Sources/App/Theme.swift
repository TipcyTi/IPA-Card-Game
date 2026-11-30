import SwiftUI

// MARK: - Palette (strictly monochrome)

enum Ink {
    static let base = Color(red: 0.035, green: 0.035, blue: 0.041)
    static let deep = Color(red: 0.016, green: 0.016, blue: 0.020)
    static let surface = Color(red: 0.075, green: 0.075, blue: 0.084)
    static let raised = Color(red: 0.115, green: 0.115, blue: 0.126)
    static let line = Color.white.opacity(0.13)
    static let strong = Color.white.opacity(0.34)
    static let text = Color(red: 0.955, green: 0.955, blue: 0.955)
    static let dim = Color.white.opacity(0.52)
    static let faint = Color.white.opacity(0.26)
    static let ghost = Color.white.opacity(0.08)
}

enum Typo {
    static func numeral(_ size: CGFloat, weight: Font.Weight = .medium) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }

    static func display(_ size: CGFloat, weight: Font.Weight = .light) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }

    static func label(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .default)
    }
}

// MARK: - Quality visuals (brightness only, no hue)

extension Quality {
    var lineOpacity: Double {
        switch self {
        case .green: return 0.20
        case .blue: return 0.38
        case .purple: return 0.56
        case .orange: return 0.76
        case .gold: return 0.96
        }
    }

    var lineWidth: CGFloat {
        switch self {
        case .green, .blue, .purple: return 1
        case .orange: return 1.4
        case .gold: return 1.8
        }
    }

    var fillLift: Double {
        switch self {
        case .green: return 0
        case .blue: return 0.012
        case .purple: return 0.024
        case .orange: return 0.038
        case .gold: return 0.055
        }
    }
}

// MARK: - Buttons

struct IconButton: View {
    let symbol: String
    var size: CGFloat = 18
    var badge: String?
    var enabled = true

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Image(systemName: symbol)
                .font(.system(size: size, weight: .regular))
                .foregroundStyle(enabled ? Ink.text : Ink.faint)
                .frame(width: size * 2.4, height: size * 2.4)
                .background(
                    RoundedRectangle(cornerRadius: size * 0.7, style: .continuous)
                        .fill(Ink.surface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: size * 0.7, style: .continuous)
                        .stroke(Ink.line, lineWidth: 0.8)
                )
            if let badge = badge {
                Text(badge)
                    .font(Typo.numeral(size * 0.52, weight: .semibold))
                    .foregroundStyle(enabled ? Ink.text : Ink.faint)
                    .padding(.horizontal, 3)
                    .background(
                        Capsule().fill(Ink.deep)
                    )
                    .overlay(Capsule().stroke(Ink.line, lineWidth: 0.6))
                    .offset(x: 4, y: 4)
            }
        }
        .opacity(enabled ? 1 : 0.55)
    }
}

struct PrimaryButton: View {
    let symbol: String
    var size: CGFloat = 22

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size, weight: .medium))
            .foregroundStyle(Ink.deep)
            .frame(width: size * 3, height: size * 1.7)
            .background(
                RoundedRectangle(cornerRadius: size * 0.85, style: .continuous)
                    .fill(Ink.text)
            )
    }
}
