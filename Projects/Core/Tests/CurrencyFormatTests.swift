import Testing
@testable import Core

struct CurrencyFormatTests {
    @Test func signedWonFormatted_addsSign() {
        #expect(0.signedWonFormatted == "0원")
        #expect(1_000.signedWonFormatted.hasPrefix("+"))
        #expect((-1_000).signedWonFormatted.hasPrefix("-"))
    }

    @Test func compactFormatted_usesKoreanUnits() {
        #expect(800.compactFormatted == "800")
        #expect(5_000.compactFormatted == "5천")
        #expect(12_000.compactFormatted == "1.2만")
        #expect(1_250_000.compactFormatted == "125만")
    }

    @Test func calendarFormatted_truncatesByPRDRules() {
        #expect(1.calendarFormatted == "1")
        #expect(1_400.calendarFormatted == "1,400")
        #expect(9_999.calendarFormatted == "9,999")
        #expect(10_000.calendarFormatted == "1만")
        #expect(10_500.calendarFormatted == "1만")
        #expect(12_800.calendarFormatted == "1.2만")
        #expect(99_999.calendarFormatted == "9.9만")
        #expect(100_000.calendarFormatted == "10만")
        #expect(120_000.calendarFormatted == "12만")
        #expect(1_500_000.calendarFormatted == "150만")
        #expect(99_999_999.calendarFormatted == "9,999만")
        #expect(100_000_000.calendarFormatted == "1억")
        #expect(105_000_000.calendarFormatted == "1억")
        #expect(128_000_000.calendarFormatted == "1.2억")
        #expect(15_000_000_000.calendarFormatted == "150억")
        #expect((-12_800).calendarFormatted == "1.2만")
    }
}
