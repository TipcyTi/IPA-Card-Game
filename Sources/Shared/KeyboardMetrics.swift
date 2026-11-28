import CoreGraphics

/// Native iOS keyboard geometry, measured for the iPhone.
///
/// Portrait: 4 rows of 43 pt keys, 12 pt gaps, 6 pt top inset, 2 pt bottom
/// inset, 3 pt side inset, 6 pt key gaps and a 44 pt prediction bar, for a
/// 260 pt content height (plus the home indicator area).
/// Landscape: 4 rows of 33 pt keys, 8 pt gaps, no prediction bar, for a 162 pt
/// content height.
struct KeyboardMetrics {
    let includesCandidateBar: Bool
    let barHeight: CGFloat
    let keyHeight: CGFloat
    let rowGap: CGFloat
    let topInset: CGFloat
    let bottomInset: CGFloat
    let sideInset: CGFloat
    let keyGap: CGFloat
    let specialKeyWidth: CGFloat
    let returnKeyWidth: CGFloat
    let cornerRadius: CGFloat
    let letterFontSize: CGFloat
    let specialFontSize: CGFloat
    let candidateFontSize: CGFloat
    let popupFontSize: CGFloat
    let popupHeight: CGFloat
    let popupWidth: CGFloat

    var keysHeight: CGFloat {
        topInset + bottomInset + keyHeight * 4 + rowGap * 3
    }

    var contentHeight: CGFloat {
        (includesCandidateBar ? barHeight : 0) + keysHeight
    }

    var rowStride: CGFloat { keyHeight + rowGap }

    static func metrics(width: CGFloat, compactHeight: Bool, includesCandidateBar: Bool) -> KeyboardMetrics {
        if compactHeight {
            let special = max(52, (width * 0.104).rounded())
            let returnWidth = max(78, (width * 0.128).rounded())
            return KeyboardMetrics(
                includesCandidateBar: false,
                barHeight: 0,
                keyHeight: 33,
                rowGap: 8,
                topInset: 3,
                bottomInset: 3,
                sideInset: 3,
                keyGap: 6,
                specialKeyWidth: special,
                returnKeyWidth: returnWidth,
                cornerRadius: 4.5,
                letterFontSize: 20,
                specialFontSize: 15,
                candidateFontSize: 15,
                popupFontSize: 27,
                popupHeight: 50,
                popupWidth: 42
            )
        }

        let special = (width * 0.112).rounded()
        let returnWidth = (width * 0.243).rounded()
        return KeyboardMetrics(
            includesCandidateBar: includesCandidateBar,
            barHeight: 44,
            keyHeight: 43,
            rowGap: 12,
            topInset: 6,
            bottomInset: 2,
            sideInset: 3,
            keyGap: 6,
            specialKeyWidth: special,
            returnKeyWidth: returnWidth,
            cornerRadius: 5,
            letterFontSize: 22.5,
            specialFontSize: 16,
            candidateFontSize: 16.5,
            popupFontSize: 30,
            popupHeight: 58,
            popupWidth: 46
        )
    }
}
