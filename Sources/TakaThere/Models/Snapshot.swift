import Foundation

/**
 * the parts of a takaweb snapshot the menu bar shows, the rest is ignored
 */
struct Snapshot: Decodable, Sendable {
    let empty: Bool
    let latest: Latest?
    let summary: Summary
    let ranges: Ranges
}

/**
 * the most recent log, drives the live dot
 */
struct Latest: Decodable, Sendable {
    let project: String
    let language: String
    let editor: String
    let branch: String
    // epoch ms
    let end: Double
}

/**
 * headline numbers, in seconds
 */
struct Summary: Decodable, Sendable {
    let today: Double
    let yesterday: Double
    let average: Double
    let streak: Int
    let bestStreak: Int
    let allTime: Double
}

/**
 * ranges the menu bar cares about
 */
struct Ranges: Decodable, Sendable {
    let today: Period
    let week: Period
    let month: Period
}

/**
 * totals and breakdowns for one range
 */
struct Period: Decodable, Sendable {
    let activity: Activity
    let breakdown: Breakdown
}

/**
 * coded time in a range, and in the one right before it
 */
struct Activity: Decodable, Sendable {
    let total: Double
    let previous: Double?
}

/**
 * time split by what it was spent on
 */
struct Breakdown: Decodable, Sendable {
    let project: [Item]
    let language: [Item]
}

/**
 * a named share of coded time
 */
struct Item: Decodable, Sendable, Identifiable {
    let name: String
    let seconds: Double
    let share: Double

    var id: String { name }
}

/**
 * whether takaweb can reach its data
 */
struct ServerStatus: Decodable, Sendable {
    let state: String
    let message: String?
}

/**
 * takaweb display settings the menu bar follows
 */
struct Settings: Decodable, Sendable {
    var durations: String = "short"
    var hideNames: Bool = false

    init() {}

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        durations = (try? container.decode(String.self, forKey: .durations)) ?? "short"
        hideNames = (try? container.decode(Bool.self, forKey: .hideNames)) ?? false
    }

    private enum CodingKeys: String, CodingKey {
        case durations
        case hideNames
    }
}
