import UIKit

enum KeyboardLayer: Equatable {
    case letters
    case numbers
    case symbols
}

enum KeyAction: Equatable {
    case character(String)
    case shift
    case delete
    case space
    case newline
    case showLetters
    case showNumbers
    case showSymbols
    case globe
    /// Reserved space without an interactive key (number pad bottom-left).
    case none
}

enum KeyLabel: Equatable {
    case text(String)
    case symbol(String)
    case none
}

enum KeyRole: Equatable {
    case letter
    case character
    case special
    case space
    case returnKey
}

struct KeySpec: Equatable {
    var action: KeyAction
    var label: KeyLabel
    var role: KeyRole
    var allowsLongPress: Bool = false
    var showsCapsLockBar: Bool = false
    /// Active special keys (shift at a sentence start, caps lock) use the
    /// regular key colour, like the native keyboard.
    var isActive: Bool = false
}

enum KeyboardRowKind: Equatable {
    /// Equal-width keys with side insets.
    case even
    /// Nine keys inset by half a key + gap (native "asdfghjkl" row).
    case halfOffset
    /// Two special keys on the outside, flexible character keys in between.
    case edgeSpecials
    /// Layer switch, globe, space bar and return.
    case bottom
}

struct KeyboardRow: Equatable {
    var kind: KeyboardRowKind
    var keys: [KeySpec]
}

struct KeyboardLayoutSpec: Equatable {
    var rows: [KeyboardRow]
    var includesCandidateBar: Bool
}

enum KeyboardLayoutFactory {
    static func spec(
        layer: KeyboardLayer,
        isShifted: Bool,
        isCapsLock: Bool,
        returnKeyTitle: String,
        showsGlobeKey: Bool,
        keyboardType: UIKeyboardType,
        language: KeyboardLanguage = .english
    ) -> KeyboardLayoutSpec {
        switch keyboardType {
        case .numberPad, .asciiCapableNumberPad:
            return numericSpec(kind: .numberPad)
        case .decimalPad:
            return numericSpec(kind: .decimalPad)
        case .phonePad:
            return numericSpec(kind: .phonePad)
        default:
            break
        }

        switch layer {
        case .letters:
            return letterSpec(
                isShifted: isShifted,
                isCapsLock: isCapsLock,
                returnKeyTitle: returnKeyTitle,
                showsGlobeKey: showsGlobeKey
            )
        case .numbers:
            return punctuationSpec(
                layer: .numbers,
                layerKeyTitle: "#+=",
                layerAction: .showSymbols,
                returnKeyTitle: returnKeyTitle,
                showsGlobeKey: showsGlobeKey,
                language: language
            )
        case .symbols:
            return punctuationSpec(
                layer: .symbols,
                layerKeyTitle: "123",
                layerAction: .showNumbers,
                returnKeyTitle: returnKeyTitle,
                showsGlobeKey: showsGlobeKey,
                language: language
            )
        }
    }

    // MARK: - Letters

    private static func letterSpec(
        isShifted: Bool,
        isCapsLock: Bool,
        returnKeyTitle: String,
        showsGlobeKey: Bool
    ) -> KeyboardLayoutSpec {
        let topRow = KeyboardRow(kind: .even, keys: "qwertyuiop".map { letterKey($0, shifted: isShifted) })
        let homeRow = KeyboardRow(kind: .halfOffset, keys: "asdfghjkl".map { letterKey($0, shifted: isShifted) })

        var thirdRowKeys: [KeySpec] = [
            KeySpec(
                action: .shift,
                label: .symbol(isShifted ? "shift.fill" : "shift"),
                role: .special,
                showsCapsLockBar: isCapsLock,
                isActive: isShifted
            )
        ]
        thirdRowKeys.append(contentsOf: "zxcvbnm".map { letterKey($0, shifted: isShifted) })
        thirdRowKeys.append(deleteKey())

        let bottom = bottomRow(
            layerKey: KeySpec(action: .showNumbers, label: .text("123"), role: .special),
            showsGlobeKey: showsGlobeKey,
            returnKeyTitle: returnKeyTitle
        )

        return KeyboardLayoutSpec(
            rows: [
                topRow,
                homeRow,
                KeyboardRow(kind: .edgeSpecials, keys: thirdRowKeys),
                bottom,
            ],
            includesCandidateBar: true
        )
    }

    private static func letterKey(_ character: Character, shifted: Bool) -> KeySpec {
        let text = shifted ? String(character).uppercased() : String(character)
        return KeySpec(action: .character(text), label: .text(text), role: .letter)
    }

    // MARK: - Numbers / symbols

    private static func punctuationSpec(
        layer: KeyboardLayer,
        layerKeyTitle: String,
        layerAction: KeyAction,
        returnKeyTitle: String,
        showsGlobeKey: Bool,
        language: KeyboardLanguage
    ) -> KeyboardLayoutSpec {
        let firstRow: [String]
        let secondRow: [String]
        if layer == .numbers {
            firstRow = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]
            secondRow = ["-", "/", ":", ";", "(", ")", "$", "&", "@", "\""]
        } else {
            firstRow = ["[", "]", "{", "}", "#", "%", "^", "*", "+", "="]
            secondRow = ["_", "\\", "|", "~", "<", ">", "€", "£", "¥", "•"]
        }

        var thirdRowKeys: [KeySpec] = [
            KeySpec(action: layerAction, label: .text(layerKeyTitle), role: .special)
        ]
        thirdRowKeys.append(contentsOf: [".", ",", "?", "!", "'"].map { punctuationKey($0, language: language) })
        thirdRowKeys.append(deleteKey())

        let bottom = bottomRow(
            layerKey: KeySpec(action: .showLetters, label: .text("ABC"), role: .special),
            showsGlobeKey: showsGlobeKey,
            returnKeyTitle: returnKeyTitle
        )

        return KeyboardLayoutSpec(
            rows: [
                KeyboardRow(kind: .even, keys: firstRow.map { characterKey($0) }),
                KeyboardRow(kind: .halfOffset, keys: secondRow.map { characterKey($0) }),
                KeyboardRow(kind: .edgeSpecials, keys: thirdRowKeys),
                bottom,
            ],
            includesCandidateBar: true
        )
    }

    private static func characterKey(_ text: String) -> KeySpec {
        KeySpec(action: .character(text), label: .text(text), role: .character)
    }

    private static func punctuationKey(_ text: String, language: KeyboardLanguage) -> KeySpec {
        guard language == .chinese else { return characterKey(text) }
        let mapping = [",": "，", ".": "。", "?": "？", "!": "！", "'": "、"]
        return characterKey(mapping[text] ?? text)
    }

    // MARK: - Numeric pads

    private enum NumericPadKind {
        case numberPad
        case decimalPad
        case phonePad
    }

    private static func numericSpec(kind: NumericPadKind) -> KeyboardLayoutSpec {
        func numberRow(_ digits: String) -> KeyboardRow {
            KeyboardRow(kind: .even, keys: digits.map { characterKey(String($0)) })
        }

        let zero = characterKey("0")
        var bottomKeys: [KeySpec]
        switch kind {
        case .numberPad:
            bottomKeys = [KeySpec(action: .none, label: .none, role: .space), zero, deleteKey()]
        case .decimalPad:
            bottomKeys = [characterKey("."), zero, deleteKey()]
        case .phonePad:
            bottomKeys = [
                KeySpec(action: .character("+"), label: .text("+*#"), role: .special),
                zero,
                deleteKey(),
            ]
        }

        return KeyboardLayoutSpec(
            rows: [
                numberRow("123"),
                numberRow("456"),
                numberRow("789"),
                KeyboardRow(kind: .even, keys: bottomKeys),
            ],
            includesCandidateBar: false
        )
    }

    // MARK: - Shared pieces

    private static func deleteKey() -> KeySpec {
        KeySpec(action: .delete, label: .symbol("delete.left"), role: .special)
    }

    private static func bottomRow(layerKey: KeySpec, showsGlobeKey: Bool, returnKeyTitle: String) -> KeyboardRow {
        var keys: [KeySpec] = [layerKey]
        if showsGlobeKey {
            keys.append(
                KeySpec(action: .globe, label: .symbol("globe"), role: .special, allowsLongPress: true)
            )
        }
        keys.append(KeySpec(action: .space, label: .none, role: .space, allowsLongPress: !showsGlobeKey))
        keys.append(KeySpec(action: .newline, label: .text(returnKeyTitle), role: .returnKey))
        return KeyboardRow(kind: .bottom, keys: keys)
    }
}
