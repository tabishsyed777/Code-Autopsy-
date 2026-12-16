import Foundation

/// Result of validating a single form field.
public enum ValidationResult: Sendable, Equatable {
    case valid
    case invalid(message: String)
}

/// Fixed limits for the autopsy form. These mirror the product spec exactly.
public enum FormLimits {
    /// Project name: single line, required, up to 60 characters.
    public static let maxProjectName = 60
    /// Error message: multiline, required, up to 5,000 characters.
    public static let maxErrorMessage = 5_000
    /// The fix: multiline, required, up to 2,000 characters.
    public static let maxTheFix = 2_000
    /// Time spent: hours, 0 to 999.
    public static let maxHours = 999
    /// Time spent: minutes, 0 to 59.
    public static let maxMinutes = 59
    /// Time spent: 1 minute to 999 hours, expressed in minutes.
    public static let minTotalMinutes = 1
    public static let maxTotalMinutes = maxHours * 60
}

/// Pure validation rules for the autopsy form. No UI imports.
public enum FormValidator {
    /// Validates a required single-line field with a maximum length.
    /// Whitespace is trimmed before checking; the trimmed length is what matters.
    public static func validateRequiredSingleLine(
        _ raw: String,
        field: String,
        max: Int
    ) -> ValidationResult {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return .invalid(message: "\(field) is required")
        }
        guard trimmed.count <= max else {
            return .invalid(message: "\(field) is over the \(max)-character limit (\(trimmed.count))")
        }
        return .valid
    }

    public static func validateProjectName(_ raw: String) -> ValidationResult {
        validateRequiredSingleLine(raw, field: "Project name", max: FormLimits.maxProjectName)
    }

    public static func validateErrorMessage(_ raw: String) -> ValidationResult {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return .invalid(message: "Error message is required")
        }
        guard trimmed.count <= FormLimits.maxErrorMessage else {
            return .invalid(message: "Error message is over the \(FormLimits.maxErrorMessage)-character limit (\(trimmed.count))")
        }
        return .valid
    }

    public static func validateTheFix(_ raw: String) -> ValidationResult {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return .invalid(message: "The fix is required")
        }
        guard trimmed.count <= FormLimits.maxTheFix else {
            return .invalid(message: "The fix is over the \(FormLimits.maxTheFix)-character limit (\(trimmed.count))")
        }
        return .valid
    }

    /// Validates hours and minutes. Hours 0–999, minutes 0–59, combined total
    /// between 1 minute and 999 hours.
    public static func validateTimeSpent(hours: Int?, minutes: Int?) -> ValidationResult {
        guard let hours, hours >= 0, hours <= FormLimits.maxHours else {
            return .invalid(message: "Hours must be between 0 and \(FormLimits.maxHours)")
        }
        guard let minutes, minutes >= 0, minutes <= FormLimits.maxMinutes else {
            return .invalid(message: "Minutes must be between 0 and \(FormLimits.maxMinutes)")
        }
        let total = hours * 60 + minutes
        guard total >= FormLimits.minTotalMinutes else {
            return .invalid(message: "Time spent must be at least 1 minute")
        }
        guard total <= FormLimits.maxTotalMinutes else {
            return .invalid(message: "Time spent is over the \(FormLimits.maxHours)-hour limit")
        }
        return .valid
    }
}
