import SwiftUI
import CodeAutopsyCore

/// Interactive redaction review screen shown after form validation and before
/// any card is saved or exported.
struct ReviewView: View {
    @ObservedObject var viewModel: FormViewModel
    let onBackToEdit: () -> Void
    let onApprove: (CardContent, AutopsyCase) -> Void

    private var allFindings: [RedactionFinding] {
        viewModel.projectFindings + viewModel.errorFindings + viewModel.fixFindings
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header

                automaticDisclaimerBanner

                manualRedactionBar

                findingsSection

                redactedPreviewSection

                footerActions
            }
            .padding(24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .accessibilityIdentifier("reviewView")
        .alert(
            "Reveal detected item?",
            isPresented: Binding(
                get: { viewModel.confirmRevealFinding != nil },
                set: { if !$0 { viewModel.confirmRevealFinding = nil } }
            ),
            presenting: viewModel.confirmRevealFinding
        ) { finding in
            Button("Keep Hidden", role: .cancel) {
                viewModel.confirmRevealFinding = nil
            }
            Button("Reveal in Output", role: .destructive) {
                viewModel.setFindingHidden(finding, hidden: false)
                viewModel.confirmRevealFinding = nil
            }
        } message: { finding in
            Text("This \(finding.label) finding looks sensitive. Leaving it unhidden could expose it in your saved card or PNG.")
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Review & Redact")
                    .font(.title2.weight(.semibold))
                Text("Only redacted text is saved or exported. Originals stay in memory and are discarded after approval.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("Undo Last Hide") {
                viewModel.undoManualFinding()
            }
            .disabled(!viewModel.canUndoManual)
            .keyboardShortcut("z", modifiers: [.command])
        }
    }

    private var automaticDisclaimerBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "shield.lefthalf.filled")
                .foregroundStyle(.blue)
            Text("Automatic detection can miss things — check the redacted output below before approving.")
                .font(.caption)
                .foregroundStyle(.primary)
            Spacer()
        }
        .padding(12)
        .background(.blue.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
    }

    private var manualRedactionBar: some View {
        HStack(spacing: 8) {
            TextField("Hide custom word or secret across all fields as [TEXT]…", text: $viewModel.manualRedactPhrase)
                .textFieldStyle(.roundedBorder)
                .onSubmit { applyManualHide() }
                .accessibilityIdentifier("manualRedactField")
            Button("Hide all matches") {
                applyManualHide()
            }
            .disabled(viewModel.manualRedactPhrase.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .accessibilityIdentifier("manualRedactButton")
        }
    }

    private var findingsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Detected findings (\(allFindings.count))")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            if allFindings.isEmpty {
                Text("No automatic secrets or paths detected. You can still hide custom words above.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
            } else {
                VStack(spacing: 6) {
                    ForEach(Array(allFindings.enumerated()), id: \.offset) { _, finding in
                        let sourceText = viewModel.rawText(forField: finding.field)
                        let preview = RedactionEngine.maskedPreview(for: finding, in: sourceText)
                        HStack {
                            Text(finding.field)
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .frame(width: 96, alignment: .leading)
                            Text(preview.maskedPreview)
                                .font(.caption.monospaced())
                            Spacer()
                            Toggle(
                                "Hide",
                                isOn: Binding(
                                    get: { finding.isHidden },
                                    set: { newValue in
                                        if !newValue && finding.source == .automatic {
                                            viewModel.confirmRevealFinding = finding
                                        } else {
                                            viewModel.setFindingHidden(finding, hidden: newValue)
                                        }
                                    }
                                )
                            )
                            .toggleStyle(.switch)
                            .labelsHidden()
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.secondary.opacity(0.07), in: RoundedRectangle(cornerRadius: 6))
                    }
                }
            }
        }
    }

    private var redactedPreviewSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Redacted output preview")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            GroupBox("Project name") {
                Text(viewModel.redactedProjectName)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            GroupBox("Error message") {
                Text(viewModel.redactedErrorMessage)
                    .font(.caption.monospaced())
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            GroupBox("The fix") {
                Text(viewModel.redactedTheFix)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private var footerActions: some View {
        VStack(alignment: .leading, spacing: 12) {
            Toggle("I've reviewed the redacted text and confirm no secrets remain.", isOn: $viewModel.reviewedConfirmed)
                .accessibilityIdentifier("approveReviewToggle")

            HStack {
                Button("Back to edit") {
                    onBackToEdit()
                }
                Spacer()
                Button("Approve & Build Card") {
                    let (content, autopsyCase) = viewModel.approveAndBuildCard()
                    onApprove(content, autopsyCase)
                }
                .buttonStyle(.borderedProminent)
                .disabled(!viewModel.reviewedConfirmed)
                .accessibilityIdentifier("approveCardButton")
            }
        }
    }

    private func applyManualHide() {
        let trimmed = viewModel.manualRedactPhrase.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        viewModel.hidePhraseEverywhere(trimmed)
        viewModel.manualRedactPhrase = ""
    }
}
