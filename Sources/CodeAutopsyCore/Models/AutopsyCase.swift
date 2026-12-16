import Foundation

/// One autopsy case. Only redacted text is ever stored — originals are discarded
/// after the review screen approves the card (see CaseStore).
public struct AutopsyCase: Sendable, Equatable, Codable {
    public var id: UUID
    public var projectName: RedactedText
    public var errorMessage: RedactedText
    public var theFix: RedactedText
    public var timeSpentSeconds: TimeInterval
    public var causeOfDeath: BugCategory
    public var jokeSeed: Int
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        projectName: RedactedText,
        errorMessage: RedactedText,
        theFix: RedactedText,
        timeSpentSeconds: TimeInterval,
        causeOfDeath: BugCategory,
        jokeSeed: Int = 0,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.projectName = projectName
        self.errorMessage = errorMessage
        self.theFix = theFix
        self.timeSpentSeconds = timeSpentSeconds
        self.causeOfDeath = causeOfDeath
        self.jokeSeed = jokeSeed
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    public var timeSpentDisplay: String {
        let totalMinutes = Int((timeSpentSeconds / 60.0).rounded())
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60
        switch (hours, minutes) {
        case (0, 0): return "0 minutes"
        case (0, _): return "\(minutes) minute\(minutes == 1 ? "" : "s")"
        case (_, 0): return "\(hours) hour\(hours == 1 ? "" : "s")"
        default: return "\(hours) hour\(hours == 1 ? "" : "s") \(minutes) minute\(minutes == 1 ? "" : "s")"
        }
    }
}

extension AutopsyCase: Identifiable {}

/// Errors reported by the case store.
public enum StoreError: Sendable, Equatable, Error {
    case cannotOpen(URL)
    case notFound(UUID)
    case saveFailed(String)
}

/// Persistence for autopsy cases. Tests inject an in-memory store; production
/// uses SwiftData behind this same protocol (Phase 6).
public protocol CaseStore: AnyObject, Sendable {
    func append(_ caseValue: AutopsyCase) async throws
    func allCases() async throws -> [AutopsyCase]
    func caseFor(id: UUID) async throws -> AutopsyCase
    func replace(_ caseValue: AutopsyCase) async throws
    func remove(id: UUID) async throws
    func search(query: String) async throws -> [AutopsyCase]
}

/// In-memory implementation used by tests and fallback contexts.
public actor InMemoryCaseStore: CaseStore {
    private var cases: [UUID: AutopsyCase] = [:]
    private var sequenceById: [UUID: Int] = [:]
    private var nextSequence = 0

    public init() {}

    public func append(_ caseValue: AutopsyCase) async throws {
        nextSequence += 1
        cases[caseValue.id] = caseValue
        sequenceById[caseValue.id] = nextSequence
    }

    public func allCases() async throws -> [AutopsyCase] {
        cases.values.sorted { lhs, rhs in
            if lhs.updatedAt != rhs.updatedAt {
                return lhs.updatedAt > rhs.updatedAt
            }
            return (sequenceById[lhs.id] ?? 0) > (sequenceById[rhs.id] ?? 0)
        }
    }

    public func caseFor(id: UUID) async throws -> AutopsyCase {
        guard let found = cases[id] else { throw StoreError.notFound(id) }
        return found
    }

    public func replace(_ caseValue: AutopsyCase) async throws {
        guard cases[caseValue.id] != nil else { throw StoreError.notFound(caseValue.id) }
        nextSequence += 1
        cases[caseValue.id] = caseValue
        sequenceById[caseValue.id] = nextSequence
    }

    public func remove(id: UUID) async throws {
        cases[id] = nil
        sequenceById[id] = nil
    }

    public func search(query: String) async throws -> [AutopsyCase] {
        let terms = SearchTerms.parse(query)
        guard !terms.isEmpty else { return try await allCases() }
        return try await allCases().filter { caze in
            let haystack = "\(caze.projectName.redactedValue()) \(caze.causeOfDeath.displayName) \(caze.errorMessage.redactedValue()) \(caze.theFix.redactedValue())"
            return SearchTerms.matches(terms, in: haystack)
        }
    }
}

/// Local atomic JSON store for redacted autopsy cases only.
/// Original unredacted inputs never enter `AutopsyCase` or this file.
public actor FileCaseStore: CaseStore {
    private let fileURL: URL
    private var cases: [AutopsyCase] = []
    private var loaded = false

    public init(fileURL: URL = FileCaseStore.defaultStoreURL()) {
        self.fileURL = fileURL
    }

    public static func defaultStoreURL() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent("CodeAutopsy", isDirectory: true)
            .appendingPathComponent("Cards.json")
    }

    private func ensureLoaded() throws {
        guard !loaded else { return }
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            cases = []
            loaded = true
            return
        }
        let data: Data
        do {
            data = try Data(contentsOf: fileURL)
        } catch {
            throw StoreError.cannotOpen(fileURL)
        }
        guard !data.isEmpty else {
            cases = []
            loaded = true
            return
        }
        do {
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            cases = try decoder.decode([AutopsyCase].self, from: data)
            loaded = true
        } catch {
            throw StoreError.cannotOpen(fileURL)
        }
    }

    private func persist() throws {
        let dir = fileURL.deletingLastPathComponent()
        do {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(cases)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            throw StoreError.saveFailed(error.localizedDescription)
        }
    }

    public func append(_ caseValue: AutopsyCase) async throws {
        try ensureLoaded()
        cases.removeAll { $0.id == caseValue.id }
        cases.insert(caseValue, at: 0)
        try persist()
    }

    public func allCases() async throws -> [AutopsyCase] {
        try ensureLoaded()
        return cases.enumerated().sorted { lhs, rhs in
            if lhs.element.updatedAt != rhs.element.updatedAt {
                return lhs.element.updatedAt > rhs.element.updatedAt
            }
            return lhs.offset < rhs.offset
        }.map(\.element)
    }

    public func caseFor(id: UUID) async throws -> AutopsyCase {
        try ensureLoaded()
        guard let found = cases.first(where: { $0.id == id }) else {
            throw StoreError.notFound(id)
        }
        return found
    }

    public func replace(_ caseValue: AutopsyCase) async throws {
        try ensureLoaded()
        guard let idx = cases.firstIndex(where: { $0.id == caseValue.id }) else {
            throw StoreError.notFound(caseValue.id)
        }
        cases[idx] = caseValue
        try persist()
    }

    public func remove(id: UUID) async throws {
        try ensureLoaded()
        cases.removeAll { $0.id == id }
        try persist()
    }

    public func search(query: String) async throws -> [AutopsyCase] {
        try ensureLoaded()
        let terms = SearchTerms.parse(query)
        guard !terms.isEmpty else { return try await allCases() }
        return try await allCases().filter { caze in
            let haystack = "\(caze.projectName.redactedValue()) \(caze.causeOfDeath.displayName) \(caze.errorMessage.redactedValue()) \(caze.theFix.redactedValue())"
            return SearchTerms.matches(terms, in: haystack)
        }
    }
}
