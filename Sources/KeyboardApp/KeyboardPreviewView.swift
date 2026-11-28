import SwiftUI
import UIKit

/// Hosts the real `KeyboardView` (the same view the extension uses) inside the
/// app, so the preview and the keyboard cannot drift apart.
final class KeyboardPreviewContainer: UIView, KeyboardViewDelegate {
    private let backgroundView = KeyboardBackgroundView()
    private let keyboardView = KeyboardView()

    var onTextChanged: ((String) -> Void)?
    private(set) var text = ""

    override init(frame: CGRect) {
        super.init(frame: frame)
        clipsToBounds = true
        backgroundColor = .clear
        addSubview(backgroundView)
        addSubview(keyboardView)
        keyboardView.delegate = self
        keyboardView.hapticsEnabled = false
        keyboardView.playsKeyClicks = false
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func apply(
        photo: UIImage?,
        blurRadius: Double,
        theme: KeyboardTheme,
        mockCandidates: [String],
        language: KeyboardLanguage,
        composingText: String
    ) {
        backgroundView.apply(
            photo: photo,
            blurRadius: photo == nil ? 0 : blurRadius,
            theme: theme
        )
        keyboardView.configure(language: language)
        keyboardView.apply(theme: theme)
        if language == .chinese {
            keyboardView.previewComposition(composingText)
        } else {
            keyboardView.setCandidates(mockCandidates)
            keyboardView.refreshState()
        }
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        backgroundView.frame = bounds
        let contentHeight = keyboardView.contentHeight(forWidth: bounds.width, isCompactHeight: false)
        keyboardView.frame = CGRect(x: 0, y: 0, width: bounds.width, height: contentHeight)
    }

    // MARK: - KeyboardViewDelegate

    func keyboardView(_ keyboardView: KeyboardView, insertText text: String) {
        self.text += text
        onTextChanged?(self.text)
    }

    func keyboardViewDeleteBackward(_ keyboardView: KeyboardView) {
        guard !text.isEmpty else { return }
        text.removeLast()
        onTextChanged?(text)
    }

    func keyboardViewDidTapSpace(_ keyboardView: KeyboardView) {
        text += " "
        onTextChanged?(text)
    }

    func keyboardViewDidTapReturn(_ keyboardView: KeyboardView) {
        text += "\n"
        onTextChanged?(text)
    }

    func keyboardViewDidTapGlobe(_ keyboardView: KeyboardView) {}

    func keyboardViewDidLongPressGlobe(_ keyboardView: KeyboardView) {}

    func keyboardView(_ keyboardView: KeyboardView, didSelectCandidate candidate: String) {
        text += candidate + " "
        onTextChanged?(text)
    }

    func keyboardViewNeedsCapitalization(_ keyboardView: KeyboardView) -> Bool {
        if text.isEmpty { return true }
        return text.hasSuffix(". ") || text.hasSuffix("! ") || text.hasSuffix("? ") || text.hasSuffix("\n")
    }

    func keyboardViewReturnKeyTitle(_ keyboardView: KeyboardView) -> String {
        "return"
    }

    func keyboardViewNeedsGlobeKey(_ keyboardView: KeyboardView) -> Bool {
        true
    }
}

struct KeyboardPreviewView: UIViewRepresentable {
    var photo: UIImage?
    var blurRadius: Double
    var colorScheme: ColorScheme
    var mockCandidates: [String] = []
    var language: KeyboardLanguage = .english
    var composingText: String = ""
    var onTextChanged: ((String) -> Void)? = nil

    func makeUIView(context: Context) -> KeyboardPreviewContainer {
        let view = KeyboardPreviewContainer()
        view.onTextChanged = onTextChanged
        return view
    }

    func updateUIView(_ uiView: KeyboardPreviewContainer, context: Context) {
        uiView.onTextChanged = onTextChanged
        let traits = UITraitCollection(userInterfaceStyle: colorScheme == .dark ? .dark : .light)
        let theme = KeyboardTheme.theme(for: traits, customBackground: photo != nil)
        uiView.apply(
            photo: photo,
            blurRadius: blurRadius,
            theme: theme,
            mockCandidates: mockCandidates,
            language: language,
            composingText: composingText
        )
    }
}
