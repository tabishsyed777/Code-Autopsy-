import Foundation

/// A string that is guaranteed to hold redacted text only.
///
/// The original (pre-redaction) value must never reach an instance of this type.
/// Never log, print, crash-report, or persist `redactedValue()` output: it is
/// field content that may still contain secrets the redaction engine missed.
/// Use `description` (a placeholder) anywhere a value might be interpolated into
/// a log or diagnostic message.
public struct RedactedText: Sendable, Equatable, Codable {
    private(set) public var text: String

    public init(_ text: String) {
        self.text = text
    }

    public var isEmpty: Bool { text.isEmpty }
    public var count: Int { text.count }

    /// The redacted string. Callers: this is field content — do not write it to
    /// logs, crash messages, temp files, or UserDefaults.
    public func redactedValue() -> String { text }

    public var description: String { "[RedactedText]" }
    public var debugDescription: String { "[RedactedText]" }
}
