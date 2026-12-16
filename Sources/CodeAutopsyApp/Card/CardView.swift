import SwiftUI
import CodeAutopsyCore

/// The autopsy card: fixed width of 600 points, height grows with content.
/// Built only from pure SwiftUI text and shapes so it renders identically in
/// light and dark mode, independent of the system appearance.
///
/// Until Phase 4 the preview is labeled "Not redacted yet" and offers no
/// export. Raw input is shown here but never saved or exported in this phase.
struct CardView: View {
    let content: CardContent
    /// Whether to hide the small "tabzz" footer mark. In-memory only; never
    /// written to UserDefaults (see privacy requirements).
    var hideTabzzMark: Bool
    var showsUnredactedBanner: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if showsUnredactedBanner {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                    Text("Not redacted yet")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.orange)
                    Spacer()
                    Text("Review before export")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(.orange.opacity(0.10))

                Divider().background(.gray.opacity(0.35))
            }

            VStack(alignment: .leading, spacing: 18) {
                Text(content.projectName)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(.black)
                    .accessibilityIdentifier("cardProjectName")

                causeOfDeathSection
                timeOfSufferingSection
                theFixSection
                dateSection
            }
            .padding(20)

            if !hideTabzzMark {
                tabzzFooter
            }
        }
        .frame(width: 600, alignment: .leading)
        .background(.white)
        .accessibilityIdentifier("cardView")
    }

    private var causeOfDeathSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Cause of death")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(content.causeOfDeathHeadline)
                .font(.body)
                .foregroundStyle(.black)
        }
    }

    private var timeOfSufferingSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Time of suffering")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            HStack(spacing: 8) {
                Text(content.timeOfSuffering)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.black)
                Text(content.timeQuip)
                    .font(.body.italic())
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var theFixSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("The fix")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(content.theFix)
                .font(.body)
                .foregroundStyle(.black)
        }
    }

    private var dateSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Date")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(content.date)
                .font(.body)
                .foregroundStyle(.black)
        }
    }

    private var tabzzFooter: some View {
        VStack(spacing: 0) {
            Divider().background(.gray.opacity(0.35))
            HStack {
                Spacer()
                Text("tabzz")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("tabzzFooterMark")
                Spacer()
            }
            .padding(.vertical, 8)
        }
    }
}
