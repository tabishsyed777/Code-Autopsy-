import Foundation

/// Local bug categories used to pick the "Cause of death" headline template.
public enum BugCategory: String, Sendable, Codable, CaseIterable, Identifiable {
    case nullOrNil = "null-or-nil"
    case indexOutOfRange = "index-out-of-range"
    case syntax = "syntax"
    case typeMismatch = "type-mismatch"
    case timeoutOrNetwork = "timeout-or-network"
    case permission = "permission"
    case dependency = "dependency"
    case configuration = "configuration"
    case unknown = "unknown"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .nullOrNil: return "Null or nil"
        case .indexOutOfRange: return "Index out of range"
        case .syntax: return "Syntax"
        case .typeMismatch: return "Type mismatch"
        case .timeoutOrNetwork: return "Timeout or network"
        case .permission: return "Permission"
        case .dependency: return "Dependency"
        case .configuration: return "Configuration"
        case .unknown: return "Unknown"
        }
    }
}

/// Classifies an error message into a bug category using only local heuristics.
/// Deterministic: same input always yields the same category.
public enum BugClassifier {
    public static func classify(_ errorMessage: String) -> BugCategory {
        let lowered = errorMessage.lowercased()

        if containsAny(lowered, ["nil", "null", "unexpectedly found nil", "force unwrapped", "implicitly unwrapped"]) {
            return .nullOrNil
        }
        if containsAny(lowered, ["index out of range", "outofrange", "out of bounds", "index", "subscript", "array index"]) {
            return .indexOutOfRange
        }
        // typeMismatch before syntax so "cannot convert ... to expected 'X'" is
        // typed as a mismatch rather than a syntax error.
        if containsAny(lowered, ["type mismatch", "cannot convert", "expected type", "is not convertible", "mismatched type"]) {
            return .typeMismatch
        }
        if containsAny(lowered, ["syntax error", "unexpected token", "cannot parse", "expected '", "expected \"", "'] expected", "missing }", "missing )"]) {
            return .syntax
        }
        if containsAny(lowered, ["timeout", "timed out", "network", "connection refused", "unreachable", "dns", "ssl", "tls", "socket"]) {
            return .timeoutOrNetwork
        }
        if containsAny(lowered, ["permission", "denied", "not authorized", "forbidden", "entitlement", "sandbox"]) {
            return .permission
        }
        if containsAny(lowered, ["module not found", "no such module", "dependency", "package", "carthage", "cocoapods", "pod install", "build failed"]) {
            return .dependency
        }
        if containsAny(lowered, ["config", "plist", "environment variable", "missing key", "default value"]) {
            return .configuration
        }
        return .unknown
    }

    private static func containsAny(_ haystack: String, _ needles: [String]) -> Bool {
        needles.contains { haystack.contains($0) }
    }
}
