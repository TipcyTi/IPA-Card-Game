import UIKit

enum KeyboardImageSource {
    case photoLibrary
    case pasteboard
    case remove
}

protocol KeyboardSettingsPanelDelegate: AnyObject {
    func settingsPanelDidFinish(_ panel: KeyboardSettingsPanel)
    func settingsPanel(_ panel: KeyboardSettingsPanel, didChangeBlurRadius radius: Double)
    func settingsPanel(_ panel: KeyboardSettingsPanel, didRequestImageFrom source: KeyboardImageSource)
}

/// In-keyboard settings so appearance can be configured even when the app and
/// the extension cannot share an App Group container (unsigned / free signing).
final class KeyboardSettingsPanel: UIView {
    weak var delegate: KeyboardSettingsPanelDelegate?

    private var settings: KeyboardSettings
    private let hasFullAccess: Bool
    private let isShared: Bool
    private var theme: KeyboardTheme = .nativeLight()
    private var messageTimer: Timer?

    private let titleLabel = UILabel()
    private let doneButton = UIButton(type: .system)
    private let thumbnailView = UIImageView()
    private let backgroundLabel = UILabel()
    private let pickButton = UIButton(type: .system)
    private let pasteButton = UIButton(type: .system)
    private let removeButton = UIButton(type: .system)
    private let blurLabel = UILabel()
    private let blurSlider = UISlider()
    private let blurValueLabel = UILabel()
    private let previewView = KeyboardBackgroundView()
    private let hintLabel = UILabel()
    private let topSeparator = UIView()
    private let middleSeparator = UIView()
    private var currentThumbnail: UIImage?

    init(settings: KeyboardSettings, hasFullAccess: Bool, isShared: Bool) {
        self.settings = settings
        self.hasFullAccess = hasFullAccess
        self.isShared = isShared
        super.init(frame: .zero)
        clipsToBounds = true

        titleLabel.text = "键盘设置"
        titleLabel.font = UIFont.systemFont(ofSize: 17, weight: .semibold)
        addSubview(titleLabel)

        doneButton.setTitle("完成", for: .normal)
        doneButton.titleLabel?.font = UIFont.systemFont(ofSize: 17, weight: .regular)
        doneButton.addTarget(self, action: #selector(handleDone), for: .touchUpInside)
        addSubview(doneButton)

        thumbnailView.contentMode = .scaleAspectFill
        thumbnailView.clipsToBounds = true
        thumbnailView.layer.cornerRadius = 6
        thumbnailView.layer.cornerCurve = .continuous
        thumbnailView.backgroundColor = UIColor(white: 0.5, alpha: 0.18)
        addSubview(thumbnailView)

        backgroundLabel.text = "背景图片"
        backgroundLabel.font = UIFont.systemFont(ofSize: 15, weight: .regular)
        addSubview(backgroundLabel)

        configureTextButton(pickButton, title: "选择照片", action: #selector(handlePick))
        configureTextButton(pasteButton, title: "粘贴", action: #selector(handlePaste))
        configureTextButton(removeButton, title: "移除", action: #selector(handleRemove))
        addSubview(pickButton)
        addSubview(pasteButton)
        addSubview(removeButton)

        blurLabel.text = "高斯模糊"
        blurLabel.font = UIFont.systemFont(ofSize: 15, weight: .regular)
        addSubview(blurLabel)

        blurSlider.minimumValue = Float(KeyboardSettingsStore.minimumBlurRadius)
        blurSlider.maximumValue = Float(KeyboardSettingsStore.maximumBlurRadius)
        blurSlider.value = Float(settings.blurRadius)
        blurSlider.addTarget(self, action: #selector(handleBlurChange), for: .valueChanged)
        addSubview(blurSlider)

        blurValueLabel.font = UIFont.monospacedDigitSystemFont(ofSize: 14, weight: .regular)
        blurValueLabel.textAlignment = .right
        addSubview(blurValueLabel)

        previewView.layer.cornerRadius = 8
        previewView.layer.cornerCurve = .continuous
        previewView.clipsToBounds = true
        addSubview(previewView)

        hintLabel.font = UIFont.systemFont(ofSize: 11, weight: .regular)
        hintLabel.numberOfLines = 0
        addSubview(hintLabel)

        addSubview(topSeparator)
        addSubview(middleSeparator)

        apply(theme: .nativeLight())
        update(settings: settings, thumbnail: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Public

    func apply(theme: KeyboardTheme) {
        self.theme = theme
        backgroundColor = theme.panelBackgroundColor
        titleLabel.textColor = .label
        backgroundLabel.textColor = .label
        blurLabel.textColor = .label
        blurValueLabel.textColor = .secondaryLabel
        hintLabel.textColor = .secondaryLabel
        topSeparator.backgroundColor = .separator
        middleSeparator.backgroundColor = .separator
        doneButton.tintColor = .systemBlue
        pickButton.tintColor = .systemBlue
        pasteButton.tintColor = .systemBlue
        removeButton.tintColor = .systemBlue
        blurSlider.minimumTrackTintColor = .systemBlue
        refreshPreview()
    }

    func update(settings: KeyboardSettings, thumbnail: UIImage?) {
        self.settings = settings
        currentThumbnail = thumbnail
        blurSlider.value = Float(settings.blurRadius)
        blurValueLabel.text = "\(Int(settings.blurRadius.rounded()))"
        thumbnailView.image = thumbnail
        blurSlider.isEnabled = settings.usesCustomBackground
        blurSlider.alpha = settings.usesCustomBackground ? 1 : 0.4
        removeButton.isEnabled = settings.usesCustomBackground
        removeButton.alpha = settings.usesCustomBackground ? 1 : 0.4
        pickButton.isEnabled = hasFullAccess
        pasteButton.isEnabled = hasFullAccess
        pickButton.alpha = hasFullAccess ? 1 : 0.4
        pasteButton.alpha = hasFullAccess ? 1 : 0.4
        refreshPreview()
        updateHint()
    }

    func showMessage(_ message: String) {
        messageTimer?.invalidate()
        hintLabel.text = message
        hintLabel.textColor = .systemOrange
        let timer = Timer(timeInterval: 2.4, repeats: false) { [weak self] _ in
            self?.updateHint()
        }
        RunLoop.main.add(timer, forMode: .common)
        messageTimer = timer
    }

    func showFullAccessHint() {
        showMessage("请到 设置 › 通用 › 键盘 › 键盘 中开启「允许完全访问」后再从相册选择。")
    }

    // MARK: - Layout

    override func layoutSubviews() {
        super.layoutSubviews()
        let width = bounds.width

        titleLabel.frame = CGRect(x: 16, y: 8, width: 200, height: 28)
        doneButton.frame = CGRect(x: width - 74, y: 4, width: 62, height: 36)

        thumbnailView.frame = CGRect(x: 16, y: 44, width: 62, height: 40)
        backgroundLabel.frame = CGRect(x: 88, y: 44, width: 110, height: 40)

        var rightEdge = width - 12
        for button in [removeButton, pasteButton, pickButton] {
            let buttonWidth = button.intrinsicContentSize.width + 10
            rightEdge -= buttonWidth
            button.frame = CGRect(x: rightEdge, y: 44, width: buttonWidth, height: 40)
            rightEdge -= 2
        }

        blurLabel.frame = CGRect(x: 16, y: 92, width: 76, height: 40)
        blurValueLabel.frame = CGRect(x: width - 52, y: 92, width: 36, height: 40)
        blurSlider.frame = CGRect(x: 96, y: 92, width: max(60, width - 96 - 62), height: 40)

        let previewTop: CGFloat = 136
        let previewHeight = max(44, min(88, bounds.height - previewTop - 56))
        previewView.frame = CGRect(x: 16, y: previewTop, width: max(0, width - 32), height: previewHeight)
        hintLabel.frame = CGRect(
            x: 16,
            y: previewView.frame.maxY + 6,
            width: max(0, width - 32),
            height: max(0, bounds.height - previewView.frame.maxY - 12)
        )

        topSeparator.frame = CGRect(x: 0, y: 40, width: width, height: 0.5)
        middleSeparator.frame = CGRect(x: 0, y: 88, width: width, height: 0.5)
    }

    // MARK: - Actions

    @objc private func handleDone() {
        delegate?.settingsPanelDidFinish(self)
    }

    @objc private func handlePick() {
        delegate?.settingsPanel(self, didRequestImageFrom: .photoLibrary)
    }

    @objc private func handlePaste() {
        delegate?.settingsPanel(self, didRequestImageFrom: .pasteboard)
    }

    @objc private func handleRemove() {
        delegate?.settingsPanel(self, didRequestImageFrom: .remove)
    }

    @objc private func handleBlurChange() {
        blurValueLabel.text = "\(Int(blurSlider.value.rounded()))"
        delegate?.settingsPanel(self, didChangeBlurRadius: Double(blurSlider.value))
    }

    // MARK: - Helpers

    private func configureTextButton(_ button: UIButton, title: String, action: Selector) {
        button.setTitle(title, for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 14, weight: .regular)
        button.addTarget(self, action: action, for: .touchUpInside)
    }

    private func refreshPreview() {
        previewView.apply(
            photo: settings.usesCustomBackground ? currentThumbnail : nil,
            blurRadius: settings.usesCustomBackground ? settings.clampedBlurRadius : 0,
            theme: KeyboardTheme.theme(for: traitCollection, customBackground: settings.usesCustomBackground)
        )
    }

    private func updateHint() {
        hintLabel.textColor = .secondaryLabel
        var lines: [String] = []
        if !hasFullAccess {
            lines.append("未开启「完全访问」：暂不能选图或粘贴。")
        }
        if !isShared {
            lines.append("App 与键盘未共享，以键盘内设置为准。")
        }
        lines.append("改动立即生效；长按 🌐 重新打开（无地球键时按住空格）。")
        hintLabel.text = lines.joined(separator: "\n")
    }
}
