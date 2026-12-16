import SwiftUI
import CodeAutopsyCore

struct SidebarView: View {
    var cases: [AutopsyCase]
    @Binding var selectedCaseId: UUID?
    @Binding var searchQuery: String
    @Binding var pendingDeleteId: UUID?
    var onSelect: (AutopsyCase) -> Void
    var onDelete: (UUID) -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("Search cards…", text: $searchQuery)
                    .textFieldStyle(.plain)
                    .accessibilityIdentifier("sidebarSearchField")
                if !searchQuery.isEmpty {
                    Button {
                        searchQuery = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(8)
            .background(Color.secondary.opacity(0.10), in: RoundedRectangle(cornerRadius: 8))
            .padding([.horizontal, .top], 10)
            .padding(.bottom, 6)

            List(selection: $selectedCaseId) {
                if cases.isEmpty {
                    Text(searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                         ? "No cards yet" : "No cards match \"\(searchQuery)\"")
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("emptySidebar")
                } else {
                    ForEach(cases) { caze in
                        Button {
                            selectedCaseId = caze.id
                            onSelect(caze)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(caze.projectName.redactedValue().isEmpty
                                     ? "(untitled)" : caze.projectName.redactedValue())
                                    .font(.subheadline.weight(.medium))
                                    .lineLimit(1)
                                Text("\(caze.causeOfDeath.displayName) · \(caze.updatedAt.formatted(date: .abbreviated, time: .shortened))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                            .accessibilityIdentifier("sidebarCard_\(caze.id.uuidString)")
                        }
                        .buttonStyle(.plain)
                        .tag(caze.id)
                        .contextMenu {
                            Button("Delete Card", role: .destructive) {
                                pendingDeleteId = caze.id
                            }
                        }
                    }
                    .onDelete { indexSet in
                        if let first = indexSet.first {
                            pendingDeleteId = cases[first].id
                        }
                    }
                }
            }
            .listStyle(.sidebar)
            .accessibilityIdentifier("sidebar")
        }
        .confirmationDialog(
            "Delete autopsy card?",
            isPresented: Binding(
                get: { pendingDeleteId != nil },
                set: { if !$0 { pendingDeleteId = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let id = pendingDeleteId {
                    onDelete(id)
                    pendingDeleteId = nil
                }
            }
            Button("Cancel", role: .cancel) {
                pendingDeleteId = nil
            }
        } message: {
            Text("This removes the saved redacted card from disk.")
        }
    }
}
