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

---

## Architecture & Repository Map

```mermaid
flowchart TD
    root["Code-Autopsy-"]
    root --> n0[".build/ (2842 files): Project file"]
    root --> n1["Sources/ (19 files): Swift package source files"]
    root --> n2["Tests/ (5 files): Swift package tests"]
    root --> n3["CodeAutopsy.xcodeproj/ (3 files): Project file"]
    root --> n4["CodeAutopsyApp/ (1 files): Project file"]
    root --> n5["CodeAutopsy.entitlements: Project file"]
```

## Project Overview

| Attribute | Details |
| --- | --- |
| **Repository** | `Code-Autopsy-` |
| **Status** | Active repository |
| **Files (tracked scope)** | 2877 |
| **Primary Languages** | Swift (27) |
| **Tests** | Included |
| **CI / Workflows** | Not configured |
| **License** | Present (`LICENSE`) |

## Repository Structure

| Path | Type | Files | Purpose |
| --- | --- | ---: | --- |
| `.build/` | Directory | 2842 | Project directory |
| `CodeAutopsy.xcodeproj/` | Directory | 3 | Project directory |
| `CodeAutopsyApp/` | Directory | 1 | Project directory |
| `Sources/` | Directory | 19 | Swift package source files |
| `Tests/` | Directory | 5 | Swift package tests |
| `.gitignore` | File | 1 | Git ignore rules |
| `CodeAutopsy.entitlements` | File | 1 | Project file |
| `LICENSE` | File | 1 | License terms |
| `Package.swift` | File | 1 | Project file |
| `PROGRESS.md` | File | 1 | Documentation |
| `README.md` | File | 1 | Project documentation |
| `TESTING.md` | File | 1 | Documentation |

## Quick Reference Commands

| Task | Command |
| --- | --- |
| **Build Swift package** | `swift build` |
| **Run Swift tests** | `swift test` |
