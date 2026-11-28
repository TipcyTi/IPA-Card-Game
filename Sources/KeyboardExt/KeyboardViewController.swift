import PhotosUI
import UIKit

class KeyboardViewController: UIInputViewController, UIInputViewAudioFeedback {
    /// Overridden by the pinyin extension.
    var keyboardLanguage: KeyboardLanguage { .english }
    private let store = KeyboardSettingsStore()
    private var settings = KeyboardSettings.defaultValue
    private var currentPhoto: UIImage?
    private let lexicon = LexiconStore()

    private let backgroundView = KeyboardBackgroundView()
    private let keyboardView = KeyboardView()

    private var keyboardHeightConstraint: NSLayoutConstraint?
    private var totalHeightConstraint: NSLayoutConstraint?
    private var appliedContentHeight: CGFloat = 0
    private var appliedTotalHeight: CGFloat = 0

    private var settingsPanel: KeyboardSettingsPanel?
    private var lastSpaceTimestamp = Date.distantPast
    private var isKeyboardAttached = false

    @objc var enableInputClicksWhenVisible: Bool { true }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear

        backgroundView.translatesAutoresizingMaskIntoConstraints = false
        keyboardView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(backgroundView)
        view.addSubview(keyboardView)

        keyboardView.delegate = self
        keyboardView.clipsToBounds = false

        let contentConstraint = keyboardView.heightAnchor.constraint(equalToConstant: 260)
        keyboardHeightConstraint = contentConstraint

        NSLayoutConstraint.activate([
            backgroundView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            backgroundView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            backgroundView.topAnchor.constraint(equalTo: view.topAnchor),
            backgroundView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            keyboardView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            keyboardView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
            keyboardView.topAnchor.constraint(equalTo: view.topAnchor),
            contentConstraint,
        ])

        let totalConstraint = view.heightAnchor.constraint(equalToConstant: 294)
        totalHeightConstraint = totalConstraint
        totalConstraint.isActive = true

        reloadSettings()
        loadLexiconIfNeeded()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        isKeyboardAttached = true
        keyboardView.resetComposition()
        reloadSettings()
        refreshKeyboard()
        loadLexiconIfNeeded()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if isKeyboardAttached {
            keyboardView.configure(language: keyboardLanguage)
            keyboardView.configure(
                keyboardType: textDocumentProxy.keyboardType ?? .default,
                isCompactHeight: traitCollection.verticalSizeClass == .compact
            )
        }
        updateKeyboardHeightIfNeeded()
        if let settingsPanel {
            settingsPanel.frame = keyboardView.frame
            settingsPanel.autoresizingMask = [.flexibleWidth]
        }
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if previousTraitCollection?.userInterfaceStyle != traitCollection.userInterfaceStyle {
            updateTheme()
        }
        if previousTraitCollection?.verticalSizeClass != traitCollection.verticalSizeClass {
            keyboardView.configure(language: keyboardLanguage)
            keyboardView.configure(
                keyboardType: textDocumentProxy.keyboardType ?? .default,
                isCompactHeight: traitCollection.verticalSizeClass == .compact
            )
            view.setNeedsLayout()
        }
    }

    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        isKeyboardAttached = true
        keyboardView.configure(language: keyboardLanguage)
        keyboardView.configure(
            keyboardType: textDocumentProxy.keyboardType ?? .default,
            isCompactHeight: traitCollection.verticalSizeClass == .compact
        )
        keyboardView.refreshState()
        updateCandidates()
    }

    // MARK: - Height

    private func updateKeyboardHeightIfNeeded() {
        let width = view.bounds.width
        guard width > 0 else { return }
        let compactHeight = traitCollection.verticalSizeClass == .compact
        let contentHeight = keyboardView.contentHeight(forWidth: width, isCompactHeight: compactHeight)
        let bottomInset = max(view.safeAreaInsets.bottom, view.window?.safeAreaInsets.bottom ?? 0)
        let totalHeight = contentHeight + bottomInset
        guard abs(contentHeight - appliedContentHeight) > 0.5 || abs(totalHeight - appliedTotalHeight) > 0.5 else {
            return
        }
        appliedContentHeight = contentHeight
        appliedTotalHeight = totalHeight
        keyboardHeightConstraint?.constant = contentHeight
        totalHeightConstraint?.constant = totalHeight
    }

    // MARK: - Settings & theme

    private func reloadSettings() {
        settings = store.load()
        currentPhoto = store.loadBackgroundImage(for: settings)
        updateTheme()
    }

    private func updateTheme() {
        let theme = KeyboardTheme.theme(for: traitCollection, customBackground: settings.usesCustomBackground)
        keyboardView.apply(theme: theme)
        keyboardView.hapticsEnabled = settings.hapticsEnabled && hasFullAccess
        backgroundView.apply(
            photo: settings.usesCustomBackground ? currentPhoto : nil,
            blurRadius: settings.usesCustomBackground ? settings.clampedBlurRadius : 0,
            theme: theme
        )
        settingsPanel?.apply(theme: KeyboardTheme.theme(for: traitCollection, customBackground: false))
    }

    private func refreshKeyboard() {
        keyboardView.configure(language: keyboardLanguage)
        keyboardView.configure(
            keyboardType: textDocumentProxy.keyboardType ?? .default,
            isCompactHeight: traitCollection.verticalSizeClass == .compact
        )
        keyboardView.refreshState()
        updateCandidates()
        updateTheme()
    }

    private func loadLexiconIfNeeded() {
        lexicon.load(using: self) { [weak self] in
            self?.updateCandidates()
        }
    }

    private func updateCandidates() {
        guard keyboardLanguage == .english else { return }
        let context = textDocumentProxy.documentContextBeforeInput ?? ""
        let token = LexiconStore.token(in: context)
        if token.isEmpty {
            keyboardView.setCandidates([])
        } else {
            keyboardView.setCandidates(lexicon.completions(for: token))
        }
    }

    // MARK: - Settings panel

    private func presentSettingsPanel() {
        guard settingsPanel == nil else { return }
        let panel = KeyboardSettingsPanel(
            settings: settings,
            hasFullAccess: hasFullAccess,
            isShared: store.isShared
        )
        panel.delegate = self
        panel.frame = keyboardView.frame
        panel.autoresizingMask = [.flexibleWidth]
        panel.apply(theme: KeyboardTheme.theme(for: traitCollection, customBackground: false))
        panel.update(settings: settings, thumbnail: settings.usesCustomBackground ? currentPhoto : nil)
        view.addSubview(panel)
        settingsPanel = panel
        keyboardView.isHidden = true
        UIDevice.current.playInputClick()
    }

    private func dismissSettingsPanel() {
        settingsPanel?.removeFromSuperview()
        settingsPanel = nil
        keyboardView.isHidden = false
        updateTheme()
    }

    private func presentPhotoPicker() {
        guard hasFullAccess, presentedViewController == nil else { return }
        var configuration = PHPickerConfiguration()
        configuration.filter = .images
        configuration.selectionLimit = 1
        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = self
        present(picker, animated: true)
    }

    private func applyPastedImage() {
        guard hasFullAccess, let image = UIPasteboard.general.image else { return }
        applyBackgroundImage(image)
    }

    private func applyBackgroundImage(_ image: UIImage) {
        guard let fileName = store.storeBackgroundImage(image) else { return }
        settings.backgroundImageFileName = fileName
        if settings.blurRadius < 1 {
            settings.blurRadius = 18
        }
        store.save(settings)
        currentPhoto = store.loadBackgroundImage(for: settings)
        updateTheme()
        settingsPanel?.update(settings: settings, thumbnail: currentPhoto)
    }

    private func removeBackgroundImage() {
        store.removeBackgroundImage()
        settings.backgroundImageFileName = nil
        store.save(settings)
        currentPhoto = nil
        updateTheme()
        settingsPanel?.update(settings: settings, thumbnail: nil)
    }
}

// MARK: - KeyboardViewDelegate

extension KeyboardViewController: KeyboardViewDelegate {
    func keyboardView(_ keyboardView: KeyboardView, insertText text: String) {
        textDocumentProxy.insertText(text)
        keyboardView.refreshState()
        updateCandidates()
    }

    func keyboardViewDeleteBackward(_ keyboardView: KeyboardView) {
        textDocumentProxy.deleteBackward()
        keyboardView.refreshState()
        updateCandidates()
    }

    func keyboardViewDidTapSpace(_ keyboardView: KeyboardView) {
        let context = textDocumentProxy.documentContextBeforeInput ?? ""
        let token = LexiconStore.token(in: context)

        if !token.isEmpty, let expansion = lexicon.expansion(for: token) {
            for _ in 0..<token.count {
                textDocumentProxy.deleteBackward()
            }
            textDocumentProxy.insertText(expansion)
            textDocumentProxy.insertText(" ")
            lastSpaceTimestamp = Date()
            keyboardView.refreshState()
            updateCandidates()
            return
        }

        if context.hasSuffix(" "), Date().timeIntervalSince(lastSpaceTimestamp) < 0.5 {
            textDocumentProxy.deleteBackward()
            textDocumentProxy.insertText(". ")
            lastSpaceTimestamp = .distantPast
            keyboardView.refreshState()
            updateCandidates()
            return
        }

        textDocumentProxy.insertText(" ")
        lastSpaceTimestamp = Date()
        keyboardView.refreshState()
        updateCandidates()
    }

    func keyboardViewDidTapReturn(_ keyboardView: KeyboardView) {
        textDocumentProxy.insertText("\n")
        keyboardView.refreshState()
        updateCandidates()
    }

    func keyboardViewDidTapGlobe(_ keyboardView: KeyboardView) {
        advanceToNextInputMode()
    }

    func keyboardViewDidLongPressGlobe(_ keyboardView: KeyboardView) {
        presentSettingsPanel()
    }

    func keyboardView(_ keyboardView: KeyboardView, didSelectCandidate candidate: String) {
        let context = textDocumentProxy.documentContextBeforeInput ?? ""
        let token = LexiconStore.token(in: context)
        if !token.isEmpty {
            for _ in 0..<token.count {
                textDocumentProxy.deleteBackward()
            }
        }
        textDocumentProxy.insertText(candidate)
        textDocumentProxy.insertText(" ")
        keyboardView.refreshState()
        updateCandidates()
    }

    func keyboardViewNeedsCapitalization(_ keyboardView: KeyboardView) -> Bool {
        guard keyboardLanguage == .english else { return false }
        switch textDocumentProxy.autocapitalizationType {
        case .none:
            return false
        case .allCharacters:
            return true
        case .words:
            let context = textDocumentProxy.documentContextBeforeInput ?? ""
            guard let last = context.last else { return true }
            return last == " " || last == "\n"
        default:
            return Self.sentenceNeedsCapitalization(textDocumentProxy.documentContextBeforeInput ?? "")
        }
    }

    func keyboardViewReturnKeyTitle(_ keyboardView: KeyboardView) -> String {
        switch textDocumentProxy.returnKeyType {
        case .go: return "go"
        case .google: return "google"
        case .join: return "join"
        case .next: return "next"
        case .route: return "route"
        case .search: return "search"
        case .send: return "send"
        case .yahoo: return "yahoo"
        case .done: return "done"
        default: return "return"
        }
    }

    func keyboardViewNeedsGlobeKey(_ keyboardView: KeyboardView) -> Bool {
        needsInputModeSwitchKey
    }

    private static func sentenceNeedsCapitalization(_ context: String) -> Bool {
        if context.isEmpty { return true }
        let terminators: Set<Character> = [".", "!", "?", "\n"]
        if let last = context.last {
            if terminators.contains(last) { return true }
            if last == " ", let previous = context.dropLast().last, terminators.contains(previous) {
                return true
            }
        }
        return false
    }
}

// MARK: - KeyboardSettingsPanelDelegate

extension KeyboardViewController: KeyboardSettingsPanelDelegate {
    func settingsPanelDidFinish(_ panel: KeyboardSettingsPanel) {
        dismissSettingsPanel()
    }

    func settingsPanel(_ panel: KeyboardSettingsPanel, didChangeBlurRadius radius: Double) {
        settings.blurRadius = radius
        store.save(settings)
        updateTheme()
        panel.update(settings: settings, thumbnail: currentPhoto)
    }

    func settingsPanel(_ panel: KeyboardSettingsPanel, didRequestImageFrom source: KeyboardImageSource) {
        switch source {
        case .photoLibrary:
            presentPhotoPicker()
        case .pasteboard:
            applyPastedImage()
        case .remove:
            removeBackgroundImage()
        }
    }
}

// MARK: - PHPickerViewControllerDelegate

extension KeyboardViewController: PHPickerViewControllerDelegate {
    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)
        guard let provider = results.first?.itemProvider, provider.canLoadObject(ofClass: UIImage.self) else {
            return
        }
        provider.loadObject(ofClass: UIImage.self) { [weak self] object, _ in
            DispatchQueue.main.async {
                guard let self, let image = object as? UIImage else { return }
                self.applyBackgroundImage(image)
            }
        }
    }
}
