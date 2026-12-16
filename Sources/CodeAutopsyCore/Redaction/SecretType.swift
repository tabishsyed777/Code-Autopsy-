import Foundation

/// The kind of secret a finding represents. Used for the redaction label and
/// the finding list. Never logged.
public enum SecretType: String, Sendable, Codable, CaseIterable {
    case privateKey = "private-key"
    case awsAccessKey = "aws-access-key"
    case awsSecretKey = "aws-secret-key"
    case githubToken = "github-token"
    case openAIKey = "openai-key"
    case anthropicKey = "anthropic-key"
    case stripeKey = "stripe-key"
    case googleAPIKey = "google-api-key"
    case slackToken = "slack-token"
    case jwt = "jwt"
    case bearerToken = "bearer-token"
    case basicAuth = "basic-auth"
    case passwordInURL = "password-in-url"
    case passwordAssignment = "password-assignment"
    case email = "email"
    case filePath = "file-path"
    case ipAddress = "ip-address"
    case possibleSecret = "possible-secret"
    case customText = "custom-text"

    /// The display label substituted for the secret in the redacted output.
    public var label: String {
        switch self {
        case .privateKey: return "[PRIVATE KEY]"
        case .awsAccessKey: return "[AWS ACCESS KEY]"
        case .awsSecretKey: return "[AWS SECRET KEY]"
        case .githubToken: return "[GITHUB TOKEN]"
        case .openAIKey, .anthropicKey, .stripeKey, .googleAPIKey, .slackToken:
            return "[API KEY]"
        case .jwt: return "[TOKEN]"
        case .bearerToken: return "[BEARER TOKEN]"
        case .basicAuth: return "[AUTH]"
        case .passwordInURL, .passwordAssignment: return "[PASSWORD]"
        case .email: return "[EMAIL]"
        case .filePath: return "[PATH]"
        case .ipAddress: return "[IP ADDRESS]"
        case .possibleSecret: return "[POSSIBLE SECRET]"
        case .customText: return "[TEXT]"
        }
    }
}

/// Where a finding was detected.
public enum FindingSource: String, Sendable, Codable, CaseIterable {
    case automatic
    case manual
}

/// One redaction finding. Ranges are expressed as `Range<String.Index>` so
/// emoji and other multi-unit characters are handled correctly without any
/// UTF-16 / grapheme conversion.
public struct RedactionFinding: Sendable, Equatable {
    public var type: SecretType
    public var range: Range<String.Index>
    public var field: String
    public var source: FindingSource
    /// When true the secret is hidden (replaced by `label`) in the redacted
    /// output. All findings start hidden.
    public var isHidden: Bool
    public var label: String { type.label }

    public init(
        type: SecretType,
        range: Range<String.Index>,
        field: String,
        source: FindingSource,
        isHidden: Bool = true
    ) {
        self.type = type
        self.range = range
        self.field = field
        self.source = source
        self.isHidden = isHidden
    }
}

/// A masked preview of a finding for the review list. Never contains the
/// actual secret value.
public struct FindingPreview: Sendable, Equatable {
    public var type: SecretType
    public var field: String
    public var maskedPreview: String   // e.g. "[EMAIL] ·…"
    public var isHidden: Bool
}
