import Foundation

enum KeyboardLanguage: Equatable {
    case english
    case chinese
}

/// Pinyin composition engine backed by a compact bundled dictionary
/// (`pinyin.json`): syllable table, per-syllable character candidates ordered by
/// frequency, and common two-to-four character words.
final class PinyinEngine {
    static let shared = PinyinEngine()

    private struct Payload: Decodable {
        let syllables: [String]
        let chars: [String: [String]]
        let words: [String: [String]]
    }

    private var chars: [String: [String]] = [:]
    private var words: [String: [String]] = [:]
    private var syllables: Set<String> = []
    private var maxSyllableLength = 6
    private var didLoad = false

    private init() {}

    func loadIfNeeded() {
        guard !didLoad else { return }
        didLoad = true
        guard
            let url = Bundle(for: PinyinEngine.self).url(forResource: "pinyin", withExtension: "json"),
            let data = try? Data(contentsOf: url),
            let payload = try? JSONDecoder().decode(Payload.self, from: data)
        else {
            return
        }
        chars = payload.chars
        words = payload.words
        syllables = Set(payload.syllables)
        maxSyllableLength = payload.syllables.map { $0.count }.max() ?? 6
    }

    /// Candidates for a composition buffer such as "ni" or "nihao".
    func candidates(for buffer: String, limit: Int = 3) -> [String] {
        loadIfNeeded()
        let lower = buffer.lowercased()
        guard !lower.isEmpty, lower.allSatisfy({ $0.isLetter }) else { return [] }

        var results: [String] = []
        if let list = words[lower] {
            results.append(contentsOf: list)
        }

        let segments = segment(lower)
        if segments.count > 1 {
            let key = segments.joined()
            if let list = words[key] {
                results.append(contentsOf: list)
            }
        }
        if let first = segments.first, let list = chars[first] {
            results.append(contentsOf: list)
        }

        var seen = Set<String>()
        var output: [String] = []
        for item in results where !item.isEmpty {
            guard seen.insert(item).inserted else { continue }
            output.append(item)
            if output.count == limit { break }
        }
        return output
    }

    /// Greedy longest-match segmentation. The trailing token may be a partial
    /// syllable, e.g. "nih" -> ["ni", "h"].
    func segment(_ buffer: String) -> [String] {
        loadIfNeeded()
        let characters = Array(buffer.lowercased())
        var tokens: [String] = []
        var index = 0
        while index < characters.count {
            let remaining = characters.count - index
            var length = min(maxSyllableLength, remaining)
            var matched = 0
            while length >= 1 {
                let candidate = String(characters[index..<(index + length)])
                if syllables.contains(candidate) {
                    matched = length
                    break
                }
                length -= 1
            }
            if matched > 0 {
                tokens.append(String(characters[index..<(index + matched)]))
                index += matched
            } else {
                tokens.append(String(characters[index]))
                index += 1
            }
        }
        return tokens
    }
}
