import SwiftUI
import CodeAutopsyCore

/// Main window: sidebar (searchable saved cards) + detail flow:
/// Form -> Redaction Review -> Approved Card Preview & Export (PNG / Copy Image).
struct ContentView: View {
    @EnvironmentObject private var controller: CaseStoreController
    @StateObject private var form = FormViewModel()

    var body: some View {
        NavigationSplitView {
            SidebarView(
                cases: controller.cases,
                selectedCaseId: $controller.selectedCaseId,
                searchQuery: $controller.searchQuery,
                pendingDeleteId: $controller.pendingDeleteId,
                onSelect: { caze in
                    openSavedCase(caze)
                },
                onDelete: { id in
                    if form.approvedCase?.id == id {
                        form.reset()
                    }
                    Task { await controller.remove(id: id) }
                }
            )
        } detail: {
            Group {
                if form.isReviewing {
                    ReviewView(
                        viewModel: form,
                        onBackToEdit: {
                            form.isReviewing = false
                        },
                        onApprove: { content, caze in
                            Task {
                                await controller.append(caze)
                                form.isShowingForm = false
                                form.cardContent = content
                                form.approvedCase = caze
                                form.statusBanner = "Saved redacted card locally."
                            }
                        }
                    )
                } else if let content = form.cardContent {
                    CardPreview(
                        content: content,
                        jokeSeed: $form.jokeSeed,
                        hideTabzzMark: $form.hideTabzzMark,
                        statusBanner: form.statusBanner,
                        onNewJoke: {
                            if let updated = form.newJoke(), let caze = form.approvedCase {
                                Task { await controller.replace(caze) }
                                form.cardContent = updated
                            }
                        },
                        onSavePNG: {
                            do {
                                if let url = try CardExporter.savePNG(content: content, hideTabzzMark: form.hideTabzzMark) {
                                    form.statusBanner = "Saved PNG to \(url.lastPathComponent)"
                                }
                            } catch {
                                controller.errorAlert = error.localizedDescription
                            }
                        },
                        onCopyImage: {
                            do {
                                try CardExporter.copyImage(content: content, hideTabzzMark: form.hideTabzzMark)
                                form.statusBanner = "Copied card image to clipboard (no text placed on pasteboard)."
                            } catch {
                                controller.errorAlert = error.localizedDescription
                            }
                        },
                        onNewCard: startNewCard
                    )
                } else if form.isShowingForm || (controller.cases.isEmpty && controller.searchQuery.isEmpty) {
                    FormView(viewModel: form) {
                        form.beginReview()
                    }
                } else {
                    DetailPlaceholder(onNewCard: startNewCard)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    startNewCard()
                } label: {
                    Label("New card", systemImage: "doc.badge.plus")
                }
                .keyboardShortcut("n", modifiers: [.command])
                .help("New card (⌘N)")
                .accessibilityIdentifier("newCardButton")
            }
        }
        .frame(minWidth: 780, minHeight: 560)
        .confirmationDialog(
            "Discard unsaved changes?",
            isPresented: $form.showingDiscardWarning,
            titleVisibility: .visible
        ) {
            Button("Discard", role: .destructive) {
                controller.selectedCaseId = nil
                form.reset()
                form.isShowingForm = true
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("You have unsaved changes. Discard them and start a new card?")
        }
        .alert(
            "Notice",
            isPresented: Binding(
                get: { controller.errorAlert != nil },
                set: { if !$0 { controller.errorAlert = nil } }
            )
        ) {
            Button("OK", role: .cancel) { controller.errorAlert = nil }
        } message: {
            Text(controller.errorAlert ?? "")
        }
        .onChange(of: controller.lastError) { _, newValue in
            if let newValue {
                controller.errorAlert = newValue
            }
        }
    }

    private func startNewCard() {
        if form.hasUnsavedChanges {
            form.showingDiscardWarning = true
        } else {
            controller.selectedCaseId = nil
            form.reset()
            form.isShowingForm = true
        }
    }

    private func openSavedCase(_ caze: AutopsyCase) {
        form.reset()
        form.approvedCase = caze
        form.jokeSeed = caze.jokeSeed
        form.cardContent = controller.cardContent(for: caze)
    }
}

/// Approved card preview area with joke cycling, PNG export, and image-only copy.
private struct CardPreview: View {
    let content: CardContent
    @Binding var jokeSeed: Int
    @Binding var hideTabzzMark: Bool
    let statusBanner: String?
    let onNewJoke: () -> Void
    let onSavePNG: () -> Void
    let onCopyImage: () -> Void
    let onNewCard: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                CardView(content: content, hideTabzzMark: hideTabzzMark, showsUnredactedBanner: false)
                    .shadow(color: .black.opacity(0.08), radius: 8, y: 2)

                if let statusBanner {
                    Text(statusBanner)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Divider().background(.gray.opacity(0.35))

                HStack(spacing: 10) {
                    Button("Save PNG…") { onSavePNG() }
                        .buttonStyle(.borderedProminent)
                        .keyboardShortcut("s", modifiers: [.command])
                        .accessibilityIdentifier("savePNGButton")

                    Button("Copy Image") { onCopyImage() }
                        .keyboardShortcut("c", modifiers: [.command, .shift])
                        .help("Copy image only (⇧⌘C)")
                        .accessibilityIdentifier("copyImageButton")

                    Button("New joke") { onNewJoke() }
                        .keyboardShortcut("j", modifiers: [.command])
                        .help("New joke (⌘J)")
                        .accessibilityIdentifier("newJokeButton")

                    Button("New card") { onNewCard() }
                        .keyboardShortcut("n", modifiers: [.command, .shift])
                        .help("New card (⇧⌘N)")
                        .accessibilityIdentifier("newCardFromPreviewButton")

                    Spacer()
                    Toggle("Hide tabzz mark", isOn: $hideTabzzMark)
                        .toggleStyle(.switch)
                        .accessibilityIdentifier("hideTabzzToggle")

                    Text("Seed \(content.jokeSeed)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("cardSeedLabel")
                }
            }
            .padding(24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

struct DetailPlaceholder: View {
    var onNewCard: () -> Void = {}

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            Text("No autopsy card selected")
                .font(.headline)
                .foregroundStyle(.secondary)
            Text("Create a new card (⌘N) or select one from the sidebar.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button("New card") {
                onNewCard()
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityIdentifier("detailPlaceholder")
    }
}
