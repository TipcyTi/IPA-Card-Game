import UIKit

struct LexiconEntry: Equatable {
    let userInput: String
    let documentText: String
}

/// Wraps `UILexicon`: the system-supplied supplementary dictionary (contacts,
/// text-replacement shortcuts and other personal vocabulary). It is the only
/// dictionary this keyboard uses for completions and shortcut expansion.
final class LexiconStore {
    private(set) var entries: [LexiconEntry] = []
    private(set) var isLoading = false
    private(set) var hasLoaded = false
    private var lastRequestDate: Date?
    private var pendingCompletion: (() -> Void)?

    func load(using controller: UIInputViewController, force: Bool = false, completion: (() -> Void)? = nil) {
        if isLoading {
            pendingCompletion = completion
            return
        }
        if hasLoaded && !force {
            completion?()
            return
        }
        isLoading = true
        pendingCompletion = completion
        lastRequestDate = Date()

        controller.requestSupplementaryLexicon { [weak self] lexicon in
            DispatchQueue.main.async {
                guard let self else { return }
                self.entries = LexiconStore.normalize(lexicon.entries)
                self.isLoading = false
                self.hasLoaded = true
                let callback = self.pendingCompletion
                self.pendingCompletion = nil
                callback?()
            }
        }
    }

    func refreshIfStale(using controller: UIInputViewController, completion: (() -> Void)? = nil) {
        let stale = lastRequestDate.map { Date().timeIntervalSince($0) > 30 } ?? true
        load(using: controller, force: stale, completion: completion)
    }

    func completions(for prefix: String, limit: Int = 3) -> [String] {
        guard !prefix.isEmpty else { return [] }
        let lowered = prefix.lowercased()
        var results: [String] = []
        var seen = Set<String>()

        for entry in entries where entry.userInput.lowercased().hasPrefix(lowered) {
            let word = entry.userInput
            let key = word.lowercased()
            guard key != lowered, !seen.contains(key) else { continue }
            seen.insert(key)
            results.append(LexiconStore.matchingCase(of: word, prefix: prefix))
            if results.count == limit { break }
        }
        return results
    }

    /// Native keyboards expand text-replacement shortcuts when a space follows
    /// the shortcut token.
    func expansion(for token: String) -> String? {
        let lowered = token.lowercased()
        for entry in entries where entry.userInput.lowercased() == lowered {
            if entry.documentText.lowercased() != lowered {
                return entry.documentText
            }
        }
        return nil
    }

    var shortcutCount: Int {
        entries.filter { $0.documentText.lowercased() != $0.userInput.lowercased() }.count
    }

    // MARK: - Helpers

    static func token(in context: String) -> String {
        var characters: [Character] = []
        for character in context.reversed() {
            if character.isLetter || character == "'" || character == "’" {
                characters.append(character)
            } else {
                break
            }
        }
        guard characters.count <= 32 else { return "" }
        return String(characters.reversed())
    }

    private static func matchingCase(of word: String, prefix: String) -> String {
        guard let firstInput = prefix.first, firstInput.isUppercase else { return word }
        guard let first = word.first else { return word }
        return String(first).uppercased() + String(word.dropFirst())
    }

    private static func normalize(_ raw: [UILexiconEntry]) -> [LexiconEntry] {
        var seen = Set<String>()
        var result: [LexiconEntry] = []
        for entry in raw {
            let input = entry.userInput.trimmingCharacters(in: .whitespacesAndNewlines)
            let text = entry.documentText.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !input.isEmpty, !text.isEmpty, input.count <= 32, text.count <= 120 else { continue }
            guard !input.contains("\n"), !text.contains("\n") else { continue }
            let key = input.lowercased()
            guard !seen.contains(key) else { continue }
            seen.insert(key)
            result.append(LexiconEntry(userInput: input, documentText: text))
        }
        return result
    }
}
