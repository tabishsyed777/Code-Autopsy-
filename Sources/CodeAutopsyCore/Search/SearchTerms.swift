import Foundation

/// Case- and diacritic-insensitive multi-word search. Every word must match
/// (AND semantics) against the normalized haystack.
enum SearchTerms {
    struct Term: Sendable, Equatable {
        var raw: String
        var normalized: String
    }

    static func parse(_ query: String) -> [Term] {
        query
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .split(whereSeparator: { $0.isWhitespace })
            .map { substring in
                let raw = String(substring)
                let normalized = raw.folding(
                    options: [.diacriticInsensitive, .caseInsensitive],
                    locale: .current
                )
                return Term(raw: raw, normalized: normalized)
            }
    }

    static func matches(_ terms: [Term], in haystack: String) -> Bool {
        let normalized = haystack.folding(
            options: [.diacriticInsensitive, .caseInsensitive],
            locale: .current
        )
        return terms.allSatisfy { normalized.contains($0.normalized) }
    }
}
