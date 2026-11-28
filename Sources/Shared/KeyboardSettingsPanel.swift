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

/// In-keyboard appearance panel. Monochrome, icon only, no instructional copy.
final class KeyboardSettingsPanel: UIView {
    weak var delegate: KeyboardSettingsPanelDelegate?

    private var settings: KeyboardSettings
    private let hasFullAccess: Bool
    private let isShared: Bool
    private var theme: KeyboardTheme = .nativeLight()
    private var currentThumbnail: UIImage?

    private let titleLabel = UILabel()
    private let doneButton = UIButton(type: .system)
    private let thumbnailView = UIImageView()
    private let photoButton = UIButton(type: .system)
    private let pasteButton = UIButton(type: .system)
    private let removeButton = UIButton(type: .system)
    private let blurSlider = UISlider()
    private let blurValueLabel = UILabel()
    private let previewView = KeyboardBackgroundView()
    private let topSeparator = UIView()
    private let middleSeparator = UIView()

    init(settings: KeyboardSettings, hasFullAccess: Bool, isShared: Bool) {
        self.settings = settings
        self.hasFullAccess = hasFullAccess
        self.isShared = isShared
        super.init(frame: .zero)
        clipsToBounds = true

        titleLabel.text = "设置"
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
        thumbnailView.backgroundColor = UIColor(white: 0.5, alpha: 0.15)
        addSubview(thumbnailView)

        configureIconButton(photoButton, systemName: "photo", action: #selector(handlePick))
        configureIconButton(pasteButton, systemName: "doc.on.doc", action: #selector(handlePaste))
        configureIconButton(removeButton, systemName: "trash", action: #selector(handleRemove))
        addSubview(photoButton)
        addSubview(pasteButton)
        addSubview(removeButton)

        blurSlider.minimumValue = Float(KeyboardSettingsStore.minimumBlurRadius)
        blurSlider.maximumValue = Float(KeyboardSettingsStore.maximumBlurRadius)
        blurSlider.value = Float(settings.blurRadius)
        blurSlider.addTarget(self, action: #selector(handleBlurChange), for: .valueChanged)
        addSubview(blurSlider)

        blurValueLabel.font = UIFont.monospacedDigitSystemFont(ofSize: 13, weight: .regular)
        blurValueLabel.textAlignment = .right
        addSubview(blurValueLabel)

        previewView.layer.cornerRadius = 8
        previewView.layer.cornerCurve = .continuous
        previewView.clipsToBounds = true
        addSubview(previewView)

        topSeparator.isUserInteractionEnabled = false
        middleSeparator.isUserInteractionEnabled = false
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
        doneButton.tintColor = .label
        blurValueLabel.textColor = .secondaryLabel
        photoButton.tintColor = .label
        pasteButton.tintColor = .label
        removeButton.tintColor = .label
        blurSlider.minimumTrackTintColor = .label
        blurSlider.maximumTrackTintColor = UIColor(white: 0.5, alpha: 0.3)
        topSeparator.backgroundColor = .separator
        middleSeparator.backgroundColor = .separator
        refreshPreview()
    }

    func update(settings: KeyboardSettings, thumbnail: UIImage?) {
        self.settings = settings
        currentThumbnail = thumbnail
        blurSlider.value = Float(settings.blurRadius)
        blurValueLabel.text = "\(Int(settings.blurRadius.rounded()))"
        thumbnailView.image = thumbnail

        let hasPhoto = settings.usesCustomBackground
        blurSlider.isEnabled = hasPhoto
        removeButton.isEnabled = hasPhoto
        photoButton.isEnabled = hasFullAccess
        pasteButton.isEnabled = hasFullAccess

        blurSlider.alpha = hasPhoto ? 1 : 0.25
        removeButton.alpha = hasPhoto ? 1 : 0.25
        photoButton.alpha = hasFullAccess ? 1 : 0.25
        pasteButton.alpha = hasFullAccess ? 1 : 0.25

        refreshPreview()
    }

    // MARK: - Layout

    override func layoutSubviews() {
        super.layoutSubviews()
        let width = bounds.width

        titleLabel.frame = CGRect(x: 16, y: 8, width: 160, height: 28)
        doneButton.frame = CGRect(x: width - 76, y: 4, width: 64, height: 36)

        thumbnailView.frame = CGRect(x: 16, y: 44, width: 62, height: 40)

        var rightEdge = width - 16
        for button in [removeButton, pasteButton, photoButton] {
            rightEdge -= 38
            button.frame = CGRect(x: rightEdge, y: 44, width: 38, height: 40)
            rightEdge -= 8
        }

        blurValueLabel.frame = CGRect(x: width - 56, y: 92, width: 40, height: 40)
        blurSlider.frame = CGRect(x: 16, y: 92, width: max(60, width - 16 - 68 - 12), height: 40)

        let previewTop: CGFloat = 136
        previewView.frame = CGRect(
            x: 16,
            y: previewTop,
            width: max(0, width - 32),
            height: max(44, bounds.height - previewTop - 14)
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

    private func configureIconButton(_ button: UIButton, systemName: String, action: Selector) {
        let configuration = UIImage.SymbolConfiguration(pointSize: 18, weight: .regular)
        button.setImage(UIImage(systemName: systemName, withConfiguration: configuration), for: .normal)
        button.tintColor = .label
        button.addTarget(self, action: action, for: .touchUpInside)
    }

    private func refreshPreview() {
        previewView.apply(
            photo: settings.usesCustomBackground ? currentThumbnail : nil,
            blurRadius: settings.usesCustomBackground ? settings.clampedBlurRadius : 0,
            theme: KeyboardTheme.theme(for: traitCollection, customBackground: settings.usesCustomBackground)
        )
    }
}
