import UIKit

/// The native-style prediction bar. Always keeps three equal slots, matching
/// the native predictive keyboard; empty slots are inert.
final class CandidateBarView: UIView {
    var onSelect: ((String) -> Void)?

    private let stackView = UIStackView()
    private var buttons: [UIButton] = []
    private var candidates: [String] = []
    private var theme: KeyboardTheme = .nativeLight()
    private var metrics: KeyboardMetrics = .metrics(width: 393, compactHeight: false, includesCandidateBar: true)

    override init(frame: CGRect) {
        super.init(frame: frame)
        clipsToBounds = true
        stackView.axis = .horizontal
        stackView.distribution = .fillEqually
        stackView.alignment = .fill
        stackView.spacing = 0
        addSubview(stackView)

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
            stackView.addArrangedSubview(button)
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func apply(theme: KeyboardTheme, metrics: KeyboardMetrics) {
        self.theme = theme
        self.metrics = metrics
        for button in buttons {
            button.setTitleColor(theme.candidateTextColor, for: .normal)
            button.titleLabel?.font = UIFont.systemFont(ofSize: metrics.candidateFontSize, weight: .regular)
        }
    }

    func setCandidates(_ items: [String]) {
        candidates = Array(items.prefix(3))
        for (index, button) in buttons.enumerated() {
            let title = index < candidates.count ? candidates[index] : ""
            button.setTitle(title, for: .normal)
            button.isUserInteractionEnabled = !title.isEmpty
            button.accessibilityLabel = title.isEmpty ? nil : title
        }
    }

    @objc private func handleTap(_ sender: UIButton) {
        guard sender.tag < candidates.count else { return }
        let candidate = candidates[sender.tag]
        guard !candidate.isEmpty else { return }
        onSelect?(candidate)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        // Native candidates keep a small horizontal padding inside the bar.
        stackView.frame = bounds.insetBy(dx: 6, dy: 0)
    }
}
