import UIKit

/// The Simplified Chinese pinyin keyboard. It shares the whole key grid and
/// theming with the English keyboard but composes pinyin and commits Chinese
/// candidates; registered as a separate keyboard extension so the system globe
/// key switches between the two exactly like native keyboards.
final class PinyinKeyboardViewController: KeyboardViewController {
    override var keyboardLanguage: KeyboardLanguage { .chinese }
}
