import Foundation
import Testing
@testable import CodeAutopsyCore

struct CardTests {
    // MARK: - Classification: at least 3 sample errors per category

    @Test
    func classifiesNullOrNil() {
        #expect(BugClassifier.classify("fatal error: unexpectedly found nil while unwrapping an Optional value") == .nullOrNil)
        #expect(BugClassifier.classify("force unwrapped nil") == .nullOrNil)
        #expect(BugClassifier.classify("implicitly unwrapped optional is nil") == .nullOrNil)
    }

    @Test
    func classifiesIndexOutOfRange() {
        #expect(BugClassifier.classify("Index out of range") == .indexOutOfRange)
        #expect(BugClassifier.classify("Array index out of bounds") == .indexOutOfRange)
        #expect(BugClassifier.classify("fatal error: index out of range") == .indexOutOfRange)
    }

    @Test
    func classifiesSyntax() {
        #expect(BugClassifier.classify("syntax error: unexpected token") == .syntax)
        #expect(BugClassifier.classify("expected '}' at end of file") == .syntax)
        #expect(BugClassifier.classify("cannot parse input") == .syntax)
    }

    @Test
    func classifiesTypeMismatch() {
        #expect(BugClassifier.classify("type mismatch in assignment") == .typeMismatch)
        #expect(BugClassifier.classify("cannot convert value of type 'String' to expected 'Int'") == .typeMismatch)
        #expect(BugClassifier.classify("expected type Int") == .typeMismatch)
    }

    @Test
    func classifiesTimeoutOrNetwork() {
        #expect(BugClassifier.classify("The request timed out") == .timeoutOrNetwork)
        #expect(BugClassifier.classify("Network connection refused") == .timeoutOrNetwork)
        #expect(BugClassifier.classify("Socket timeout") == .timeoutOrNetwork)
    }

    @Test
    func classifiesPermission() {
        #expect(BugClassifier.classify("Permission denied") == .permission)
        #expect(BugClassifier.classify("Not authorized to perform this operation") == .permission)
        #expect(BugClassifier.classify("Sandbox denied file-write") == .permission)
    }

    @Test
    func classifiesDependency() {
        #expect(BugClassifier.classify("No such module: Alamofire") == .dependency)
        #expect(BugClassifier.classify("Package resolution failed") == .dependency)
        #expect(BugClassifier.classify("Dependency not found") == .dependency)
    }

    @Test
    func classifiesConfiguration() {
        #expect(BugClassifier.classify("Info.plist key missing") == .configuration)
        #expect(BugClassifier.classify("Environment variable not set") == .configuration)
        #expect(BugClassifier.classify("Missing configuration value") == .configuration)
    }

    @Test
    func classifiesUnknownFallback() {
        #expect(BugClassifier.classify("Something completely unexpected happened") == .unknown)
        #expect(BugClassifier.classify("") == .unknown)
    }

    // MARK: - Card generation: same seed => same card

    @Test
    func sameSeedProducesSameCard() {
        let a = CardGenerator.generate(
            projectName: "App", errorMessage: "Index out of range",
            theFix: "Added a bounds check", timeSpentSeconds: 90,
            category: .indexOutOfRange, seed: 42
        )
        let b = CardGenerator.generate(
            projectName: "App", errorMessage: "Index out of range",
            theFix: "Added a bounds check", timeSpentSeconds: 90,
            category: .indexOutOfRange, seed: 42
        )
        #expect(a == b)
        #expect(a.jokeSeed == 42)
    }

    @Test
    func differentSeedMayProduceDifferentCard() {
        let a = CardGenerator.generate(
            projectName: "App", errorMessage: "Nil found",
            theFix: "Guard it", timeSpentSeconds: 60,
            category: .nullOrNil, seed: 1
        )
        let b = CardGenerator.generate(
            projectName: "App", errorMessage: "Nil found",
            theFix: "Guard it", timeSpentSeconds: 60,
            category: .nullOrNil, seed: 2
        )
        // At least the seed is recorded; headlines come from a deterministic table.
        #expect(a.jokeSeed == 1)
        #expect(b.jokeSeed == 2)
    }

    @Test
    func cardContentHasExpectedSections() {
        let content = CardGenerator.generate(
            projectName: "MyApp", errorMessage: "Permission denied",
            theFix: "Added the entitlement", timeSpentSeconds: 1800,
            category: .permission, seed: 7
        )
        #expect(content.projectName == "MyApp")
        #expect(!content.causeOfDeathHeadline.isEmpty)
        #expect(content.timeOfSuffering == "30 minutes")
        #expect(!content.timeQuip.isEmpty)
        #expect(content.theFix == "Added the entitlement")
        #expect(!content.date.isEmpty)
    }

    // MARK: - Duration formatting: singular and plural

    @Test
    func durationStringZeroMinutes() {
        #expect(durationString(totalMinutes: 0) == "0 minutes")
    }

    @Test
    func durationStringSingularMinute() {
        #expect(durationString(totalMinutes: 1) == "1 minute")
    }

    @Test
    func durationStringPluralMinutes() {
        #expect(durationString(totalMinutes: 45) == "45 minutes")
    }

    @Test
    func durationStringSingularHour() {
        #expect(durationString(totalMinutes: 60) == "1 hour")
    }

    @Test
    func durationStringHoursAndMinutes() {
        #expect(durationString(totalMinutes: 190) == "3 hours 10 minutes")
    }

    @Test
    func durationStringHoursOnly() {
        #expect(durationString(totalMinutes: 180) == "3 hours")
    }

    // MARK: - Templates: at least 5 per category, non-empty, unique

    @Test
    func everyCategoryHasAtLeastFiveNonEmptyUniqueTemplates() {
        for category in BugCategory.allCases {
            let templates = CardTemplates.templates(for: category)
            #expect(templates.count >= 5, "\(category) has \(templates.count) templates")
            for template in templates {
                #expect(!template.isEmpty, "\(category) has an empty template")
            }
            let unique = Set(templates)
            #expect(unique.count == templates.count, "\(category) has duplicate templates")
        }
    }

    // MARK: - Excerpt: error capped at 8 lines, fix capped at 6 lines

    @Test
    func excerptShortTextUnchanged() {
        let short = "line one\nline two"
        #expect(CardGenerator.excerpt(short, maxLines: 8) == short)
    }

    @Test
    func excerptErrorCappedAtEightLines() {
        let long = (1...10).map { "line \($0)" }.joined(separator: "\n")
        let result = CardGenerator.excerpt(long, maxLines: CardGenerator.maxErrorLines)
        let expected = (1...8).map { "line \($0)" }.joined(separator: "\n") + "\n\(CardGenerator.ellipsis)"
        #expect(result == expected)
        #expect(result.contains(CardGenerator.ellipsis))
    }

    @Test
    func excerptFixCappedAtSixLines() {
        let long = (1...9).map { "fix line \($0)" }.joined(separator: "\n")
        let result = CardGenerator.excerpt(long, maxLines: CardGenerator.maxFixLines)
        let expected = (1...6).map { "fix line \($0)" }.joined(separator: "\n") + "\n\(CardGenerator.ellipsis)"
        #expect(result == expected)
        #expect(result.contains(CardGenerator.ellipsis))
    }

    @Test
    func excerptRespectsMultiUnitCharacters() {
        let emojiLine = String(repeating: "😀", count: 5)
        let long = (1...9).map { _ in emojiLine }.joined(separator: "\n")
        let result = CardGenerator.excerpt(long, maxLines: CardGenerator.maxFixLines)
        let expectedLines = (1...6).map { _ in emojiLine }
        #expect(result == expectedLines.joined(separator: "\n") + "\n\(CardGenerator.ellipsis)")
    }
}
