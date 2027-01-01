import Testing

@testable import TakaThere

/**
 * feed lines until the parser completes events
 *
 * @param lines raw lines, without line breaks
 *
 * @returns events
 */
private func parse(_ lines: [String]) -> [ServerEvent] {
    var parser = EventParser()

    return lines.compactMap { parser.feed($0) }
}

@Suite struct EventParserTests {
    @Test func readsNamedEvents() {
        let events = parse(["retry: 3000", "", "event: snapshot", "data: {\"a\":1}", "", "event: status", "data:{}", ""])

        #expect(events == [ServerEvent(name: "snapshot", data: "{\"a\":1}"), ServerEvent(name: "status", data: "{}")])
    }

    @Test func skipsHeartbeats() {
        #expect(parse([": ping", "", ": ping", ""]).isEmpty)
    }

    @Test func joinsDataLinesAndDefaultsTheName() {
        #expect(parse(["data: one", "data: two", ""]) == [ServerEvent(name: "message", data: "one\ntwo")])
    }

    @Test func keepsColonsInsideData() {
        #expect(parse(["event: settings", "data: {\"durations\":\"short\"}", ""]).first?.data == "{\"durations\":\"short\"}")
    }
}
