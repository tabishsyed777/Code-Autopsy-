# Code Autopsy

Turn a solved bug into a light, funny, shareable "autopsy card" — a native macOS app built with Swift and SwiftUI.

## Privacy by design (fixed requirements)

- **No network:** no accounts, no network calls, no analytics, no cloud sync, no AI APIs. The app sandbox entitlement has no incoming or outgoing network access.
- **Local only:** redaction, classification, joke generation, and search all run on-device.
- **Redacted-only storage:** only redacted text, time spent, joke seed, and dates are ever saved. Originals are never written to disk, logs, crash messages, temp files, or UserDefaults.
- **Clipboard safety:** "Copy image" places only image data on the pasteboard, never text.
- **PNG hygiene:** exported PNGs carry no metadata containing input text or the user name.

## Build & run

1. Install the latest stable Xcode on macOS 14 or later.
2. Open `CodeAutopsy.xcodeproj` in Xcode.
3. Choose the `CodeAutopsy` scheme and "My Mac", then press ⌘R to run.
4. Press ⌘U to run tests (or `swift test` from Terminal for the `CodeAutopsyCore` package).

## Project layout

- `Sources/CodeAutopsyCore/` — models, redaction engine, card/humor generation, search, persistence protocol (no UI imports).
- `Sources/CodeAutopsyApp/` — SwiftUI views, persistence wiring, export, clipboard.
- `Tests/CodeAutopsyCoreTests/` — Swift Testing unit tests for the core package.
- `Tests/CodeAutopsyUITests/` — XCTest end-to-end UI tests.
- `CodeAutopsy.entitlements` — app sandbox + user-selected file read/write only; no network entitlements.
- `TESTING.md` — numbered manual test steps with expected results.
- `PROGRESS.md` — current phase, decisions, open issues.

## Phases

0. Setup (package, app target, UI test target, sandbox, empty window)
1. Form (models, validation, focus order, New card)
2. Card and humor (classifier, templates, seeded generator, card view)
3. Redaction engine (detectors, entropy, range merging, redactor)
4. Review and manual hiding (findings, toggles, undo, approval, redacted preview)
5. PNG and clipboard (renderer, save panel, clipboard, filename cleaning)
6. History and search (SwiftData store, sidebar, search, open/duplicate/delete)
7. Polish and final audit (icon, menu commands, VoiceOver, audit)

Known limitations of redaction are listed in README.md under "Redaction limitations" once Phase 3 is complete.
