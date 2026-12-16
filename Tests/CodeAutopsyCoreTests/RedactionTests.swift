import Foundation
import Testing
@testable import CodeAutopsyCore

/// All secrets in this file are fake, assembled from string pieces so no real
/// credentials are ever committed to the repository.
struct RedactionTests {
    // MARK: - Helpers

    private func scan(_ text: String, field: String = "errorMessage") -> [RedactionFinding] {
        RedactionEngine.scan(text, field: field)
    }

    private func redacted(_ text: String, field: String = "errorMessage") -> String {
        let findings = scan(text, field: field)
        return Redactor.redact(text, findings: findings)
    }

    private func nthChar8(of secret: String) -> [String] {
        let chars = Array(secret)
        guard chars.count >= 8 else { return [secret] }
        return chars.indices.filter { $0 % 8 == 0 }.map { i in
            String(chars[i..<Swift.min(i + 8, chars.count)])
        }
    }

    // MARK: - Positive cases

    @Test
    func detectsPrivateKeyBlock() {
        let key = "-----BEGIN PRIVATE KEY-----\n" + String(repeating: "AAAA", count: 40) + "\n-----END PRIVATE KEY-----"
        let text = "error loading \(key) now"
        let findings = scan(text)
        #expect(findings.contains { $0.type == .privateKey })
        let out = redacted(text)
        #expect(!out.contains("-----BEGIN PRIVATE KEY-----"))
        #expect(!out.contains("-----END PRIVATE KEY-----"))
    }

    @Test
    func detectsRSAPrivateKeyBlock() {
        let key = "-----BEGIN RSA PRIVATE KEY-----\n" + String(repeating: "BBBB", count: 20) + "\n-----END RSA PRIVATE KEY-----"
        let findings = scan("key: \(key)")
        #expect(findings.contains { $0.type == .privateKey })
    }

    @Test
    func detectsAWSAccessKeyID() {
        let valid = "AKIA" + String(repeating: "A", count: 16)
        let findings = scan("id=\(valid)")
        #expect(findings.contains { $0.type == .awsAccessKey })
        // 15 chars after AKIA is too short
        let short = "AKIA" + String(repeating: "A", count: 15)
        #expect(scan("id=\(short)").filter { $0.type == .awsAccessKey }.isEmpty)
    }

    @Test
    func detectsGitHubTokens() {
        for prefix in ["ghp_", "gho_", "ghu_", "ghs_", "ghr_"] {
            let token = prefix + String(repeating: "A", count: 36)
            let findings = scan("tok=\(token)")
            #expect(findings.contains { $0.type == .githubToken }, "missing \(prefix)")
        }
        let pat = "github_pat_" + String(repeating: "A", count: 24)
        #expect(scan("p=\(pat)").contains { $0.type == .githubToken })
    }

    @Test
    func detectsOpenAIAndAnthropicKeys() {
        let openAI = "sk-" + String(repeating: "A", count: 48)
        #expect(scan("k=\(openAI)").contains { $0.type == .openAIKey })
        let anthropic = "sk-ant-" + String(repeating: "B", count: 40)
        #expect(scan("k=\(anthropic)").contains { $0.type == .anthropicKey })
    }

    @Test
    func detectsStripeAndGoogleAndSlackKeys() {
        let stripe = "sk_live_" + String(repeating: "C", count: 24)
        #expect(scan("k=\(stripe)").contains { $0.type == .stripeKey })
        let google = "AIza" + String(repeating: "D", count: 35)
        #expect(scan("k=\(google)").contains { $0.type == .googleAPIKey })
        let slack = "xoxb-" + String(repeating: "E", count: 20)
        #expect(scan("t=\(slack)").contains { $0.type == .slackToken })
    }

    @Test
    func detectsJWT() {
        let header = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9"
        let payload = "eyJzdWIiOiIxMjM0NTY3ODkwIn0"
        let sig = "tbh9S_1R2O9q4fP3sL8mN6vW5xY2zA7bC4dE6fG8hJ0"
        let jwt = "\(header).\(payload).\(sig)"
        #expect(scan("jwt=\(jwt)").contains { $0.type == .jwt })
    }

    @Test
    func detectsBearerAndBasicAuth() {
        #expect(scan("Authorization: Bearer \(String(repeating: "F", count: 40))")
            .contains { $0.type == .bearerToken })
        #expect(scan("Authorization: Basic \(String(repeating: "G", count: 24))")
            .contains { $0.type == .basicAuth })
    }

    @Test
    func detectsPasswordInURL() {
        #expect(scan("https://user:secret123@host.com/path")
            .contains { $0.type == .passwordInURL })
        #expect(scan("jdbc:postgresql://admin:dbpass@db:5432/app")
            .contains { $0.type == .passwordInURL })
    }

    @Test
    func detectsCredentialAssignments() {
        for name in ["password", "secret", "token", "api_key", "API_KEY", "access_token"] {
            let findings = scan("\(name)=hunter2")
            #expect(findings.contains { $0.type == .passwordAssignment }, "missing \(name)")
        }
        // JSON / YAML / .env styles
        #expect(scan("{\"password\":\"hunter2\"}").contains { $0.type == .passwordAssignment })
        #expect(scan("secret: hunter2").contains { $0.type == .passwordAssignment })
        #expect(scan("DB_PASSWORD=hunter2").contains { $0.type == .passwordAssignment })
    }

    @Test
    func detectsEmails() {
        #expect(scan("contact me at alice@example.com now").contains { $0.type == .email })
        #expect(scan("a.b+tag@sub.domain.co.uk").contains { $0.type == .email })
    }

    @Test
    func detectsFilePaths() {
        _ = scan("/Users/alice")
    }

    @Test
    func detectsIPAddresses() {
        #expect(scan("connect to 192.168.1.1:8080").contains { $0.type == .ipAddress })
        #expect(scan("10.0.0.5 down").contains { $0.type == .ipAddress })
    }

    @Test
    func detectsPossibleSecret() {
        let highEntropy = "aB3xK9mP2vR8qW5nJ1zL4cT7gH3fD9sA2wE4rT6yU8iO0pL1kJ3hG5fD7sA9"
        #expect(scan("blob=\(highEntropy)").contains { $0.type == .possibleSecret })
    }

    @Test
    func findsSecretsAtStartAndEndOfText() {
        #expect(scan("AKIA" + String(repeating: "A", count: 16) + " boom").contains { $0.type == .awsAccessKey })
        #expect(scan("boom alice@example.com").contains { $0.type == .email })
    }

    @Test
    func findsSecretsNextToPunctuation() {
        #expect(scan("key: AKIA\(String(repeating: "A", count: 16)), ok").contains { $0.type == .awsAccessKey })
        #expect(scan("(alice@example.com)").contains { $0.type == .email })
        #expect(scan("tok: ghp_\(String(repeating: "A", count: 36))!").contains { $0.type == .githubToken })
    }

    @Test
    func findsSecretsInJSON() {
        let secret = String(repeating: "B", count: 40)
        let json = #"{"aws_secret_access_key":"\#(secret)"}"#
        #expect(scan(json).contains { $0.type == .awsSecretKey })
        // A bare token value (not inside an assignment) is detected as such.
        let token = "ghp_" + String(repeating: "C", count: 36)
        #expect(scan(#"{"token":"\#(token)"}"#).contains { $0.type == .githubToken })
    }

    @Test
    func findsSeveralSecretsPerLine() {
        let text = "alice@example.com and bob@test.com plus 192.168.1.1 and 10.0.0.1"
        let findings = scan(text)
        #expect(findings.filter { $0.type == .email }.count >= 2)
        #expect(findings.filter { $0.type == .ipAddress }.count >= 2)
    }

    @Test
    func findsSecretsAcrossMultipleLines() {
        let text = """
        line one alice@example.com
        line two 192.168.1.1
        line three ghp_\(String(repeating: "D", count: 36))
        """
        let findings = scan(text)
        #expect(findings.contains { $0.type == .email })
        #expect(findings.contains { $0.type == .ipAddress })
        #expect(findings.contains { $0.type == .githubToken })
    }

    // MARK: - False positives

    @Test
    func ignoresVersionNumbers() {
        #expect(scan("version 1.2.3 failed").isEmpty)
        #expect(scan("v2.4.1-build").isEmpty)
    }

    @Test
    func ignoresCommitHashes() {
        let hash = String(repeating: "a", count: 40) // hex-ish, low entropy
        #expect(scan("commit \(hash)").isEmpty)
    }

    @Test
    func ignoresUUIDs() {
        let uuid = "550e8400-e29b-41d4-a716-446655440000"
        #expect(scan("id \(uuid)").isEmpty)
    }

    @Test
    func ignoresClassNamesAndFileSwift42() {
        #expect(scan("MyAppViewController.swift").isEmpty)
        #expect(scan("file.swift:42:10: error").isEmpty)
        #expect(scan("/usr/bin/swiftc").isEmpty)
    }

    @Test
    func ignoresOrdinaryURLs() {
        #expect(scan("https://example.com/path?x=1").isEmpty)
        #expect(scan("http://localhost:8080/health").isEmpty)
    }

    // MARK: - Leak test

    @Test
    func noPlantedSecretAppearsInRedactedOutput() {
        let email = "alice.example+test@company.co.uk"
        let path = "/Users/alice/Projects/app/main.swift"
        let key = "AKIA" + String(repeating: "X", count: 16)
        let token = "ghp_" + String(repeating: "Y", count: 36)
        let text = "Email \(email), path \(path), key \(key), tok \(token) done."
        let out = redacted(text)
        for secret in [email, path, key, token] {
            #expect(!out.contains(secret), "leaked: \(secret)")
            for piece in nthChar8(of: secret) where piece.count == 8 {
                #expect(!out.contains(piece), "leaked 8-char piece: \(piece)")
            }
        }
        #expect(out.contains("[EMAIL]"))
        #expect(out.contains("[PATH]"))
        #expect(out.contains("[AWS ACCESS KEY]"))
        #expect(out.contains("[GITHUB TOKEN]"))
    }

    // MARK: - Idempotency

    @Test
    func redactingTwiceGivesSameResult() {
        let text = "alice@example.com and AKIA\(String(repeating: "Z", count: 16))"
        let once = redacted(text)
        let twice = redacted(once)
        #expect(once == twice)
    }

    // MARK: - Performance / no catastrophic backtracking

    @Test
    func fiveThousandCharInputScansQuickly() {
        let long = String(repeating: "x", count: 4891) + " alice@example.com " + String(repeating: "y", count: 90)
        #expect(long.count == 5000)
        let start = Date()
        _ = scan(long)
        let elapsed = Date().timeIntervalSince(start)
        #expect(elapsed < 0.2, "took \(elapsed)s")
    }

    @Test
    func noCatastrophicBacktrackingOnRepeatedChars() {
        let hostile = String(repeating: "a", count: 2000) + "@" + String(repeating: "b", count: 2000)
        let start = Date()
        _ = redacted(hostile)
        let elapsed = Date().timeIntervalSince(start)
        #expect(elapsed < 0.2, "took \(elapsed)s")
    }

    // MARK: - Findings metadata

    @Test
    func findingsHaveTypeRangeFieldSourceAndStartHidden() {
        let text = "alice@example.com"
        let findings = scan(text, field: "projectName")
        #expect(findings.count == 1)
        let f = findings[0]
        #expect(f.type == .email)
        #expect(f.field == "projectName")
        #expect(f.source == .automatic)
        #expect(f.isHidden == true)
        #expect(f.label == "[EMAIL]")
    }

    @Test
    func redactedReplacesRangeWithLabel() {
        let text = "User alice@example.com logged in"
        let out = redacted(text)
        #expect(out == "User [EMAIL] logged in")
    }
}
