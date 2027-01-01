import Foundation

/**
 * ranges the breakdowns can show
 */
enum Span: String, CaseIterable, Identifiable {
    case today = "Today"
    case week = "Week"
    case month = "Month"

    var id: String { rawValue }

    /**
     * this span's period in a snapshot
     *
     * @param ranges snapshot ranges
     *
     * @returns period
     */
    func period(in ranges: Ranges) -> Period {
        switch self {
        case .today: ranges.today
        case .week: ranges.week
        case .month: ranges.month
        }
    }
}
