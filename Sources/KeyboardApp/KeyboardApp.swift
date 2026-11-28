import SwiftUI
import UIKit

@main
struct IPAKeyboardApp: App {
    @StateObject private var model = SettingsModel()
    private let launchOptions = LaunchOptions.current

    var body: some Scene {
        WindowGroup {
            if launchOptions.showsKeyboardPreview || launchOptions.showsSettingsPanel {
                PreviewScene(options: launchOptions)
            } else {
                RootView()
                    .environmentObject(model)
            }
        }
    }
}

struct LaunchOptions {
    enum Appearance {
        case native
        case dark
        case image
        case darkImage
    }

    var showsKeyboardPreview = false
    var showsSettingsPanel = false
    var appearance: Appearance = .native
    var showsMockCandidates = false

    static var current: LaunchOptions {
        let arguments = ProcessInfo.processInfo.arguments
        var options = LaunchOptions()
        options.showsKeyboardPreview = arguments.contains("-previewKeyboard")
        options.showsSettingsPanel = arguments.contains("-previewPanel")
        options.showsMockCandidates = arguments.contains("-mockCandidates")
        if let index = arguments.firstIndex(of: "-appearance"), index + 1 < arguments.count {
            switch arguments[index + 1] {
            case "dark":
                options.appearance = .dark
            case "image":
                options.appearance = .image
            case "darkImage":
                options.appearance = .darkImage
            default:
                options.appearance = .native
            }
        }
        return options
    }
}

final class SettingsModel: ObservableObject {
    private let store: KeyboardSettingsStore

    @Published private(set) var settings: KeyboardSettings
    @Published private(set) var backgroundImage: UIImage?
    @Published private(set) var statusMessage: String?

    init() {
        let resolvedStore = KeyboardSettingsStore()
        store = resolvedStore
        let loaded = resolvedStore.load()
        settings = loaded
        backgroundImage = resolvedStore.loadBackgroundImage(for: loaded)
    }

    var isShared: Bool { store.isShared }
    var usesCustomBackground: Bool { settings.usesCustomBackground && backgroundImage != nil }

    func setBlurRadius(_ radius: Double) {
        settings.blurRadius = min(max(radius, KeyboardSettingsStore.minimumBlurRadius), KeyboardSettingsStore.maximumBlurRadius)
        store.save(settings)
    }

    func setHapticsEnabled(_ enabled: Bool) {
        settings.hapticsEnabled = enabled
        store.save(settings)
    }

    func setBackgroundImage(_ image: UIImage) {
        guard let fileName = store.storeBackgroundImage(image) else {
            statusMessage = "图片保存失败，请换一张重试。"
            return
        }
        settings.backgroundImageFileName = fileName
        if settings.blurRadius < 1 {
            settings.blurRadius = 18
        }
        store.save(settings)
        backgroundImage = store.loadBackgroundImage(for: settings)
        statusMessage = isShared ? "已同步，键盘下次出现时生效。" : "已保存到本 App。"
    }

    func removeBackgroundImage() {
        store.removeBackgroundImage()
        settings.backgroundImageFileName = nil
        store.save(settings)
        backgroundImage = nil
        statusMessage = "已恢复原生外观。"
    }

    /// Works without App Groups: the keyboard reads the clipboard from its
    /// in-keyboard settings panel.
    func copyBackgroundToPasteboard() {
        guard let image = backgroundImage else {
            statusMessage = "请先选择一张照片。"
            return
        }
        UIPasteboard.general.image = image
        statusMessage = "已复制。打开键盘长按 🌐 →「键盘设置」→「粘贴」即可应用。"
    }

    func clearStatus() {
        statusMessage = nil
    }
}
