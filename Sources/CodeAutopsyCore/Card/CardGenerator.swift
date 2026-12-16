import Foundation

/// The rendered content of one autopsy card. All strings are safe to display;
/// until Phase 4 they are treated as "not redacted yet" and never exported.
public struct CardContent: Sendable, Equatable {
    public var projectName: String
    public var causeOfDeathHeadline: String
    public var timeOfSuffering: String
    public var timeQuip: String
    public var theFix: String
    public var date: String
    public var jokeSeed: Int
}

/// Generates the text content of an autopsy card from a case. Pure logic: no
/// UI imports, no logging, no network. The same seed always yields the same
/// card, so a saved card reads identically on reopen.
public enum CardGenerator {
    /// Maximum lines shown for the error message before truncating with "…".
    public static let maxErrorLines = 8
    /// Maximum lines shown for the fix before truncating with "…".
    public static let maxFixLines = 6
    /// Ellipsis appended when text is truncated by line count.
    public static let ellipsis = "…"

    public static func generate(
        projectName: String,
        errorMessage: String,
        theFix: String,
        timeSpentSeconds: TimeInterval,
        category: BugCategory,
        seed: Int,
        date: Date = Date()
    ) -> CardContent {
        let headline = CardGenerator.elementAtDeterministicIndex(
            CardTemplates.templates(for: category), seed
        )
        let totalMinutes = Int((timeSpentSeconds / 60.0).rounded())
        let timeOfSuffering = durationString(totalMinutes: totalMinutes)
        let timeQuip = DurationQuips.quip(forTotalMinutes: totalMinutes)
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short

        return CardContent(
            projectName: projectName,
            causeOfDeathHeadline: headline,
            timeOfSuffering: timeOfSuffering,
            timeQuip: timeQuip,
            theFix: excerpt(theFix, maxLines: maxFixLines),
            date: formatter.string(from: date),
            jokeSeed: seed
        )
    }

    /// Deterministically picks a template index from the seed.
    private static func elementAtDeterministicIndex(_ templates: [String], _ seed: Int) -> String {
        guard !templates.isEmpty else { return "" }
        let index = seed % templates.count
        return templates[Swift.max(0, index)]
    }

    /// Shows at most `maxLines` lines of `text`, appending `…` when truncated.
    /// Line breaks are counted; multi-unit characters (emoji) are handled
    /// correctly because we split by Swift's line semantics, not by UTF-16.
    static func excerpt(_ text: String, maxLines: Int) -> String {
        let lines = text.split(
            omittingEmptySubsequences: false,
            whereSeparator: { $0.isNewline }
        )
        if lines.count <= maxLines {
            return lines.map(String.init).joined(separator: "\n")
        }
        return lines.prefix(maxLines).map(String.init).joined(separator: "\n") + "\n" + ellipsis
    }
}

/// Formats a duration in minutes as a natural string, e.g. "45 minutes",
/// "3 hours 10 minutes", "1 minute", "1 hour".
public func durationString(totalMinutes: Int) -> String {
    let hours = totalMinutes / 60
    let minutes = totalMinutes % 60
    switch (hours, minutes) {
    case (0, 0): return "0 minutes"
    case (0, _): return "\(minutes) minute\(minutes == 1 ? "" : "s")"
    case (_, 0): return "\(hours) hour\(hours == 1 ? "" : "s")"
    default: return "\(hours) hour\(hours == 1 ? "" : "s") \(minutes) minute\(minutes == 1 ? "" : "s")"
    }
}
