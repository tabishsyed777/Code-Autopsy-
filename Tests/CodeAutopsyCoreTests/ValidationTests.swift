import Foundation
import Testing
@testable import CodeAutopsyCore

struct ValidationTests {
    // MARK: - Project name (limit 60)

    @Test
    func projectNameFiftyNineCharactersIsValid() {
        let input = String(repeating: "a", count: FormLimits.maxProjectName - 1)
        #expect(FormValidator.validateProjectName(input) == .valid)
    }

    @Test
    func projectNameSixtyCharactersIsValid() {
        let input = String(repeating: "a", count: FormLimits.maxProjectName)
        #expect(FormValidator.validateProjectName(input) == .valid)
    }

    @Test
    func projectNameSixtyOneCharactersIsInvalid() {
        let input = String(repeating: "a", count: FormLimits.maxProjectName + 1)
        if case let .invalid(message) = FormValidator.validateProjectName(input) {
            #expect(message.contains("60"))
        } else {
            #expect(Bool(false), "expected invalid")
        }
    }

    @Test
    func projectNameEmptyIsInvalid() {
        if case .invalid = FormValidator.validateProjectName("") {
            // expected
        } else {
            #expect(Bool(false), "expected invalid")
        }
    }

    @Test
    func projectNameWhitespaceOnlyIsInvalid() {
        if case .invalid = FormValidator.validateProjectName("   \t\n") {
            // expected
        } else {
            #expect(Bool(false), "expected invalid")
        }
    }

    @Test
    func projectNameTrimsSurroundingWhitespaceBeforeCheckingLength() {
        // 61 'a's with surrounding spaces: trims to 61 -> still over limit
        let over = " " + String(repeating: "a", count: FormLimits.maxProjectName + 1) + " "
        if case .invalid = FormValidator.validateProjectName(over) {
            // expected
        } else {
            #expect(Bool(false), "expected invalid")
        }

        // 59 'a's padded with spaces to look longer: trims to 59 -> valid
        let padded = "  " + String(repeating: "a", count: FormLimits.maxProjectName - 1) + "  "
        #expect(FormValidator.validateProjectName(padded) == .valid)
    }

    // MARK: - Error message (limit 5,000)

    @Test
    func errorMessageFourThousandNineHundredNinetyNineIsValid() {
        let input = String(repeating: "x", count: FormLimits.maxErrorMessage - 1)
        #expect(FormValidator.validateErrorMessage(input) == .valid)
    }

    @Test
    func errorMessageFiveThousandIsValid() {
        let input = String(repeating: "x", count: FormLimits.maxErrorMessage)
        #expect(FormValidator.validateErrorMessage(input) == .valid)
    }

    @Test
    func errorMessageFiveThousandOneIsInvalid() {
        let input = String(repeating: "x", count: FormLimits.maxErrorMessage + 1)
        if case .invalid = FormValidator.validateErrorMessage(input) {
            // expected
        } else {
            #expect(Bool(false), "expected invalid")
        }
    }

    @Test
    func errorMessageWhitespaceOnlyIsInvalid() {
        if case .invalid = FormValidator.validateErrorMessage(" \n ") {
            // expected
        } else {
            #expect(Bool(false), "expected invalid")
        }
    }

    // MARK: - The fix (limit 2,000)

    @Test
    func theFixOneThousandNineHundredNinetyNineIsValid() {
        let input = String(repeating: "f", count: FormLimits.maxTheFix - 1)
        #expect(FormValidator.validateTheFix(input) == .valid)
    }

    @Test
    func theFixTwoThousandIsValid() {
        let input = String(repeating: "f", count: FormLimits.maxTheFix)
        #expect(FormValidator.validateTheFix(input) == .valid)
    }

    @Test
    func theFixTwoThousandOneIsInvalid() {
        let input = String(repeating: "f", count: FormLimits.maxTheFix + 1)
        if case .invalid = FormValidator.validateTheFix(input) {
            // expected
        } else {
            #expect(Bool(false), "expected invalid")
        }
    }

    @Test
    func theFixWhitespaceOnlyIsInvalid() {
        if case .invalid = FormValidator.validateTheFix("  ") {
            // expected
        } else {
            #expect(Bool(false), "expected invalid")
        }
    }

    // MARK: - Time spent

    @Test
    func timeSpentZeroMinutesIsInvalid() {
        if case .invalid = FormValidator.validateTimeSpent(hours: 0, minutes: 0) {
            // expected
        } else {
            #expect(Bool(false), "expected invalid")
        }
    }

    @Test
    func timeSpentOneMinuteIsValid() {
        #expect(FormValidator.validateTimeSpent(hours: 0, minutes: 1) == .valid)
    }

    @Test
    func timeSpentOneHourIsValid() {
        #expect(FormValidator.validateTimeSpent(hours: 1, minutes: 0) == .valid)
    }

    @Test
    func timeSpentMaxHoursIsValid() {
        #expect(FormValidator.validateTimeSpent(hours: FormLimits.maxHours, minutes: 0) == .valid)
    }

    @Test
    func timeSpentMaxHoursPlusOneMinuteIsInvalid() {
        if case .invalid = FormValidator.validateTimeSpent(hours: FormLimits.maxHours, minutes: 1) {
            // expected
        } else {
            #expect(Bool(false), "expected invalid")
        }
    }

    @Test
    func timeSpentMinutesOverLimitIsInvalid() {
        if case .invalid = FormValidator.validateTimeSpent(hours: 0, minutes: FormLimits.maxMinutes + 1) {
            // expected
        } else {
            #expect(Bool(false), "expected invalid")
        }
    }

    @Test
    func timeSpentNegativeHoursIsInvalid() {
        if case .invalid = FormValidator.validateTimeSpent(hours: -1, minutes: 0) {
            // expected
        } else {
            #expect(Bool(false), "expected invalid")
        }
    }

    @Test
    func timeSpentHoursOverLimitIsInvalid() {
        if case .invalid = FormValidator.validateTimeSpent(hours: FormLimits.maxHours + 1, minutes: 0) {
            // expected
        } else {
            #expect(Bool(false), "expected invalid")
        }
    }

    // MARK: - Emoji and right-to-left text count by grapheme cluster

    @Test
    func emojiCountsAsOneCharacter() {
        let emoji = "😀🚀🔥" // 3 grapheme clusters
        #expect(emoji.count == 3)
        #expect(FormValidator.validateProjectName(emoji) == .valid)
    }

    @Test
    func rightToLeftTextIsValid() {
        let rtl = "שלום עולם"
        #expect(FormValidator.validateProjectName(rtl) == .valid)
        #expect(FormValidator.validateErrorMessage(rtl) == .valid)
    }

    @Test
    func longEmojiStringAtLimitIsValid() {
        // 60 emoji = 60 grapheme clusters -> valid
        let input = String(repeating: "😀", count: FormLimits.maxProjectName)
        #expect(input.count == FormLimits.maxProjectName)
        #expect(FormValidator.validateProjectName(input) == .valid)
    }

    // MARK: - ValidationResult equatable

    @Test
    func validationResultEquatable() {
        #expect(ValidationResult.valid == ValidationResult.valid)
        #expect(ValidationResult.invalid(message: "a") == ValidationResult.invalid(message: "a"))
        #expect(ValidationResult.invalid(message: "a") != ValidationResult.invalid(message: "b"))
    }
}
