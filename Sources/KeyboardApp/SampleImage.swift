import UIKit

/// A procedural "photo" used by the screenshot preview mode so the blurred
/// background and translucent keys can be reviewed without bundling artwork.
enum SampleImage {
    static func make(size: CGSize = CGSize(width: 1200, height: 1600)) -> UIImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { context in
            let cg = context.cgContext
            let colorSpace = CGColorSpaceCreateDeviceRGB()

            let skyColors = [
                UIColor(rgb: 0x0B1B36).cgColor,
                UIColor(rgb: 0x24406B).cgColor,
                UIColor(rgb: 0xC96A4B).cgColor,
                UIColor(rgb: 0xF2B45F).cgColor,
            ] as CFArray
            if let gradient = CGGradient(colorsSpace: colorSpace, colors: skyColors, locations: [0, 0.42, 0.74, 1]) {
                cg.drawLinearGradient(
                    gradient,
                    start: .zero,
                    end: CGPoint(x: 0, y: size.height * 0.92),
                    options: []
                )
            }

            // Sun.
            let sunCenter = CGPoint(x: size.width * 0.62, y: size.height * 0.52)
            let sunRadius = size.width * 0.13
            for ring in stride(from: 5, through: 1, by: -1) {
                let radius = sunRadius * CGFloat(ring) / 5 * 2.4
                let alpha = 0.05 * CGFloat(6 - ring)
                cg.setFillColor(UIColor(white: 1, alpha: alpha).cgColor)
                cg.fillEllipse(in: CGRect(
                    x: sunCenter.x - radius,
                    y: sunCenter.y - radius,
                    width: radius * 2,
                    height: radius * 2
                ))
            }
            cg.setFillColor(UIColor(rgb: 0xFFE9B0).cgColor)
            cg.fillEllipse(in: CGRect(
                x: sunCenter.x - sunRadius,
                y: sunCenter.y - sunRadius,
                width: sunRadius * 2,
                height: sunRadius * 2
            ))

            // Layered hills.
            let hills: [(color: UInt32, baseline: CGFloat, amplitude: CGFloat)] = [
                (0x2C4A63, 0.62, 0.07),
                (0x1B3145, 0.72, 0.09),
                (0x101E2C, 0.84, 0.06),
            ]
            for (index, hill) in hills.enumerated() {
                let path = UIBezierPath()
                let baseY = size.height * hill.baseline
                path.move(to: CGPoint(x: 0, y: size.height))
                path.addLine(to: CGPoint(x: 0, y: baseY))
                let peak = size.width * (0.22 + CGFloat(index) * 0.28)
                path.addCurve(
                    to: CGPoint(x: size.width, y: baseY - size.height * 0.02),
                    controlPoint1: CGPoint(x: peak * 0.6, y: baseY - size.height * hill.amplitude),
                    controlPoint2: CGPoint(x: peak + size.width * 0.25, y: baseY + size.height * 0.03)
                )
                path.addLine(to: CGPoint(x: size.width, y: size.height))
                path.close()
                UIColor(rgb: hill.color).setFill()
                path.fill()
            }

            // Water reflection strip.
            let reflection = CGRect(x: 0, y: size.height * 0.88, width: size.width, height: size.height * 0.12)
            cg.setFillColor(UIColor(rgb: 0x0A1520).cgColor)
            cg.fill(reflection)
            cg.setFillColor(UIColor(rgb: 0xF2B45F, alpha: 0.22).cgColor)
            for line in stride(from: 0, to: 10, by: 1) {
                let y = reflection.minY + reflection.height * CGFloat(line) / 10
                let width = size.width * (0.32 - CGFloat(line) * 0.022)
                cg.fill(CGRect(x: (size.width - width) / 2, y: y, width: width, height: 3))
            }
        }
    }
}
