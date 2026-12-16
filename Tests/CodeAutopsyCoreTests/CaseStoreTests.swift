import Foundation
import Testing
@testable import CodeAutopsyCore

struct CaseStoreTests {
    @Test
    func storesAndLoadsCasesNewestFirst() async throws {
        let store = InMemoryCaseStore()
        let first = AutopsyCase(
            projectName: RedactedText("App One"),
            errorMessage: RedactedText("error one"),
            theFix: RedactedText("fix one"),
            timeSpentSeconds: 60,
            causeOfDeath: .syntax,
            jokeSeed: 1
        )
        let second = AutopsyCase(
            projectName: RedactedText("App Two"),
            errorMessage: RedactedText("error two"),
            theFix: RedactedText("fix two"),
            timeSpentSeconds: 120,
            causeOfDeath: .nullOrNil,
            jokeSeed: 2
        )
        try await store.append(first)
        try await store.append(second)

        let all = try await store.allCases()
        #expect(all.count == 2)
        #expect(all.first?.id == second.id) // newest first
        #expect(all.last?.id == first.id)
    }

    @Test
    func emptyStoreReturnsNoCases() async throws {
        let store = InMemoryCaseStore()
        #expect(try await store.allCases().isEmpty)
    }

    @Test
    func caseNotFoundThrows() async throws {
        let store = InMemoryCaseStore()
        let missing = UUID()
        do {
            _ = try await store.caseFor(id: missing)
            #expect(Bool(false), "expected StoreError.notFound")
        } catch let error as StoreError {
            #expect(error == .notFound(missing))
        } catch {
            #expect(Bool(false), "unexpected error type \(error)")
        }
    }

    @Test
    func replaceRequiresExistingCase() async throws {
        let store = InMemoryCaseStore()
        let caze = AutopsyCase(
            projectName: RedactedText("App"),
            errorMessage: RedactedText("err"),
            theFix: RedactedText("fix"),
            timeSpentSeconds: 0,
            causeOfDeath: .unknown
        )
        do {
            try await store.replace(caze)
            #expect(Bool(false), "expected StoreError.notFound")
        } catch let error as StoreError {
            #expect(error == .notFound(caze.id))
        } catch {
            #expect(Bool(false), "unexpected error type \(error)")
        }
    }

    @Test
    func searchMatchesMultipleWordsCaseAndDiacriticInsensitive() async throws {
        let store = InMemoryCaseStore()
        try await store.append(AutopsyCase(
            projectName: RedactedText("Café App"),
            errorMessage: RedactedText("fatal error: index out of range"),
            theFix: RedactedText("added bounds check"),
            timeSpentSeconds: 30,
            causeOfDeath: .indexOutOfRange,
            jokeSeed: 5
        ))
        #expect((try await store.search(query: "café index")).count == 1)
        #expect((try await store.search(query: "CAFÉ RANGE")).count == 1)
        #expect((try await store.search(query: "nonexistent")).count == 0)
    }

    @Test
    func timeSpentDisplayFormatsHoursAndMinutes() {
        let caze = AutopsyCase(
            projectName: RedactedText("App"),
            errorMessage: RedactedText("err"),
            theFix: RedactedText("fix"),
            timeSpentSeconds: 11110, // 3 h 5 m 10 s -> rounds to 3 h 5 m
            causeOfDeath: .unknown
        )
        #expect(caze.timeSpentDisplay == "3 hours 5 minutes")

        let oneMinute = AutopsyCase(
            projectName: RedactedText("App"),
            errorMessage: RedactedText("err"),
            theFix: RedactedText("fix"),
            timeSpentSeconds: 60,
            causeOfDeath: .unknown
        )
        #expect(oneMinute.timeSpentDisplay == "1 minute")

        let oneHour = AutopsyCase(
            projectName: RedactedText("App"),
            errorMessage: RedactedText("err"),
            theFix: RedactedText("fix"),
            timeSpentSeconds: 3600,
            causeOfDeath: .unknown
        )
        #expect(oneHour.timeSpentDisplay == "1 hour")
    }

    @Test
    func fileCaseStorePersistsRedactedCasesAndPreservesCorruptFile() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("CodeAutopsyTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let fileURL = dir.appendingPathComponent("Cards.json")
        let store1 = FileCaseStore(fileURL: fileURL)
        let saved = AutopsyCase(
            projectName: RedactedText("Persisted App"),
            errorMessage: RedactedText("Error in [PATH]"),
            theFix: RedactedText("Updated [TOKEN] check"),
            timeSpentSeconds: 900,
            causeOfDeath: .configuration,
            jokeSeed: 3
        )
        try await store1.append(saved)

        let store2 = FileCaseStore(fileURL: fileURL)
        let loaded = try await store2.allCases()
        #expect(loaded.count == 1)
        #expect(loaded.first?.id == saved.id)
        #expect((try await store2.search(query: "persisted")).count == 1)

        // Corrupt file should throw cannotOpen and never wipe existing bytes.
        let corruptURL = dir.appendingPathComponent("Corrupt.json")
        try Data("not valid json".utf8).write(to: corruptURL)
        let corruptStore = FileCaseStore(fileURL: corruptURL)
        do {
            _ = try await corruptStore.allCases()
            #expect(Bool(false), "expected StoreError.cannotOpen")
        } catch let error as StoreError {
            #expect(error == .cannotOpen(corruptURL))
        }
        #expect((try? Data(contentsOf: corruptURL)) == Data("not valid json".utf8))
    }
}
