import SwiftUI
import AppKit

/// A multiline plain-text editor with autocorrect, smart quotes, smart dashes
/// and auto-capitalization disabled — suitable for the error message field
/// where developers paste real stack traces and error text.
///
/// Uses NSTextView directly (AppKit) so text input behavior is fully controlled
/// on macOS 14. No text ever leaves this view; it is never logged.
struct PlainTextEditor: NSViewRepresentable {
    @Binding var text: String
    var font: NSFont = .monospacedSystemFont(ofSize: 13, weight: .regular)
    var textColor: NSColor = .labelColor
    var backgroundColor: NSColor = .textBackgroundColor

    func makeNSView(context: Context) -> NSTextView {
        let textView = NSTextView()
        textView.isEditable = true
        textView.isSelectable = true
        textView.isGrammarCheckingEnabled = false
        textView.isContinuousSpellCheckingEnabled = false
        textView.isAutomaticQuoteSubstitutionEnabled = false   // smart quotes off
        textView.isAutomaticDashSubstitutionEnabled = false    // smart dashes off
        textView.isAutomaticTextCompletionEnabled = false
        textView.isAutomaticSpellingCorrectionEnabled = false  // autocorrect off
        textView.smartInsertDeleteEnabled = false
        textView.allowsUndo = true
        textView.font = font
        textView.textColor = textColor
        textView.backgroundColor = backgroundColor
        textView.drawsBackground = true
        textView.delegate = context.coordinator
        textView.textContainer?.lineBreakMode = .byWordWrapping
        context.coordinator.textView = textView
        context.coordinator.update(text, from: textView)
        return textView
    }

    func updateNSView(_ textView: NSTextView, context: Context) {
        context.coordinator.update(text, from: textView)
        textView.font = font
        textView.textColor = textColor
        textView.backgroundColor = backgroundColor
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(text: $text)
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var text: Binding<String>
        weak var textView: NSTextView?
        /// Guards against reentrant updates between NSTextView and SwiftUI.
        var isUpdating = false

        init(text: Binding<String>) {
            self.text = text
        }

        func update(_ newValue: String, from textView: NSTextView) {
            guard !isUpdating else { return }
            if textView.string != newValue {
                isUpdating = true
                textView.string = newValue
                isUpdating = false
            }
        }

        func textDidChange(_ notification: Notification) {
            guard let textView, !isUpdating else { return }
            isUpdating = true
            text.wrappedValue = textView.string
            isUpdating = false
        }
    }
}
