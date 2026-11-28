import Foundation
import UIKit

/// User-facing appearance settings for the keyboard.
struct KeyboardSettings: Codable, Equatable {
    /// File name of the chosen background photo inside the settings directory.
    var backgroundImageFileName: String?
    /// Gaussian blur radius in points, 0...40.
    var blurRadius: Double
    /// Subtle haptic feedback on key presses.
    var hapticsEnabled: Bool

    static let defaultValue = KeyboardSettings(
        backgroundImageFileName: nil,
        blurRadius: 18,
        hapticsEnabled: true
    )

    var usesCustomBackground: Bool { backgroundImageFileName != nil }

    var clampedBlurRadius: CGFloat {
        CGFloat(min(max(blurRadius, KeyboardSettingsStore.minimumBlurRadius), KeyboardSettingsStore.maximumBlurRadius))
    }
}

/// Persists `KeyboardSettings` plus the background photo.
///
/// The store prefers the App Group container so the containing app and the
/// keyboard extension see the same data. Without the App Group entitlement the
/// store transparently falls back to the current process' own container, which
/// is why the keyboard also ships an in-keyboard settings panel.
final class KeyboardSettingsStore {
    static let appGroupIdentifier = "group.com.tipcyti.ipakeyboard"
    static let maximumBlurRadius: Double = 40
    static let minimumBlurRadius: Double = 0
    static let maximumImageDimension: CGFloat = 2200

    let directory: URL
    /// True when the shared App Group container is available to this process.
    let isShared: Bool

    init() {
        let resolved = KeyboardSettingsStore.resolveDirectory()
        directory = resolved.url
        isShared = resolved.isShared
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    var settingsURL: URL {
        directory.appendingPathComponent("settings.json")
    }

    func backgroundImageURL(for settings: KeyboardSettings) -> URL? {
        guard let fileName = settings.backgroundImageFileName else { return nil }
        let url = directory.appendingPathComponent(fileName)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    func loadBackgroundImage(for settings: KeyboardSettings) -> UIImage? {
        guard let url = backgroundImageURL(for: settings) else { return nil }
        return UIImage(contentsOfFile: url.path)
    }

    func load() -> KeyboardSettings {
        guard
            let data = try? Data(contentsOf: settingsURL),
            let decoded = try? JSONDecoder().decode(KeyboardSettings.self, from: data)
        else {
            return .defaultValue
        }
        return decoded
    }

    func save(_ settings: KeyboardSettings) {
        let normalized = KeyboardSettings(
            backgroundImageFileName: settings.backgroundImageFileName,
            blurRadius: min(max(settings.blurRadius, Self.minimumBlurRadius), Self.maximumBlurRadius),
            hapticsEnabled: settings.hapticsEnabled
        )
        guard let data = try? JSONEncoder().encode(normalized) else { return }
        try? data.write(to: settingsURL, options: .atomic)
    }

    /// Stores the photo as a JPEG and returns the generated file name.
    @discardableResult
    func storeBackgroundImage(_ image: UIImage) -> String? {
        let prepared = ImageUtilities.downsample(image, maxDimension: Self.maximumImageDimension)
        guard let data = ImageUtilities.jpegData(prepared, quality: 0.92) else { return nil }
        removeStoredBackgroundFiles()
        let name = "background.jpg"
        let url = directory.appendingPathComponent(name)
        do {
            try data.write(to: url, options: .atomic)
            return name
        } catch {
            return nil
        }
    }

    func removeBackgroundImage() {
        removeStoredBackgroundFiles()
    }

    private func removeStoredBackgroundFiles() {
        guard let files = try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil) else {
            return
        }
        for file in files where file.lastPathComponent.hasPrefix("background") {
            try? FileManager.default.removeItem(at: file)
        }
    }

    private static func resolveDirectory() -> (url: URL, isShared: Bool) {
        if let group = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier) {
            return (group.appendingPathComponent("Keyboard", isDirectory: true), true)
        }
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return (base.appendingPathComponent("Keyboard", isDirectory: true), false)
    }
}
