import CoreGraphics

/// Computes native key frames for a given keyboard width.
struct KeyboardGeometry {
    let width: CGFloat
    let metrics: KeyboardMetrics

    /// Width of a letter key on the ten-key top row.
    var letterWidth: CGFloat {
        max(0, (width - 2 * metrics.sideInset - 9 * metrics.keyGap) / 10)
    }

    func frames(for rows: [KeyboardRow]) -> [[CGRect]] {
        rows.enumerated().map { index, row in
            let y = metrics.topInset + CGFloat(index) * metrics.rowStride
            switch row.kind {
            case .even:
                return evenFrames(count: row.keys.count, y: y)
            case .halfOffset:
                let inset = metrics.sideInset + (letterWidth + metrics.keyGap) / 2
                return equalWidthFrames(count: row.keys.count, y: y, inset: inset, keyWidth: letterWidth)
            case .edgeSpecials:
                return edgeSpecialFrames(row: row, y: y)
            case .bottom:
                return bottomFrames(row: row, y: y)
            }
        }
    }

    private func evenFrames(count: Int, y: CGFloat) -> [CGRect] {
        guard count > 0 else { return [] }
        let keyWidth = (width - 2 * metrics.sideInset - CGFloat(count - 1) * metrics.keyGap) / CGFloat(count)
        return equalWidthFrames(count: count, y: y, inset: metrics.sideInset, keyWidth: keyWidth)
    }

    private func equalWidthFrames(count: Int, y: CGFloat, inset: CGFloat, keyWidth: CGFloat) -> [CGRect] {
        guard count > 0 else { return [] }
        var frames: [CGRect] = []
        var x = inset
        for _ in 0..<count {
            frames.append(CGRect(x: x, y: y, width: keyWidth, height: metrics.keyHeight))
            x += keyWidth + metrics.keyGap
        }
        return frames
    }

    private func edgeSpecialFrames(row: KeyboardRow, y: CGFloat) -> [CGRect] {
        let total = row.keys.count
        guard total > 2 else { return evenFrames(count: total, y: y) }
        let innerCount = total - 2
        let available = width - 2 * metrics.sideInset - 2 * metrics.specialKeyWidth
            - CGFloat(total - 1) * metrics.keyGap
        let innerWidth = max(0, available / CGFloat(innerCount))

        var frames: [CGRect] = []
        var x = metrics.sideInset
        for index in 0..<total {
            let keyWidth = (index == 0 || index == total - 1) ? metrics.specialKeyWidth : innerWidth
            frames.append(CGRect(x: x, y: y, width: keyWidth, height: metrics.keyHeight))
            x += keyWidth + metrics.keyGap
        }
        return frames
    }

    private func bottomFrames(row: KeyboardRow, y: CGFloat) -> [CGRect] {
        let count = row.keys.count
        guard count >= 3 else { return evenFrames(count: count, y: y) }
        let specialCount = count - 2
        let available = width - 2 * metrics.sideInset - CGFloat(count - 1) * metrics.keyGap
        let flexWidth = max(72, available - CGFloat(specialCount) * metrics.specialKeyWidth - metrics.returnKeyWidth)

        var frames: [CGRect] = []
        var x = metrics.sideInset
        for index in 0..<count {
            let keyWidth: CGFloat
            if index < specialCount {
                keyWidth = metrics.specialKeyWidth
            } else if index == count - 1 {
                keyWidth = metrics.returnKeyWidth
            } else {
                keyWidth = flexWidth
            }
            frames.append(CGRect(x: x, y: y, width: keyWidth, height: metrics.keyHeight))
            x += keyWidth + metrics.keyGap
        }
        return frames
    }
}
