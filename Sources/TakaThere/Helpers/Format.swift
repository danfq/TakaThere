import Foundation

/**
 * formatting that matches the takaweb dashboard
 */
enum Format {
    private static let minute = 60.0
    private static let hour = 3600.0

    /**
     * format seconds like takatime does
     *
     * @param seconds duration
     * @param decimal decimal hours instead, e.g. 3.2h
     *
     * @returns e.g. 3h 12m
     */
    static func duration(_ seconds: Double, decimal: Bool = false) -> String {
        if decimal {
            if seconds > 0 && seconds < hour / 10 { return "<0.1h" }

            let hours = (seconds / hour * 10).rounded() / 10

            return hours == hours.rounded() ? "\(Int(hours))h" : String(format: "%.1fh", hours)
        }

        if seconds > 0 && seconds < minute { return "<1m" }

        let hours = Int(seconds / hour)
        let minutes = Int(seconds.truncatingRemainder(dividingBy: hour) / minute)

        return hours > 0 ? "\(hours)h \(minutes)m" : "\(minutes)m"
    }

    /**
     * change against the previous period
     *
     * @param current this period's seconds
     * @param previous previous period's seconds
     *
     * @returns e.g. +12%, nil when there is nothing to compare to
     */
    static func change(_ current: Double, _ previous: Double?) -> String? {
        guard let previous, previous > 0 else { return nil }

        let percent = Int(((current - previous) / previous * 100).rounded())

        return percent >= 0 ? "+\(percent)%" : "\(percent)%"
    }
}
