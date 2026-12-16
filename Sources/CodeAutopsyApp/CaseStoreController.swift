import SwiftUI
import CodeAutopsyCore

/// Observable wrapper around the case store so SwiftUI can drive the sidebar,
/// search, and saved-card preview.
@MainActor
final class CaseStoreController: ObservableObject {
    private let store: CaseStore
    @Published private(set) var cases: [AutopsyCase] = []
    @Published var searchQuery: String = "" {
        didSet {
            Task { await refreshSearch() }
        }
    }
    @Published var selectedCaseId: UUID?
    @Published var pendingDeleteId: UUID?
    @Published var errorAlert: String?
    @Published private(set) var lastError: String?

    init(store: CaseStore) {
        self.store = store
    }

    var selectedCase: AutopsyCase? {
        guard let selectedCaseId else { return nil }
        return cases.first { $0.id == selectedCaseId }
    }

    func load() async {
        await refreshSearch()
    }

    func refreshSearch() async {
        do {
            lastError = nil
            cases = try await store.search(query: searchQuery)
        } catch {
            lastError = error.localizedDescription
        }
    }

    func append(_ caseValue: AutopsyCase) async {
        do {
            lastError = nil
            try await store.append(caseValue)
            selectedCaseId = caseValue.id
            await refreshSearch()
        } catch {
            lastError = error.localizedDescription
        }
    }

    func replace(_ caseValue: AutopsyCase) async {
        do {
            lastError = nil
            try await store.replace(caseValue)
            await refreshSearch()
        } catch {
            lastError = error.localizedDescription
        }
    }

    func remove(id: UUID) async {
        do {
            lastError = nil
            try await store.remove(id: id)
            if selectedCaseId == id {
                selectedCaseId = nil
            }
            await refreshSearch()
        } catch {
            lastError = error.localizedDescription
        }
    }

    func cardContent(for caze: AutopsyCase) -> CardContent {
        CardGenerator.generate(
            projectName: caze.projectName.redactedValue(),
            errorMessage: caze.errorMessage.redactedValue(),
            theFix: caze.theFix.redactedValue(),
            timeSpentSeconds: caze.timeSpentSeconds,
            category: caze.causeOfDeath,
            seed: caze.jokeSeed,
            date: caze.createdAt
        )
    }
}
