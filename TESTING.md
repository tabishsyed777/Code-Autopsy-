# Code Autopsy — Manual Testing

Numbered steps with expected results. Mark each "run" or "not run" as you go.

## Phase 0: Setup
1. Open `CodeAutopsy.xcodeproj` in Xcode.
2. Select scheme `CodeAutopsy`, destination "My Mac".
3. Press ⌘R. Expected: main window opens showing an empty sidebar and a detail placeholder area; no crashes or console errors.
4. Press ⌘U (or run `swift test` in Terminal). Expected: all smoke tests pass — one per target.
5. Build in Xcode, then inspect the built app's entitlements:
   `codesign -d --entitlements - <path>/CodeAutopsy.app`
   Expected: contains `com.apple.security.app-sandbox` and
   `com.apple.security.files.user-selected.read-write`; contains no
   `com.apple.security.network.client` or `com.apple.security.network.server`.
   **Not run on this machine — Xcode is not installed (see PROGRESS.md).**

## Phase 1: Form
1. ⌘N → new empty card; focus lands on project name field.
2. Tab through: project name → error message → the fix → hours → minutes.
   Expected: focus moves in that order; ⇧⇥ reverses.
3. Leave all fields blank → "Required" errors appear inline; character counts show 0/limit.
4. Paste a 200-line stack trace into the error field → accepted in full, count shown, no silent truncation.
5. Type over 5,000 chars in error field → inline "over limit" warning, text not cut off.
6. Time spent: 0 minutes → validation error; 999 h 59 m → accepted.
7. Enter unsaved text, then ⌘N → discard warning appears; confirming clears input, cancelling keeps it.
8. Resize window to minimum size → all fields remain reachable.

## Phase 2: Card and humor
1. Fill the form → preview titled "Not redacted yet" shows card with project name, Cause of death, Time of suffering, The fix, date, "tabzz" footer.
2. "New joke" → card text changes; reopen the same saved card → same joke returns (deterministic seed).
3. Try each category: nil/null, index out of range, syntax, type mismatch, timeout/network, permission, dependency, configuration, unknown → a headline appears for each.
4. Duration quips: 1 minute, 45 minutes, 1 hour, 3 hours 10 minutes → natural formatting + scaled quip.
5. Long unbroken strings / many lines → nothing overflows the 600 pt card; excerpts end with visible "…".
6. Read every joke: light, self-aware, jokes about the bug not the person; no profanity, no death/self-harm jokes.

## Phase 3: Redaction engine
See CodeAutopsyCoreTests for the automated table. Manual: paste an email, a private key block, an AWS key, a GitHub token, a connection string with a password, an IP address, and a quoted path with spaces → each is detected and labeled before preview is possible.

## Phase 4: Review and manual hiding
1. Review screen shows each field with findings highlighted and a list (type + masked preview). All findings start hidden.
2. Toggle a finding off → preview updates; toggle back on → returns.
3. Reveal a detected key → second confirmation required.
4. Select text, press ⇧⌘H → selection hidden as [TEXT]; "hide every matching occurrence" hides all.
5. Undo/redo (⌘Z/⇧⌘Z) reverts/reapplies toggles and hides.
6. Approve ("I've reviewed this") → export/copy/save enabled. Edit any field → approval cancelled, controls disabled again, rescan triggered.
7. Screen states plainly: automatic detection can miss things.

## Phase 5: PNG and clipboard
1. "Save PNG…" → default name `code-autopsy-<redacted-project>-<yyyy-MM-dd>.png`; save panel cancels silently.
2. Saved PNG opens in Preview; zoom 400% → card legible, 1200 px wide at 2×, long cards not clipped.
3. "Copy image" (⇧⌘C) → paste into Preview/Notes/Slack/Messages pastes an image, never text; pasteboard holds no string.
4. PNG metadata contains no input text or user name.
5. Try saving to a folder without write permission → failure message shown.

## Phase 6: History and search
1. Quit and reopen → cards persist, newest first; sidebar shows project, cause of death, date.
2. Search project/cause/error/fix, multiple words, case- and diacritic-insensitive → all words must match.
3. Open / re-export / duplicate / delete (with confirmation); cancel keeps the card.
4. Reopened card needs re-approval before export.
5. Empty states: no cards; no search results.
6. Store cannot be opened → error shown, file kept, never wiped automatically.

## Phase 7: Polish and final audit
1. First-run note on privacy appears once.
2. App icon shows; menu commands work; VoiceOver labels present; light/dark mode works for the app window.
3. Full end-to-end flow with Wi-Fi off works identically.
4. All tests pass 3 consecutive runs.
