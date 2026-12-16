import SwiftUI
import CodeAutopsyCore

/// The autopsy form: project name, error message, the fix, and time spent.
/// Shows live character counts and inline validation. Nothing is saved until
/// the review screen approves a redacted card (Phase 4).
/// Focus order for the autopsy form: project name → error message → the fix
/// → hours → minutes.
enum FormField: Hashable {
    case projectName, errorMessage, theFix, hours, minutes
}

struct FormView: View {
    @ObservedObject private var viewModel: FormViewModel
    @FocusState private var focusedField: FormField?
    var onSubmit: () -> Void

    init(viewModel: FormViewModel, onSubmit: @escaping () -> Void) {
        self.viewModel = viewModel
        self.onSubmit = onSubmit
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("New autopsy card")
                    .font(.title2.weight(.semibold))
                    .frame(maxWidth: .infinity, alignment: .leading)

            Group {
                LabeledField(
                    title: "Project name",
                    placeholder: "e.g. MyApp",
                    text: $viewModel.projectName,
                    result: viewModel.projectNameResult,
                    limit: FormLimits.maxProjectName,
                    count: trimmedCount(viewModel.projectName),
                    onChange: { viewModel.validateAll() },
                    accessibilityIdentifier: "projectNameField"
                )
                .focused($focusedField, equals: .projectName)
                .submitLabel(.next)
                .onSubmit { focusedField = .errorMessage }

                LabeledField(
                    title: "Error message",
                    placeholder: "Paste the error message or stack trace here",
                    text: $viewModel.errorMessage,
                    result: viewModel.errorMessageResult,
                    limit: FormLimits.maxErrorMessage,
                    count: trimmedCount(viewModel.errorMessage),
                    isMultiline: true,
                    onChange: { viewModel.validateAll() },
                    accessibilityIdentifier: "errorMessageField"
                )
                .focused($focusedField, equals: .errorMessage)
                .submitLabel(.next)
                .onSubmit { focusedField = .theFix }

                LabeledField(
                    title: "The fix",
                    placeholder: "How did you fix it?",
                    text: $viewModel.theFix,
                    result: viewModel.theFixResult,
                    limit: FormLimits.maxTheFix,
                    count: trimmedCount(viewModel.theFix),
                    isMultiline: true,
                    onChange: { viewModel.validateAll() },
                    accessibilityIdentifier: "theFixField"
                )
                .focused($focusedField, equals: .theFix)
                .submitLabel(.next)
                .onSubmit { focusedField = .hours }

                TimeSpentField(
                    hours: $viewModel.hours,
                    minutes: $viewModel.minutes,
                    result: viewModel.timeResult,
                    onChange: { viewModel.validateAll() },
                    onSubmit: onSubmit,
                    hoursIdentifier: "hoursField",
                    minutesIdentifier: "minutesField"
                )
            }

            if !viewModel.isFormValid && viewModel.hasUnsavedChanges {
                Text("Fix the highlighted fields before continuing.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack {
                Button("Clear") {
                    viewModel.reset()
                    focusedField = .projectName
                }
                .keyboardShortcut(.delete, modifiers: [.shift])
                .accessibilityIdentifier("clearButton")
                Spacer()
                Button("Review & Redact") {
                    onSubmit()
                }
                .disabled(!viewModel.isFormValid)
                .keyboardShortcut(.return, modifiers: [.command])
                .accessibilityIdentifier("continueButton")
            }
        }
        .padding(24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .accessibilityIdentifier("formView")
        .onAppear { viewModel.validateAll() }
    }

    private func trimmedCount(_ text: String) -> Int {
        text.trimmingCharacters(in: .whitespacesAndNewlines).count
    }
}

/// A single labeled input with live character count and inline validation.
private struct LabeledField: View {
    let title: String
    let placeholder: String
    @Binding var text: String
    let result: ValidationResult
    let limit: Int
    let count: Int
    var isMultiline: Bool = false
    var onChange: (() -> Void)? = nil
    var accessibilityIdentifier: String? = nil

    var validationMessage: String? {
        if case let .invalid(message) = result { return message }
        return nil
    }

    private var isOverLimit: Bool { count > limit }
    private var isInvalid: Bool {
        if case .invalid = result { return true }
        return false
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            Group {
                if isMultiline {
                    PlainTextEditor(text: $text)
                        .frame(minHeight: 120)
                } else {
                    TextField(placeholder, text: $text)
                }
            }
            .textFieldStyle(.roundedBorder)
            .onChange(of: text) { _, _ in onChange?() }
            .accessibilityIdentifier(accessibilityIdentifier ?? "")
            .overlay(alignment: .topTrailing) {
                countBadge
            }
            .background(fieldBackground)
            .overlay(invalidBorder, alignment: .center)

            if let message = validationMessage {
                Text(message)
                    .font(.caption2)
                    .foregroundStyle(.red)
            }

            HStack {
                Text("\(count)/\(limit)")
                    .font(.caption2)
                    .foregroundStyle(isOverLimit ? .red : .secondary)
                Spacer()
                if isOverLimit {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                        .accessibilityLabel("Over character limit")
                }
            }
        }
    }

    @ViewBuilder
    private var countBadge: some View {
        if isOverLimit {
            Text("\(count)/\(limit)")
                .font(.caption2)
                .foregroundStyle(.white)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(.red, in: .capsule)
        }
    }

    @ViewBuilder
    private var fieldBackground: some View {
        if isOverLimit {
            Color.red.opacity(0.06)
        }
    }

    @ViewBuilder
    private var invalidBorder: some View {
        if isInvalid && !isOverLimit {
            RoundedRectangle(cornerRadius: 6)
                .stroke(.red, lineWidth: 1)
        }
    }
}

/// Hours and minutes inputs with a combined validation message.
/// Tab order is hours → minutes (natural declaration order).
private struct TimeSpentField: View {
    @Binding var hours: String
    @Binding var minutes: String
    let result: ValidationResult
    var onChange: (() -> Void)? = nil
    var onSubmit: () -> Void = {}
    var hoursIdentifier: String? = nil
    var minutesIdentifier: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Time spent")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            HStack(spacing: 8) {
                TextField("Hours", text: $hours)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 70)
                    .submitLabel(.next)
                    .onChange(of: hours) { _, _ in onChange?() }
                    .accessibilityIdentifier(hoursIdentifier ?? "")
                Text("h").font(.body)
                TextField("Minutes", text: $minutes)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 70)
                    .submitLabel(.done)
                    .onSubmit { onSubmit() }
                    .onChange(of: minutes) { _, _ in onChange?() }
                    .accessibilityIdentifier(minutesIdentifier ?? "")
                Text("min").font(.body)
            }

            if case let .invalid(message) = result {
                Text(message)
                    .font(.caption2)
                    .foregroundStyle(.red)
            }
        }
    }
}
