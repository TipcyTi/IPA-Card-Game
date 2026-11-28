import SwiftUI
import UIKit

/// Renders the in-keyboard settings panel for review and documentation.
struct SettingsPanelPreview: UIViewRepresentable {
    var colorScheme: ColorScheme = .light

    func makeUIView(context: Context) -> KeyboardSettingsPanel {
        KeyboardSettingsPanel(settings: Self.previewSettings, hasFullAccess: true, isShared: false)
    }

    func updateUIView(_ uiView: KeyboardSettingsPanel, context: Context) {
        let traits = UITraitCollection(userInterfaceStyle: colorScheme == .dark ? .dark : .light)
        uiView.apply(theme: KeyboardTheme.theme(for: traits, customBackground: false))
        uiView.update(settings: Self.previewSettings, thumbnail: SampleImage.make())
    }

    private static let previewSettings = KeyboardSettings(
        backgroundImageFileName: "preview.jpg",
        blurRadius: 18,
        hapticsEnabled: true
    )
}
