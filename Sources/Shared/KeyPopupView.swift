import UIKit

/// Magnified key balloon shown above the pressed key, like the native keyboard.
final class KeyPopupView: UIView {
    private let label = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        label.textAlignment = .center
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.5
        addSubview(label)
        layer.cornerCurve = .continuous
        isHidden = true
        isAccessibilityElement = false
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func present(text: String, theme: KeyboardTheme, metrics: KeyboardMetrics) {
        label.text = text
        label.font = UIFont.systemFont(ofSize: metrics.popupFontSize, weight: .regular)
        label.textColor = theme.keyTextColor
        backgroundColor = theme.keyFill
        layer.cornerRadius = 9
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.22
        layer.shadowRadius = 5
        layer.shadowOffset = CGSize(width: 0, height: 2)
        frame.size = CGSize(width: metrics.popupWidth, height: metrics.popupHeight)
        label.frame = bounds
        isHidden = false
    }

    func hide() {
        isHidden = true
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        label.frame = bounds
    }
}
