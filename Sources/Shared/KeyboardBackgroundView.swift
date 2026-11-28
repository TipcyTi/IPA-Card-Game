import CoreImage
import UIKit

/// Renders the keyboard backdrop: the native background colour, or a custom
/// photo with an adjustable Gaussian blur.
enum BackgroundRenderer {
    private static let context = CIContext(options: [.useSoftwareRenderer: false])
    private static let cache = NSCache<NSString, UIImage>()

    static func render(image: UIImage, size: CGSize, blurRadius: CGFloat, scale: CGFloat) -> UIImage? {
        guard size.width >= 1, size.height >= 1 else { return image }

        let effectiveScale = min(max(scale, 1), 2)
        let target = CGSize(width: (size.width * effectiveScale).rounded(), height: (size.height * effectiveScale).rounded())
        let cacheKey = "\(ObjectIdentifier(image).hashValue)-\(Int(target.width))x\(Int(target.height))-\(Int(blurRadius.rounded()))"
        let key = cacheKey as NSString
        if let cached = cache.object(forKey: key) {
            return cached
        }

        guard let filled = ImageUtilities.aspectFilled(image, size: target) else { return image }
        var result = filled

        if blurRadius > 0.5, let source = CIImage(image: filled) {
            let extent = source.extent
            let blurred = source
                .clampedToExtent()
                .applyingFilter("CIColorControls", parameters: [
                    kCIInputSaturationKey: 1.30,
                    kCIInputContrastKey: 1.02,
                ])
                .applyingFilter("CIGaussianBlur", parameters: [
                    kCIInputRadiusKey: blurRadius * effectiveScale,
                ])
                .cropped(to: extent)
            if let cgImage = context.createCGImage(blurred, from: extent) {
                result = UIImage(cgImage: cgImage, scale: effectiveScale, orientation: .up)
            }
        }

        cache.setObject(result, forKey: key)
        return result
    }
}

final class KeyboardBackgroundView: UIView {
    private let imageView = UIImageView()
    private let scrim = UIView()

    private var photo: UIImage?
    private var blurRadius: CGFloat = 0
    private var theme: KeyboardTheme = .nativeLight()
    private var signature = ""

    override init(frame: CGRect) {
        super.init(frame: frame)
        clipsToBounds = true
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        addSubview(imageView)
        scrim.isUserInteractionEnabled = false
        addSubview(scrim)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func apply(photo: UIImage?, blurRadius: CGFloat, theme: KeyboardTheme) {
        self.photo = photo
        self.blurRadius = blurRadius
        self.theme = theme
        backgroundColor = theme.backgroundColor
        scrim.backgroundColor = theme.scrimColor
        signature = ""
        setNeedsLayout()
        layoutIfNeeded()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        imageView.frame = bounds
        scrim.frame = bounds
        renderIfNeeded()
    }

    private func renderIfNeeded() {
        let photoID = photo.map { String(ObjectIdentifier($0).hashValue) } ?? "none"
        let newSignature = "\(Int(bounds.width.rounded()))x\(Int(bounds.height.rounded()))-\(Int(blurRadius.rounded()))-\(photoID)"
        guard newSignature != signature else { return }
        signature = newSignature

        guard let photo, bounds.width > 1, bounds.height > 1 else {
            imageView.image = nil
            return
        }

        imageView.image = BackgroundRenderer.render(
            image: photo,
            size: bounds.size,
            blurRadius: blurRadius,
            scale: traitCollection.displayScale > 0 ? traitCollection.displayScale : UIScreen.main.scale
        )
    }
}
