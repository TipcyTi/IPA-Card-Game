import UIKit

/// The native-style prediction bar. English mode shows three equal candidate
/// slots; pinyin mode shows the composing text on the left plus candidates.
final class CandidateBarView: UIView {
    var onSelect: ((String) -> Void)?

    private let composingLabel = UILabel()
    private var buttons: [UIButton] = []
    private var candidates: [String] = []
    private var composingText: String?
    private var theme: KeyboardTheme = .nativeLight()
    private var metrics: KeyboardMetrics = .metrics(width: 393, compactHeight: false, includesCandidateBar: true)

    override init(frame: CGRect) {
        super.init(frame: frame)
        clipsToBounds = true

        composingLabel.textAlignment = .left
        composingLabel.lineBreakMode = .byClipping
        composingLabel.font = UIFont.systemFont(ofSize: 16.5, weight: .regular)
        addSubview(composingLabel)

        for index in 0..<3 {
            let button = UIButton(type: .system)
            button.tag = index
            button.titleLabel?.lineBreakMode = .byTruncatingTail
            button.titleLabel?.textAlignment = .center
            button.contentHorizontalAlignment = .center
            button.backgroundColor = .clear
            button.addTarget(self, action: #selector(handleTap(_:)), for: .touchUpInside)
            button.isUserInteractionEnabled = false
            buttons.append(button)
            addSubview(button)
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func apply(theme: KeyboardTheme, metrics: KeyboardMetrics) {
        self.theme = theme
        self.metrics = metrics
        composingLabel.textColor = theme.candidateTextColor
        composingLabel.font = UIFont.systemFont(ofSize: metrics.candidateFontSize, weight: .regular)
        for button in buttons {
            button.setTitleColor(theme.candidateTextColor, for: .normal)
            button.titleLabel?.font = UIFont.systemFont(ofSize: metrics.candidateFontSize, weight: .regular)
        }
    }

    func setCandidates(_ items: [String], composing: String? = nil) {
        composingText = composing
        composingLabel.text = composing
        composingLabel.isHidden = composing == nil
        candidates = Array(items.prefix(3))
        for (index, button) in buttons.enumerated() {
            let title = index < candidates.count ? candidates[index] : ""
            button.setTitle(title, for: .normal)
            button.isUserInteractionEnabled = !title.isEmpty
            button.accessibilityLabel = title.isEmpty ? nil : title
        }
        setNeedsLayout()
    }

    @objc private func handleTap(_ sender: UIButton) {
        guard sender.tag < candidates.count else { return }
        let candidate = candidates[sender.tag]
        guard !candidate.isEmpty else { return }
        onSelect?(candidate)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let inset: CGFloat = 8
        var x = inset
        if composingText != nil, !composingLabel.isHidden {
            let maxWidth = bounds.width * 0.34
            let width = min(maxWidth, ceil(composingLabel.intrinsicContentSize.width) + 4)
            composingLabel.frame = CGRect(x: x, y: 0, width: max(0, width), height: bounds.height)
            x += width + 10
        } else {
            composingLabel.frame = .zero
        }

        let remaining = max(0, bounds.width - x - inset)
        let slot = remaining / 3
        for (index, button) in buttons.enumerated() {
            button.frame = CGRect(
                x: x + CGFloat(index) * slot,
                y: 0,
                width: slot,
                height: bounds.height
            )
        }
    }
}
