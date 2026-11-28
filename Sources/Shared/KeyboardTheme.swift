import UIKit

extension UIColor {
    convenience init(rgb: UInt32, alpha: CGFloat = 1) {
        self.init(
            red: CGFloat((rgb >> 16) & 0xFF) / 255,
            green: CGFloat((rgb >> 8) & 0xFF) / 255,
            blue: CGFloat(rgb & 0xFF) / 255,
            alpha: alpha
        )
    }
}

/// Colours matching the native iOS keyboard, plus a translucent variant used
/// when a custom photo is set as the keyboard background.
struct KeyboardTheme {
    let backgroundColor: UIColor
    let panelBackgroundColor: UIColor
    let keyFill: UIColor
    let keyPressedFill: UIColor
    let specialKeyFill: UIColor
    let specialKeyPressedFill: UIColor
    let keyTextColor: UIColor
    let specialKeyTextColor: UIColor
    let candidateTextColor: UIColor
    let scrimColor: UIColor
    let keyShadowColor: UIColor
    let keyShadowOpacity: Float
    let highlightColor: UIColor
    let usesTranslucentKeys: Bool

    static func theme(for traits: UITraitCollection, customBackground: Bool) -> KeyboardTheme {
        let isDark = traits.userInterfaceStyle == .dark
        if customBackground {
            return isDark ? darkWithPhoto() : lightWithPhoto()
        }
        return isDark ? nativeDark() : nativeLight()
    }

    static func nativeLight() -> KeyboardTheme {
        KeyboardTheme(
            backgroundColor: UIColor(rgb: 0xD1D4DA),
            panelBackgroundColor: UIColor(rgb: 0xD1D4DA),
            keyFill: UIColor.white,
            keyPressedFill: UIColor(rgb: 0xC6C8CD),
            specialKeyFill: UIColor(rgb: 0xADB3BF),
            specialKeyPressedFill: UIColor(rgb: 0x9AA0AC),
            keyTextColor: UIColor.black,
            specialKeyTextColor: UIColor.black,
            candidateTextColor: UIColor.black,
            scrimColor: UIColor.clear,
            keyShadowColor: UIColor.black,
            keyShadowOpacity: 0.28,
            highlightColor: UIColor.clear,
            usesTranslucentKeys: false
        )
    }

    static func nativeDark() -> KeyboardTheme {
        KeyboardTheme(
            backgroundColor: UIColor(rgb: 0x1C1C1E),
            panelBackgroundColor: UIColor(rgb: 0x1C1C1E),
            keyFill: UIColor(rgb: 0x68686E),
            keyPressedFill: UIColor(rgb: 0x55555A),
            specialKeyFill: UIColor(rgb: 0x37373A),
            specialKeyPressedFill: UIColor(rgb: 0x2A2A2C),
            keyTextColor: UIColor.white,
            specialKeyTextColor: UIColor.white,
            candidateTextColor: UIColor.white,
            scrimColor: UIColor.clear,
            keyShadowColor: UIColor.clear,
            keyShadowOpacity: 0,
            highlightColor: UIColor.clear,
            usesTranslucentKeys: false
        )
    }

    static func lightWithPhoto() -> KeyboardTheme {
        KeyboardTheme(
            backgroundColor: UIColor.clear,
            panelBackgroundColor: UIColor(rgb: 0xE9EAEE),
            keyFill: UIColor(white: 1, alpha: 0.86),
            keyPressedFill: UIColor(white: 0.78, alpha: 0.92),
            specialKeyFill: UIColor(white: 1, alpha: 0.58),
            specialKeyPressedFill: UIColor(white: 0.86, alpha: 0.72),
            keyTextColor: UIColor.black,
            specialKeyTextColor: UIColor.black,
            candidateTextColor: UIColor.white,
            scrimColor: UIColor(white: 0, alpha: 0.16),
            keyShadowColor: UIColor.black,
            keyShadowOpacity: 0.18,
            highlightColor: UIColor.clear,
            usesTranslucentKeys: true
        )
    }

    static func darkWithPhoto() -> KeyboardTheme {
        KeyboardTheme(
            backgroundColor: UIColor.clear,
            panelBackgroundColor: UIColor(rgb: 0x1C1C1E),
            keyFill: UIColor(rgb: 0x5F5F66, alpha: 0.72),
            keyPressedFill: UIColor(rgb: 0x48484D, alpha: 0.86),
            specialKeyFill: UIColor(rgb: 0x2E2E31, alpha: 0.78),
            specialKeyPressedFill: UIColor(rgb: 0x232326, alpha: 0.9),
            keyTextColor: UIColor.white,
            specialKeyTextColor: UIColor.white,
            candidateTextColor: UIColor.white,
            scrimColor: UIColor(white: 0, alpha: 0.42),
            keyShadowColor: UIColor.clear,
            keyShadowOpacity: 0,
            highlightColor: UIColor.clear,
            usesTranslucentKeys: true
        )
    }
}
