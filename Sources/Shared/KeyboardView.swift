import UIKit

protocol KeyboardViewDelegate: AnyObject {
    func keyboardView(_ keyboardView: KeyboardView, insertText text: String)
    func keyboardViewDeleteBackward(_ keyboardView: KeyboardView)
    func keyboardViewDidTapSpace(_ keyboardView: KeyboardView)
    func keyboardViewDidTapReturn(_ keyboardView: KeyboardView)
    func keyboardViewDidTapGlobe(_ keyboardView: KeyboardView)
    func keyboardViewDidLongPressGlobe(_ keyboardView: KeyboardView)
    func keyboardView(_ keyboardView: KeyboardView, didSelectCandidate candidate: String)
    func keyboardViewNeedsCapitalization(_ keyboardView: KeyboardView) -> Bool
    func keyboardViewReturnKeyTitle(_ keyboardView: KeyboardView) -> String
    func keyboardViewNeedsGlobeKey(_ keyboardView: KeyboardView) -> Bool
}

/// The whole keyboard: prediction bar, native key grid, shift/caps state,
/// popups, delete repeat and custom theme support.
final class KeyboardView: UIView, KeyboardKeyViewDelegate {
    weak var delegate: KeyboardViewDelegate?

    private(set) var keyboardType: UIKeyboardType = .default
    private(set) var activeLayer: KeyboardLayer = .letters
    private(set) var theme: KeyboardTheme = .nativeLight()

    var hapticsEnabled = false
    var playsKeyClicks = true

    private enum ManualShift {
        case off
        case oneShot
        case capsLock
    }

    private var manualShift: ManualShift = .off
    private var suppressAutoShift = false
    private var autoShift = false
    private var returnKeyTitle = "return"
    private var showsGlobeKey = true
    private var isCompactHeight = false
    private(set) var language: KeyboardLanguage = .english
    private var composing = ""
    private var pinyinCandidates: [String] = []

    private var rows: [KeyboardRow] = []
    private var keyViews: [KeyboardKeyView] = []
    private var hasBuiltKeys = false

    private let candidateBar = CandidateBarView()
    private let keysContainer = UIView()
    private let popup = KeyPopupView()
    private let feedbackGenerator = UIImpactFeedbackGenerator(style: .light)

    private var deleteTimer: Timer?
    private var deleteTickCount = 0
    private weak var pressedKeyView: KeyboardKeyView?

    // MARK: - Lifecycle

    override init(frame: CGRect) {
        super.init(frame: frame)
        clipsToBounds = false
        backgroundColor = .clear
        keysContainer.backgroundColor = .clear
        addSubview(keysContainer)
        addSubview(candidateBar)
        candidateBar.clipsToBounds = true
        addSubview(popup)

        candidateBar.onSelect = { [weak self] candidate in
            guard let self else { return }
            if self.language == .chinese, !self.composing.isEmpty {
                self.commitComposing(candidate)
            } else {
                self.delegate?.keyboardView(self, didSelectCandidate: candidate)
            }
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Public API

    func configure(keyboardType: UIKeyboardType, isCompactHeight: Bool) {
        var needsRebuild = false
        if self.keyboardType != keyboardType {
            self.keyboardType = keyboardType
            activeLayer = .letters
            manualShift = .off
            suppressAutoShift = false
            needsRebuild = true
        }
        if self.isCompactHeight != isCompactHeight {
            self.isCompactHeight = isCompactHeight
            needsRebuild = true
        }
        if needsRebuild || !hasBuiltKeys {
            rebuildKeys()
            setNeedsLayout()
        }
    }

    func configure(language: KeyboardLanguage) {
        guard self.language != language else { return }
        self.language = language
        clearComposition()
        pinyinCandidates = []
        autoShift = false
        manualShift = .off
        suppressAutoShift = false
        rebuildKeys()
        setNeedsLayout()
    }

    /// Clears any in-flight pinyin composition (called when the keyboard appears).
    func resetComposition() {
        clearComposition()
    }

    /// Preview helper: seeds a composition so screenshots can show the bar.
    func previewComposition(_ text: String) {
        guard language == .chinese else { return }
        composing = text
        updatePinyinCandidates()
    }

    func apply(theme: KeyboardTheme) {
        self.theme = theme
        candidateBar.apply(theme: theme, metrics: currentMetrics)
        for view in keyViews {
            view.update(metrics: currentMetrics, theme: theme)
        }
        setNeedsLayout()
    }

    /// Re-reads capitalization, return-key title and globe availability from the
    /// document proxy, rebuilding the key grid only when something changed.
    func refreshState() {
        guard let delegate else { return }
        let newAutoShift = language == .chinese ? false : delegate.keyboardViewNeedsCapitalization(self)
        let newReturnTitle = delegate.keyboardViewReturnKeyTitle(self)
        let newGlobe = delegate.keyboardViewNeedsGlobeKey(self)
        guard newAutoShift != autoShift || newReturnTitle != returnKeyTitle || newGlobe != showsGlobeKey || !hasBuiltKeys else {
            return
        }
        autoShift = newAutoShift
        returnKeyTitle = newReturnTitle
        showsGlobeKey = newGlobe
        rebuildKeys()
        setNeedsLayout()
    }

    func setCandidates(_ items: [String]) {
        guard language == .english else { return }
        candidateBar.apply(theme: theme, metrics: currentMetrics)
        candidateBar.setCandidates(items)
    }

    func contentHeight(forWidth width: CGFloat, isCompactHeight: Bool) -> CGFloat {
        KeyboardMetrics.metrics(
            width: width,
            compactHeight: isCompactHeight,
            includesCandidateBar: includesCandidateBar
        ).contentHeight
    }

    var currentContentHeight: CGFloat {
        currentMetrics.contentHeight
    }

    // MARK: - Metrics

    private var includesCandidateBar: Bool {
        switch keyboardType {
        case .numberPad, .asciiCapableNumberPad, .decimalPad, .phonePad:
            return false
        default:
            return true
        }
    }

    private var currentMetrics: KeyboardMetrics {
        KeyboardMetrics.metrics(
            width: max(bounds.width, 320),
            compactHeight: isCompactHeight,
            includesCandidateBar: includesCandidateBar
        )
    }

    private var isShifted: Bool {
        if manualShift != .off { return true }
        return autoShift && !suppressAutoShift
    }

    private var isCapsLock: Bool { manualShift == .capsLock }

    // MARK: - Key grid

    private func rebuildKeys() {
        hasBuiltKeys = true
        let spec = KeyboardLayoutFactory.spec(
            layer: activeLayer,
            isShifted: isShifted,
            isCapsLock: isCapsLock,
            returnKeyTitle: returnKeyTitle,
            showsGlobeKey: showsGlobeKey,
            keyboardType: keyboardType,
            language: language
        )
        rows = spec.rows

        for view in keyViews {
            view.removeFromSuperview()
        }
        keyViews.removeAll()

        let metrics = currentMetrics
        for row in spec.rows {
            for key in row.keys {
                let view = KeyboardKeyView()
                view.delegate = self
                view.configure(with: key, metrics: metrics, theme: theme)
                view.isHidden = key.action == KeyAction.none
                keysContainer.addSubview(view)
                keyViews.append(view)
            }
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let metrics = currentMetrics
        let barHeight = metrics.includesCandidateBar ? metrics.barHeight : 0

        candidateBar.frame = CGRect(x: 0, y: 0, width: bounds.width, height: barHeight)
        candidateBar.isHidden = barHeight == 0
        keysContainer.frame = CGRect(x: 0, y: barHeight, width: bounds.width, height: max(0, bounds.height - barHeight))

        guard !rows.isEmpty, bounds.width > 0 else { return }
        let geometry = KeyboardGeometry(width: bounds.width, metrics: metrics)
        let frames = geometry.frames(for: rows)
        var index = 0
        for rowFrames in frames {
            for frame in rowFrames {
                if index < keyViews.count {
                    keyViews[index].frame = frame
                    keyViews[index].update(metrics: metrics, theme: theme)
                }
                index += 1
            }
        }

        candidateBar.apply(theme: theme, metrics: metrics)
        if !popup.isHidden, let pressedKeyView {
            positionPopup(for: pressedKeyView)
        }
    }

    // MARK: - Actions

    private func perform(_ spec: KeySpec) {
        switch spec.action {
        case .character(let text):
            if language == .chinese,
               text.count == 1,
               let character = text.first,
               character.isLetter,
               character.isASCII {
                if isShifted {
                    commitComposing()
                    insertCharacter(text)
                } else {
                    appendComposing(text.lowercased())
                }
                return
            }
            insertCharacter(text)
        case .space:
            if language == .chinese, !composing.isEmpty {
                commitComposing()
            } else {
                delegate?.keyboardViewDidTapSpace(self)
            }
        case .newline:
            if language == .chinese, !composing.isEmpty {
                commitComposing()
            }
            delegate?.keyboardViewDidTapReturn(self)
        case .delete:
            handleDelete()
        case .shift:
            toggleShift()
        case .globe:
            delegate?.keyboardViewDidTapGlobe(self)
        case .showLetters:
            setLayer(.letters)
        case .showNumbers:
            setLayer(.numbers)
        case .showSymbols:
            setLayer(.symbols)
        case .none:
            break
        }
    }

    private func insertCharacter(_ text: String) {
        let wasShifted = manualShift != .off
        if manualShift == .oneShot {
            manualShift = .off
        }
        suppressAutoShift = false
        if wasShifted {
            rebuildKeys()
        }
        delegate?.keyboardView(self, insertText: text)
    }

    private func appendComposing(_ text: String) {
        composing += text
        updatePinyinCandidates()
    }

    private func updatePinyinCandidates() {
        if composing.isEmpty {
            pinyinCandidates = []
            candidateBar.apply(theme: theme, metrics: currentMetrics)
            candidateBar.setCandidates([], composing: nil)
            return
        }
        pinyinCandidates = PinyinEngine.shared.candidates(for: composing, limit: 3)
        candidateBar.apply(theme: theme, metrics: currentMetrics)
        candidateBar.setCandidates(pinyinCandidates, composing: composing)
    }

    private func commitComposing(_ text: String? = nil) {
        let output = text ?? pinyinCandidates.first ?? composing
        clearComposition()
        guard !output.isEmpty else { return }
        delegate?.keyboardView(self, insertText: output)
    }

    private func clearComposition() {
        composing = ""
        pinyinCandidates = []
        candidateBar.apply(theme: theme, metrics: currentMetrics)
        candidateBar.setCandidates([], composing: nil)
    }

    private func handleDelete() {
        if language == .chinese, !composing.isEmpty {
            composing.removeLast()
            updatePinyinCandidates()
            return
        }
        delegate?.keyboardViewDeleteBackward(self)
    }

    private func toggleShift() {
        switch manualShift {
        case .off:
            if autoShift && !suppressAutoShift {
                suppressAutoShift = true
            } else {
                manualShift = .oneShot
            }
        case .oneShot:
            manualShift = .capsLock
            suppressAutoShift = false
        case .capsLock:
            manualShift = .off
            suppressAutoShift = true
        }
        rebuildKeys()
        setNeedsLayout()
    }

    private func setLayer(_ newLayer: KeyboardLayer) {
        activeLayer = newLayer
        manualShift = .off
        suppressAutoShift = newLayer != .letters
        rebuildKeys()
        setNeedsLayout()
    }

    // MARK: - KeyboardKeyViewDelegate

    func keyViewDidBegin(_ keyView: KeyboardKeyView) {
        pressedKeyView = keyView
        feedbackGenerator.prepare()
        playFeedback()
        guard let spec = keyView.keySpec else { return }
        if case .delete = spec.action {
            handleDelete()
            startDeleteTimer()
            return
        }
        showPopup(for: keyView)
    }

    func keyViewDidEnd(_ keyView: KeyboardKeyView, cancelled: Bool) {
        stopDeleteTimer()
        popup.hide()
        pressedKeyView = nil
        guard !cancelled, !keyView.didLongPress, let spec = keyView.keySpec else { return }
        if case .delete = spec.action { return }
        perform(spec)
    }

    func keyViewDidLongPress(_ keyView: KeyboardKeyView) {
        popup.hide()
        guard let spec = keyView.keySpec else { return }
        switch spec.action {
        case .globe, .space:
            // Space only reports long presses when the globe key is hidden.
            delegate?.keyboardViewDidLongPressGlobe(self)
        default:
            break
        }
    }

    // MARK: - Popup

    private func showPopup(for keyView: KeyboardKeyView) {
        guard let spec = keyView.keySpec else { return }
        guard case .text(let text) = spec.label else { return }
        switch spec.role {
        case .letter, .character:
            break
        case .special, .space, .returnKey:
            return
        }
        popup.present(text: text, theme: theme, metrics: currentMetrics)
        positionPopup(for: keyView)
        bringSubviewToFront(popup)
    }

    private func positionPopup(for keyView: KeyboardKeyView) {
        let metrics = currentMetrics
        let keyFrame = keysContainer.convert(keyView.frame, to: self)
        var frame = CGRect(
            x: 0,
            y: 0,
            width: metrics.popupWidth,
            height: metrics.popupHeight
        )
        frame.origin.x = min(max(keyFrame.midX - frame.width / 2, 2), max(2, bounds.width - frame.width - 2))
        frame.origin.y = max(1, keyFrame.minY - frame.height - 4)
        popup.frame = frame
    }

    // MARK: - Delete repeat

    private func startDeleteTimer() {
        stopDeleteTimer()
        deleteTickCount = 0
        let timer = Timer(timeInterval: 0.42, repeats: false) { [weak self] _ in
            self?.startRepeatingDelete()
        }
        RunLoop.main.add(timer, forMode: .common)
        deleteTimer = timer
    }

    private func startRepeatingDelete() {
        deleteTimer?.invalidate()
        let timer = Timer(timeInterval: 0.085, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.deleteTickCount += 1
            self.handleDelete()
            if self.deleteTickCount % 6 == 0 {
                self.playFeedback()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        deleteTimer = timer
    }

    private func stopDeleteTimer() {
        deleteTimer?.invalidate()
        deleteTimer = nil
    }

    private func playFeedback() {
        if playsKeyClicks {
            UIDevice.current.playInputClick()
        }
        if hapticsEnabled {
            feedbackGenerator.impactOccurred()
        }
    }
}
