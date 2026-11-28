import UIKit

protocol KeyboardKeyViewDelegate: AnyObject {
    func keyViewDidBegin(_ keyView: KeyboardKeyView)
    func keyViewDidEnd(_ keyView: KeyboardKeyView, cancelled: Bool)
    func keyViewDidLongPress(_ keyView: KeyboardKeyView)
}

/// A single native-looking keyboard key with press highlight, icon support and
/// long-press tracking.
final class KeyboardKeyView: UIView {
    weak var delegate: KeyboardKeyViewDelegate?

    private(set) var keySpec: KeySpec?
    private(set) var didLongPress = false

    private let titleLabel = UILabel()
    private let iconView = UIImageView()
    private let capsBar = UIView()

    private var longPressWorkItem: DispatchWorkItem?
    private var trackingTouch = false
    private var isPressed = false

    private var theme: KeyboardTheme = .nativeLight()
    private var metrics: KeyboardMetrics = .metrics(width: 393, compactHeight: false, includesCandidateBar: true)

    override init(frame: CGRect) {
        super.init(frame: frame)
        clipsToBounds = false
        layer.cornerCurve = .continuous
        titleLabel.textAlignment = .center
        titleLabel.isUserInteractionEnabled = false
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.minimumScaleFactor = 0.6
        addSubview(titleLabel)
        iconView.contentMode = .scaleAspectFit
        iconView.isUserInteractionEnabled = false
        addSubview(iconView)
        capsBar.isHidden = true
        capsBar.layer.cornerRadius = 0.75
        addSubview(capsBar)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(with spec: KeySpec, metrics: KeyboardMetrics, theme: KeyboardTheme) {
        keySpec = spec
        self.metrics = metrics
        self.theme = theme
        didLongPress = false
        layer.cornerRadius = metrics.cornerRadius
        applyAppearance()
        setNeedsLayout()
    }

    func update(metrics: KeyboardMetrics, theme: KeyboardTheme) {
        guard metrics.keyHeight != self.metrics.keyHeight
            || metrics.letterFontSize != self.metrics.letterFontSize
            || metrics.specialFontSize != self.metrics.specialFontSize
            || theme.keyFill != self.theme.keyFill
        else { return }
        self.metrics = metrics
        self.theme = theme
        layer.cornerRadius = metrics.cornerRadius
        applyAppearance()
        setNeedsLayout()
    }

    private func applyAppearance() {
        guard let spec = keySpec else { return }
        backgroundColor = isPressed ? pressedFill(for: spec) : fill(for: spec)

        switch spec.label {
        case .text(let text):
            titleLabel.isHidden = false
            iconView.isHidden = true
            titleLabel.text = text
            titleLabel.font = font(for: spec.role)
            titleLabel.textColor = textColor(for: spec)
        case .symbol(let name):
            titleLabel.isHidden = true
            iconView.isHidden = false
            let configuration = UIImage.SymbolConfiguration(
                pointSize: metrics.specialFontSize + 1.5,
                weight: .regular
            )
            iconView.image = UIImage(systemName: name, withConfiguration: configuration)
            iconView.tintColor = textColor(for: spec)
        case .none:
            titleLabel.isHidden = true
            iconView.isHidden = true
        }

        capsBar.isHidden = !spec.showsCapsLockBar
        capsBar.backgroundColor = textColor(for: spec)

        layer.shadowColor = theme.keyShadowColor.cgColor
        layer.shadowOpacity = theme.keyShadowOpacity
        layer.shadowRadius = 0
        layer.shadowOffset = CGSize(width: 0, height: 1)
    }

    private func fill(for spec: KeySpec) -> UIColor {
        switch spec.role {
        case .letter, .character, .space:
            return theme.keyFill
        case .special, .returnKey:
            return spec.isActive ? theme.keyFill : theme.specialKeyFill
        }
    }

    private func pressedFill(for spec: KeySpec) -> UIColor {
        switch spec.role {
        case .letter, .character, .space:
            return theme.keyPressedFill
        case .special, .returnKey:
            return spec.isActive ? theme.keyPressedFill : theme.specialKeyPressedFill
        }
    }

    private func textColor(for spec: KeySpec) -> UIColor {
        switch spec.role {
        case .letter, .character, .space:
            return theme.keyTextColor
        case .special, .returnKey:
            return spec.isActive ? theme.keyTextColor : theme.specialKeyTextColor
        }
    }

    private func font(for role: KeyRole) -> UIFont {
        switch role {
        case .letter, .character:
            return UIFont.systemFont(ofSize: metrics.letterFontSize, weight: .regular)
        case .special, .returnKey, .space:
            return UIFont.systemFont(ofSize: metrics.specialFontSize, weight: .regular)
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        titleLabel.frame = bounds
        let iconSize = max(16, metrics.keyHeight * 0.5)
        iconView.frame = CGRect(
            x: (bounds.width - iconSize) / 2,
            y: (bounds.height - iconSize) / 2,
            width: iconSize,
            height: iconSize
        )
        if !capsBar.isHidden {
            let barWidth: CGFloat = 14
            capsBar.frame = CGRect(
                x: (bounds.width - barWidth) / 2,
                y: bounds.height - 7,
                width: barWidth,
                height: 1.5
            )
        }
    }

    // MARK: - Touches

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard keySpec?.action != .none else { return }
        trackingTouch = true
        setPressed(true)
        delegate?.keyViewDidBegin(self)

        guard keySpec?.allowsLongPress == true else { return }
        let workItem = DispatchWorkItem { [weak self] in
            guard let self, self.trackingTouch, self.isPressed else { return }
            self.didLongPress = true
            self.delegate?.keyViewDidLongPress(self)
        }
        longPressWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55, execute: workItem)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard trackingTouch else { return }
        trackingTouch = false
        cancelLongPress()
        setPressed(false)
        delegate?.keyViewDidEnd(self, cancelled: false)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard trackingTouch else { return }
        trackingTouch = false
        cancelLongPress()
        setPressed(false)
        delegate?.keyViewDidEnd(self, cancelled: true)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard trackingTouch, let touch = touches.first else { return }
        let point = touch.location(in: self)
        if !bounds.insetBy(dx: -14, dy: -14).contains(point) {
            trackingTouch = false
            cancelLongPress()
            setPressed(false)
            delegate?.keyViewDidEnd(self, cancelled: true)
        }
    }

    private func setPressed(_ pressed: Bool) {
        guard isPressed != pressed else { return }
        isPressed = pressed
        applyAppearance()
    }

    private func cancelLongPress() {
        longPressWorkItem?.cancel()
        longPressWorkItem = nil
    }
}
