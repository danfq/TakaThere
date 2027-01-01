import Testing

@testable import TakaThere

@Suite struct FormatTests {
    @Test func formatsLikeTheDashboard() {
        #expect(Format.duration(0) == "0m")
        #expect(Format.duration(30) == "<1m")
        #expect(Format.duration(125) == "2m")
        #expect(Format.duration(3 * 3600 + 12 * 60 + 40) == "3h 12m")
    }

    @Test func formatsDecimalHours() {
        #expect(Format.duration(100, decimal: true) == "<0.1h")
        #expect(Format.duration(3600 * 2, decimal: true) == "2h")
        #expect(Format.duration(3600 * 3.2, decimal: true) == "3.2h")
    }

    @Test func comparesPeriods() {
        #expect(Format.change(120, 100) == "+20%")
        #expect(Format.change(50, 100) == "-50%")
        #expect(Format.change(50, 0) == nil)
        #expect(Format.change(50, nil) == nil)
    }
}
