import SwiftUI
import CodeAutopsyCore

/// Holds the raw (unredacted) form input, its inline validation state, and the
/// current card preview state.
///
/// Raw text lives only in memory while the user edits. It is never logged,
/// written to disk, or persisted until it has passed redaction review (Phase 4).
@MainActor
final class FormViewModel: ObservableObject {
    @Published var projectName = ""
    @Published var errorMessage = ""
    @Published var theFix = ""
    @Published var hours = ""
    @Published var minutes = ""

    @Published var projectNameResult: ValidationResult = .valid
    @Published var errorMessageResult: ValidationResult = .valid
    @Published var theFixResult: ValidationResult = .valid
    @Published var timeResult: ValidationResult = .valid

    /// True when the discard-unsaved-changes confirmation is showing.
    @Published var showingDiscardWarning = false

    /// Whether the form is currently in the redaction review step.
    @Published var isReviewing = false
    /// Whether the detail pane is showing the blank/editing form even when saved cards exist.
    @Published var isShowingForm = false
    /// Status banner / confirmation state for Review & CardPreview UI.
    @Published var statusBanner: String?
    @Published var manualRedactPhrase = ""
    @Published var confirmRevealFinding: RedactionFinding?
    @Published var reviewedConfirmed = false
    /// Automatic & manual redaction findings per field.
    @Published var projectFindings: [RedactionFinding] = []
    @Published var errorFindings: [RedactionFinding] = []
    @Published var fixFindings: [RedactionFinding] = []
    /// History stack for manual redaction undo.
    @Published private var manualUndoStack: [[RedactionFinding]] = []

    /// The approved card preview, or nil when no card has been approved yet.
    @Published var cardContent: CardContent?
    /// Approved case matching `cardContent`, if saved/selected.
    @Published var approvedCase: AutopsyCase?
    /// Joke seed for the current preview; "New joke" changes it.
    @Published var jokeSeed = 0
    /// Whether to hide the tabzz footer mark (in-memory only).
    @Published var hideTabzzMark = false

    var canUndoManual: Bool { !manualUndoStack.isEmpty }

    /// True when any field differs from a fresh blank draft.
    var hasUnsavedChanges: Bool {
        !projectName.isEmpty
            || !errorMessage.isEmpty
            || !theFix.isEmpty
            || !hours.isEmpty
            || !minutes.isEmpty
    }

    /// True when every field passes validation.
    var isFormValid: Bool {
        if case .valid = projectNameResult,
           case .valid = errorMessageResult,
           case .valid = theFixResult,
           case .valid = timeResult {
            return true
        }
        return false
    }

    /// Revalidate every field. Call after each user edit.
    func validateAll() {
        projectNameResult = FormValidator.validateProjectName(projectName)
        errorMessageResult = FormValidator.validateErrorMessage(errorMessage)
        theFixResult = FormValidator.validateTheFix(theFix)
        timeResult = validateTime(hours: hours, minutes: minutes)
    }

    private func validateTime(hours: String, minutes: String) -> ValidationResult {
        let trimmedH = hours.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedM = minutes.trimmingCharacters(in: .whitespacesAndNewlines)
        // Allow one of the two time boxes to stay empty if the other has input,
        // while keeping both-blank invalid (0 minutes total).
        let h: Int? = trimmedH.isEmpty ? 0 : Int(trimmedH)
        let m: Int? = trimmedM.isEmpty ? 0 : Int(trimmedM)
        return FormValidator.validateTimeSpent(hours: h, minutes: m)
    }

    /// Reset all fields to blank and clear validation.
    func reset() {
        projectName = ""
        errorMessage = ""
        theFix = ""
        hours = ""
        minutes = ""
        showingDiscardWarning = false
        isReviewing = false
        statusBanner = nil
        manualRedactPhrase = ""
        confirmRevealFinding = nil
        reviewedConfirmed = false
        projectFindings = []
        errorFindings = []
        fixFindings = []
        manualUndoStack = []
        cardContent = nil
        approvedCase = nil
        jokeSeed = 0
        hideTabzzMark = false
        projectNameResult = .valid
        errorMessageResult = .valid
        theFixResult = .valid
        timeResult = .valid
    }

    /// Scan all text fields locally and enter the review step.
    func beginReview() {
        validateAll()
        guard isFormValid else { return }
        projectFindings = RedactionEngine.scan(projectName, field: "projectName")
        errorFindings = RedactionEngine.scan(errorMessage, field: "errorMessage")
        fixFindings = RedactionEngine.scan(theFix, field: "theFix")
        manualUndoStack = []
        manualRedactPhrase = ""
        confirmRevealFinding = nil
        reviewedConfirmed = false
        isReviewing = true
    }

    func rawText(forField field: String) -> String {
        switch field {
        case "projectName": return projectName
        case "errorMessage": return errorMessage
        case "theFix": return theFix
        default: return ""
        }
    }

    var redactedProjectName: String {
        Redactor.redact(projectName, findings: projectFindings)
    }

    var redactedErrorMessage: String {
        Redactor.redact(errorMessage, findings: errorFindings)
    }

    var redactedTheFix: String {
        Redactor.redact(theFix, findings: fixFindings)
    }

    func setFindingHidden(_ target: RedactionFinding, hidden: Bool) {
        func update(_ list: inout [RedactionFinding]) {
            if let idx = list.firstIndex(where: { $0.range == target.range && $0.type == target.type }) {
                list[idx].isHidden = hidden
            }
        }
        switch target.field {
        case "projectName": update(&projectFindings)
        case "errorMessage": update(&errorFindings)
        case "theFix": update(&fixFindings)
        default: break
        }
    }

    func hidePhraseEverywhere(_ phrase: String) {
        guard !phrase.isEmpty else { return }
        manualUndoStack.append(projectFindings + errorFindings + fixFindings)

        func addMatches(in text: String, field: String, into list: inout [RedactionFinding]) {
            var searchStart = text.startIndex
            while searchStart < text.endIndex,
                  let range = text.range(of: phrase, options: [.caseInsensitive], range: searchStart..<text.endIndex) {
                let overlaps = list.contains {
                    $0.isHidden && $0.range.overlaps(range)
                }
                if !overlaps {
                    list.append(RedactionFinding(
                        type: .customText,
                        range: range,
                        field: field,
                        source: .manual,
                        isHidden: true
                    ))
                }
                searchStart = range.upperBound
            }
        }

        addMatches(in: projectName, field: "projectName", into: &projectFindings)
        addMatches(in: errorMessage, field: "errorMessage", into: &errorFindings)
        addMatches(in: theFix, field: "theFix", into: &fixFindings)
    }

    func undoManualFinding() {
        guard let previous = manualUndoStack.popLast() else { return }
        projectFindings = previous.filter { $0.field == "projectName" }
        errorFindings = previous.filter { $0.field == "errorMessage" }
        fixFindings = previous.filter { $0.field == "theFix" }
    }

    /// Approve the redacted text, build both the CardContent and redacted AutopsyCase,
    /// and discard the raw unredacted form strings from memory.
    func approveAndBuildCard() -> (CardContent, AutopsyCase) {
        let safeProject = redactedProjectName.trimmingCharacters(in: .whitespacesAndNewlines)
        let safeError = redactedErrorMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        let safeFix = redactedTheFix.trimmingCharacters(in: .whitespacesAndNewlines)

        let h = Int(self.hours.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
        let m = Int(self.minutes.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
        let timeSpentSeconds = TimeInterval((h * 60 + m) * 60)
        let category = BugClassifier.classify(safeError)
        let now = Date()

        let content = CardGenerator.generate(
            projectName: safeProject.isEmpty ? "(redacted)" : safeProject,
            errorMessage: safeError,
            theFix: safeFix.isEmpty ? "(redacted)" : safeFix,
            timeSpentSeconds: timeSpentSeconds,
            category: category,
            seed: jokeSeed,
            date: now
        )
        let caze = AutopsyCase(
            projectName: RedactedText(safeProject.isEmpty ? "(redacted)" : safeProject),
            errorMessage: RedactedText(safeError),
            theFix: RedactedText(safeFix.isEmpty ? "(redacted)" : safeFix),
            timeSpentSeconds: timeSpentSeconds,
            causeOfDeath: category,
            jokeSeed: jokeSeed,
            createdAt: now,
            updatedAt: now
        )

        // Discard originals immediately after approval.
        projectName = ""
        errorMessage = ""
        theFix = ""
        hours = ""
        minutes = ""
        projectFindings = []
        errorFindings = []
        fixFindings = []
        manualUndoStack = []
        isReviewing = false
        cardContent = content
        approvedCase = caze
        return (content, caze)
    }

    /// Validate and build a card preview directly (used if calling programmatically).
    func submitForm() -> CardContent? {
        validateAll()
        guard isFormValid else { return nil }
        beginReview()
        return approveAndBuildCard().0
    }

    /// Regenerate the current preview with a new joke seed on the approved case.
    func newJoke() -> CardContent? {
        guard let existing = approvedCase else { return nil }
        jokeSeed += 1
        var updated = existing
        updated.jokeSeed = jokeSeed
        updated.updatedAt = Date()
        let content = CardGenerator.generate(
            projectName: updated.projectName.redactedValue(),
            errorMessage: updated.errorMessage.redactedValue(),
            theFix: updated.theFix.redactedValue(),
            timeSpentSeconds: updated.timeSpentSeconds,
            category: updated.causeOfDeath,
            seed: updated.jokeSeed,
            date: updated.createdAt
        )
        approvedCase = updated
        cardContent = content
        return content
    }
}
