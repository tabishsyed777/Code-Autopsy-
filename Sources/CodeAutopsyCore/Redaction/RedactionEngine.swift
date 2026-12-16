import Foundation

/// Scans text for secrets and produces `RedactionFinding`s, then merges
/// overlapping and adjacent ranges.
///
/// All scanning is local and deterministic. No text is logged, printed, or
/// returned through any diagnostic channel — callers must treat findings and
/// redacted output as field content.
public enum RedactionEngine {
    /// Scan a single field and return merged findings, all starting hidden.
    public static func scan(_ text: String, field: String) -> [RedactionFinding] {
        let detectors: [(SecretType, (String) -> [Range<String.Index>])] = [
            (.privateKey, detectPrivateKeyBlock),
            (.jwt, detectJWT),
            (.awsAccessKey, detectAWSAccessKeyID),
            (.awsSecretKey, detectAWSSSecretKeyAssignment),
            (.githubToken, detectGitHubToken),
            (.openAIKey, detectOpenAIKey),
            (.anthropicKey, detectAnthropicKey),
            (.stripeKey, detectStripeKey),
            (.googleAPIKey, detectGoogleAPIKey),
            (.slackToken, detectSlackToken),
            (.bearerToken, detectBearerToken),
            (.basicAuth, detectBasicAuth),
            (.passwordInURL, detectPasswordInURL),
            (.passwordAssignment, detectCredentialAssignment),
            (.email, detectEmail),
            (.filePath, detectFilePath),
            (.ipAddress, detectIPAddress),
            (.possibleSecret, detectPossibleSecret),
        ]

        var raw: [(range: Range<String.Index>, type: SecretType, label: String, priority: Int)] = []
        for (priority, entry) in detectors.enumerated() {
            let (type, detect) = entry
            for range in detect(text) {
                raw.append((range, type, type.label, priority))
            }
        }

        return merge(raw, field: field)
    }

    /// Returns a safe, secret-free preview description for the review UI.
    public static func maskedPreview(for finding: RedactionFinding, in text: String) -> FindingPreview {
        let count = text.distance(from: finding.range.lowerBound, to: finding.range.upperBound)
        return FindingPreview(
            type: finding.type,
            field: finding.field,
            maskedPreview: "\(finding.label) · \(count) chars",
            isHidden: finding.isHidden
        )
    }

    // MARK: - Detectors

    /// Whole private key block, including BEGIN/END headers.
    private static func detectPrivateKeyBlock(_ text: String) -> [Range<String.Index>] {
        allRanges(of: #"(?s)-----BEGIN [A-Z ]*PRIVATE KEY-----.*?-----END [A-Z ]*PRIVATE KEY-----"#, in: text)
    }

    /// AWS access key ID: AKIA followed by 16 uppercase alphanumerics.
    private static func detectAWSAccessKeyID(_ text: String) -> [Range<String.Index>] {
        allRanges(of: #"AKIA[0-9A-Z]{16}"#, in: text)
    }

    /// AWS secret access key value in an assignment.
    private static func detectAWSSSecretKeyAssignment(_ text: String) -> [Range<String.Index>] {
        allRanges(of: #"(?i)aws[_ ]?secret[_ ]?access[_ ]?key["'\s]*[:=]["'\s]*[0-9a-zA-Z/+]{40}"#, in: text)
    }

    /// GitHub tokens: ghp_/gho_/ghu_/ghs_/ghr_ and github_pat_.
    private static func detectGitHubToken(_ text: String) -> [Range<String.Index>] {
        allRanges(of: #"gh[opuhrs]_[0-9A-Za-z]{36}|github_pat_[0-9A-Za-z0-9_]{20,}"#, in: text)
    }

    /// OpenAI keys: sk-... (20+ chars).
    private static func detectOpenAIKey(_ text: String) -> [Range<String.Index>] {
        allRanges(of: #"sk-[0-9A-Za-z]{20,}"#, in: text)
    }

    /// Anthropic keys: sk-ant-....
    private static func detectAnthropicKey(_ text: String) -> [Range<String.Index>] {
        allRanges(of: #"sk-ant-[0-9A-Za-z\-]{20,}"#, in: text)
    }

    /// Stripe keys: sk_live_/sk_test_....
    private static func detectStripeKey(_ text: String) -> [Range<String.Index>] {
        allRanges(of: #"sk_(?:live|test)_[0-9A-Za-z]{24,}"#, in: text)
    }

    /// Google API keys: AIza....
    private static func detectGoogleAPIKey(_ text: String) -> [Range<String.Index>] {
        allRanges(of: #"AIza[0-9A-Za-z\-_]{35}"#, in: text)
    }

    /// Slack tokens: xoxb-/xoxp-/xoxa-/xoxr-.....
    private static func detectSlackToken(_ text: String) -> [Range<String.Index>] {
        allRanges(of: #"xox[baprs]-[0-9A-Za-z\-]+"#, in: text)
    }

    /// JWT: three base64url segments.
    private static func detectJWT(_ text: String) -> [Range<String.Index>] {
        allRanges(of: #"eyJ[a-zA-Z0-9_-]{5,}\.[a-zA-Z0-9_-]{5,}\.[a-zA-Z0-9_-]{5,}"#, in: text)
    }

    /// Bearer token value.
    private static func detectBearerToken(_ text: String) -> [Range<String.Index>] {
        allRanges(of: #"(?i)Bearer\s+[0-9A-Za-z._\-+/=]+"#, in: text)
    }

    /// Basic auth value.
    private static func detectBasicAuth(_ text: String) -> [Range<String.Index>] {
        allRanges(of: #"(?i)Basic\s+[0-9A-Za-z+/=]+"#, in: text)
    }

    /// `user:password@` credentials inside a URL.
    private static func detectPasswordInURL(_ text: String) -> [Range<String.Index>] {
        allRanges(of: #"://[^:@]+:[^@]+@"#, in: text)
    }

    /// Assignments to credential-ish names: password, secret, token, api_key,
    /// apikey, private_key — in code, JSON, YAML and .env styles.
    private static func detectCredentialAssignment(_ text: String) -> [Range<String.Index>] {
        var ranges: [Range<String.Index>] = []
        // name = value
        let assignPatterns = [
            "(?i)password\\s*=\\S+",
            "(?i)secret\\s*=\\S+",
            "(?i)token\\s*=\\S+",
            "(?i)api_key\\s*=\\S+",
            "(?i)apikey\\s*=\\S+",
            "(?i)private_key\\s*=\\S+",
            "(?i)access_token\\s*=\\S+",
            "(?i)refresh_token\\s*=\\S+",
            // name : value (optional spaces before/after colon, requires a non-whitespace value)
            "(?i)password\\s*:\\s*\\S+",
            "(?i)secret\\s*:\\s*\\S+",
            "(?i)token\\s*:\\s*\\S+",
            "(?i)api_key\\s*:\\s*\\S+",
            "(?i)apikey\\s*:\\s*\\S+",
            "(?i)private_key\\s*:\\s*\\S+",
            "(?i)access_token\\s*:\\s*\\S+",
            "(?i)refresh_token\\s*:\\s*\\S+",
            // JSON / YAML style: "name":"value" or 'name':'value'
            "(?i)\"password\"\\s*:\\s*\"[^\"]+\"",
            "(?i)'password'\\s*:\\s*'[^']+'",
            // value preceded by name and = inside JSON: {\"password\":\"hunter2\"}
            "(?i)\\\"password\\\":\\\"[^\\\"]*\\\"",
        ]
        for pattern in assignPatterns {
            ranges.append(contentsOf: allRanges(of: pattern, in: text))
        }
        return ranges
    }

    /// Email addresses.
    private static func detectEmail(_ text: String) -> [Range<String.Index>] {
        // Limit local part to 64 chars practical maximum; anchors prevent backtracking
        allRanges(of: #"(?i)[A-Z0-9._%+-]{1,64}@[A-Z0-9.-]+\.[A-Z]{2,}"#, in: text)
    }

    /// File paths: /Users, /home, /var, ~/, file://, Windows drive and UNC.
    private static func detectFilePath(_ text: String) -> [Range<String.Index>] {
        allRanges(of: #"(?:/Users|/home|/var|~|file://)[a-zA-Z0-9._/-]+"#, in: text)
    }

    /// IPv4 addresses, not part of a longer dotted version-like sequence.
    private static func detectIPAddress(_ text: String) -> [Range<String.Index>] {
        allRanges(
            of: #"(?<![0-9.])(?:(?:25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\.){3}(?:25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)(?![0-9.])"#,
            in: text
        )
    }

    /// Long high-entropy strings flagged as "possible secret".
    private static func detectPossibleSecret(_ text: String) -> [Range<String.Index>] {
        var ranges: [Range<String.Index>] = []
        let tokenRegex = try? NSRegularExpression(pattern: #"[0-9A-Za-z+/=_-]{32,}"#, options: [])
        let nsText = text as NSString
        guard let tokenRegex else { return ranges }
        let matches = tokenRegex.matches(in: nsText as String, range: NSRange(location: 0, length: nsText.length))
        let graphemeMap = graphemeMap(for: text)
        for match in matches where match.numberOfRanges == 1 {
            let nsRange = match.range(at: 0)
            let token = nsText.substring(with: nsRange)
            if entropy(of: token) > 4.2 {
                if let range = rangeFromNSRange(nsRange, in: text, graphemeMap: graphemeMap) {
                    ranges.append(range)
                }
            }
        }
        return ranges
    }

    // MARK: - Regex matching (fresh regex each time)

    /// All non-overlapping matches of a regex pattern in `text`, returned as
    /// `Range<String.Index>` (grapheme-safe).
    private static func allRanges(of pattern: String, in text: String) -> [Range<String.Index>] {
        let regex: NSRegularExpression = {
            try! NSRegularExpression(pattern: pattern, options: [])
        }()
        let nsText = text as NSString
        let matches = regex.matches(in: nsText as String, range: NSRange(location: 0, length: nsText.length))
        let graphemeMap = graphemeMap(for: text)
        return matches.compactMap { match in
            guard match.numberOfRanges == 1,
                  let range = rangeFromNSRange(match.range(at: 0), in: text, graphemeMap: graphemeMap)
            else { return nil }
            return range
        }
    }

    // MARK: - Helpers

    /// Maps each UTF-16 unit index to the index of the extended grapheme
    /// cluster containing it, enabling correct NSRange <-> String.Index conversion.
    private static func graphemeMap(for text: String) -> [Int] {
        var map: [Int] = []
        map.reserveCapacity(text.utf16.count)
        var g = 0
        for ch in text {
            let utf16Len = String(ch).utf16.count
            for _ in 0..<utf16Len { map.append(g) }
            g += 1
        }
        return map
    }

    /// Converts an `NSRange` (UTF-16 units) to a `Range<String.Index>`.
    private static func rangeFromNSRange(
        _ nsRange: NSRange,
        in text: String,
        graphemeMap: [Int]
    ) -> Range<String.Index>? {
        guard nsRange.location != NSNotFound,
              nsRange.location < graphemeMap.count,
              nsRange.length > 0,
              nsRange.location + nsRange.length - 1 < graphemeMap.count
        else { return nil }
        let startG = graphemeMap[nsRange.location]
        let endG = graphemeMap[nsRange.location + nsRange.length - 1] + 1
        return text.index(text.startIndex, offsetBy: startG)..<text.index(text.startIndex, offsetBy: endG)
    }

    /// Shannon entropy (bits per character) of `text`.
    private static func entropy(of text: String) -> Double {
        guard !text.isEmpty else { return 0 }
        var counts: [Character: Int] = [:]
        for ch in text { counts[ch, default: 0] += 1 }
        let len = Double(text.count)
        let sum = counts.values.reduce(0) { acc, count in
            let p = Double(count) / len
            return acc + p * log2(p)
        }
        return -sum
    }

    /// Merge overlapping and adjacent ranges. When ranges from different
    /// detectors overlap, the union is kept and labeled by the
    /// highest-priority (lowest index) detector. All merged findings start hidden.
    private static func merge(
        _ raw: [(range: Range<String.Index>, type: SecretType, label: String, priority: Int)],
        field: String
    ) -> [RedactionFinding] {
        let sorted = raw.sorted { lhs, rhs in
            if lhs.range.lowerBound != rhs.range.lowerBound {
                return lhs.range.lowerBound < rhs.range.lowerBound
            }
            if lhs.priority != rhs.priority {
                return lhs.priority < rhs.priority
            }
            return lhs.range.upperBound > rhs.range.upperBound
        }
        var findings: [RedactionFinding] = []
        var current: (range: Range<String.Index>, type: SecretType, label: String, priority: Int)?

        for item in sorted {
            if let cur = current,
               cur.range.upperBound >= item.range.lowerBound   // overlapping or adjacent
            {
                let chosen = item.priority < cur.priority ? item : cur
                let mergedUpper = Swift.max(cur.range.upperBound, item.range.upperBound)
                current = (
                    range: cur.range.lowerBound..<mergedUpper,
                    type: chosen.type,
                    label: chosen.label,
                    priority: chosen.priority
                )
            } else {
                if let cur = current {
                    findings.append(make(cur, field: field))
                }
                current = item
            }
        }
        if let cur = current {
            findings.append(make(cur, field: field))
        }
        return findings
    }

    private static func make(
        _ item: (range: Range<String.Index>, type: SecretType, label: String, priority: Int),
        field: String
    ) -> RedactionFinding {
        RedactionFinding(type: item.type, range: item.range, field: field, source: .automatic, isHidden: true)
    }
}

/// Redacts a string given its findings: every hidden finding's range is
/// replaced by its label. Hidden ranges are replaced before any truncation,
/// so truncation can never split a secret and hide it from detection.
public enum Redactor {
    public static func redact(_ text: String, findings: [RedactionFinding]) -> String {
        let hidden = findings.filter { $0.isHidden }
        return redactHidden(text, hidden: hidden)
    }

    private static func redactHidden(_ text: String, hidden: [RedactionFinding]) -> String {
        let sorted = hidden.sorted { $0.range.lowerBound < $1.range.lowerBound }
        var result = ""
        var cursor = text.startIndex
        for finding in sorted {
            let start = Swift.max(cursor, Swift.min(finding.range.lowerBound, text.endIndex))
            let end = Swift.max(start, Swift.min(finding.range.upperBound, text.endIndex))
            guard start < end else { continue }
            result.append(contentsOf: text[cursor..<start])
            result.append(finding.label)
            cursor = end
        }
        result.append(contentsOf: text[cursor..<text.endIndex])
        return result
    }
}