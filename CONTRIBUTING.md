# Contributing to Code Autopsy

Keep core logic and SwiftUI changes easy to review independently. Use a fictional bug when sharing screenshots of an autopsy card.

## Reproduce the change

Use macOS 14 or later and Xcode. Run the core package tests from the repository root.

```sh
swift test
```

## What to include in a pull request

For interface changes, open CodeAutopsy.xcodeproj, select the CodeAutopsy scheme on My Mac and run the tests with Command-U. Cite the relevant steps in [TESTING.md](TESTING.md) and attach the exported card if rendering changed.

Start from a new branch off `main`. Keep the change focused and include a regression case for any bug fix. Describe what you ran and which checks you skipped. Use synthetic examples and remove credentials, local paths and customer data from logs before sharing them.
