import Foundation

/// "Cause of death" headline templates, one list per bug category.
///
/// Every headline is a light, self-aware joke about the *bug* — never about a
/// person, never profane, never about real-world death or self-harm. Templates
/// never quote raw user input.
///
/// Each category has at least five distinct, non-empty templates. Selection is
/// deterministic from the stored joke seed so a saved card always reads the
/// same; a "New joke" button changes the seed.
public enum CardTemplates {
    public static func templates(for category: BugCategory) -> [String] {
        switch category {
        case .nullOrNil: return nullOrNilTemplates
        case .indexOutOfRange: return indexOutOfRangeTemplates
        case .syntax: return syntaxTemplates
        case .typeMismatch: return typeMismatchTemplates
        case .timeoutOrNetwork: return timeoutOrNetworkTemplates
        case .permission: return permissionTemplates
        case .dependency: return dependencyTemplates
        case .configuration: return configurationTemplates
        case .unknown: return unknownTemplates
        }
    }

    private static let nullOrNilTemplates = [
        "An unwrapped nil that looked fine in testing",
        "Force-unwrapped optional, meet reality",
        "Nil where a value was promised",
        "The optional was empty, the confidence was not",
        "Implicitly unwrapped, explicitly regretted",
    ]

    private static let indexOutOfRangeTemplates = [
        "Asked for element 42 of a 3-element array",
        "Index out of range, confidence in bounds",
        "Walked past the end of the collection",
        "Subscript ambition exceeded array length",
        "One index too far",
    ]

    private static let syntaxTemplates = [
        "A missing parenthesis and a broken heart",
        "The compiler couldn't parse the vibes",
        "Unexpected token: Friday afternoon",
        "Syntax error: structure not found",
        "Braces unbalanced, like my workflow",
    ]

    private static let typeMismatchTemplates = [
        "Passed a string where an integer was expected",
        "Type mismatch: the compiler judged you",
        "Expected Int, got enthusiasm",
        "Cannot convert values, much like this relationship",
        "A type cast that refused to happen",
    ]

    private static let timeoutOrNetworkTemplates = [
        "The network gave up before we did",
        "Request timed out while waiting for a miracle",
        "Connection refused by the universe",
        "DNS: not found, much like the fix",
        "The server took a nap and never woke",
    ]

    private static let permissionTemplates = [
        "Sandbox said no, and meant it",
        "Entitlement missing, access denied",
        "Permission denied: the file keeps its secrets",
        "Not authorized to perform this operation",
        "The operating system said 'no'",
    ]

    private static let dependencyTemplates = [
        "No such module: the missing piece",
        "Package resolution failed at the worst moment",
        "Dependency not found, build broken",
        "CocoaPods install: still pending",
        "Module imported but never linked",
    ]

    private static let configurationTemplates = [
        "Info.plist key missing in action",
        "Environment variable not set",
        "Configuration value where it shouldn't be",
        "Default value failed to default",
        "Plist entry absent, runtime confused",
    ]

    private static let unknownTemplates = [
        "An error of unknown origin and questionable intent",
        "The logs were unhelpful, as logs often are",
        "Something went wrong, precisely what is unclear",
        "An unspecified failure of mysterious character",
        "Error category: we're still figuring it out",
    ]
}

/// Duration quips scaled to how long the bug lasted. Light and self-aware,
/// about the time spent, never about the person.
public enum DurationQuips {
    public static func quip(forTotalMinutes minutes: Int) -> String {
        switch minutes {
        case 0..<5: return "A brief encounter."
        case 5..<30: return "A short stint with the debugger."
        case 30..<120: return "A morning, more or less."
        case 120..<480: return "A workday, given to the bug."
        case 480..<1440: return "More than a day. Ouch."
        default: return "A saga. We salute you."
        }
    }
}
