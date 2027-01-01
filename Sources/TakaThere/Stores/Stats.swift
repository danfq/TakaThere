import AppKit
import Foundation
import Observation

/**
 * live stats from takaweb, kept up to date over its event stream
 */
@MainActor
@Observable
final class Stats {
    /**
     * where the connection stands
     */
    enum State: Equatable {
        case unconfigured
        case connecting
        case live
        case unauthorized
        case offline(String)
    }

    /**
     * a log ending this recently counts as coding now, same as the dashboard
     */
    static let liveWindow: TimeInterval = 3 * 60

    /**
     * wait before reconnecting, doubled after every failed try up to the longest
     */
    private static let retry: Double = 3
    private static let longestRetry: Double = 30

    private static let urlKey = "url"

    private(set) var snapshot: Snapshot?
    private(set) var settings = Settings()
    private(set) var state: State = .unconfigured
    private(set) var now = Date()

    private(set) var url: String = UserDefaults.standard.string(forKey: urlKey) ?? ""

    @ObservationIgnored private var task: Task<Void, Never>?
    // failed tries in a row, drives the backoff
    @ObservationIgnored private var failures = 0
    @ObservationIgnored private var clock: Timer?
    @ObservationIgnored private let decoder = JSONDecoder()

    init() {
        // keeps the live dot honest between snapshots
        clock = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.now = Date() }
        }

        // a sleeping mac drops the connection without noticing, start over right away
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.connect() }
        }

        connect()
    }

    #if SCREENSHOTS
    /**
     * a live looking store that never connects, for just screenshots
     *
     * @param snapshot stats to show
     */
    init(preview snapshot: Snapshot) {
        self.snapshot = snapshot
        state = .live
    }
    #endif

    /**
     * whether the latest log is recent enough to count as coding now
     */
    var isLive: Bool {
        guard let latest = snapshot?.latest else { return false }

        return now.timeIntervalSince1970 - latest.end / 1000 < Self.liveWindow
    }

    /**
     * the dashboard's address, nil while not set up
     */
    var dashboard: URL? {
        URL(string: url).flatMap { $0.scheme == nil ? nil : $0 }
    }

    /**
     * format seconds following the dashboard's duration setting
     *
     * @param seconds duration
     *
     * @returns e.g. 3h 12m or 3.2h
     */
    func duration(_ seconds: Double) -> String {
        Format.duration(seconds, decimal: settings.durations == "decimal")
    }

    /**
     * save a new address and token, then reconnect
     *
     * @param url takaweb address
     * @param token read token, empty keeps the stored one
     */
    func configure(url: String, token: String) {
        self.url = url.trimmingCharacters(in: .whitespacesAndNewlines).trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        UserDefaults.standard.set(self.url, forKey: Self.urlKey)

        let token = token.trimmingCharacters(in: .whitespacesAndNewlines)
        if !token.isEmpty { Keychain.setToken(token) }

        snapshot = nil
        // a new address or token starts clean, old problems no longer apply
        state = .connecting
        failures = 0
        connect()
    }

    /**
     * open the stream, closing any previous one
     */
    func connect() {
        task?.cancel()

        guard let base = dashboard, let token = Keychain.token(),
            var components = URLComponents(url: base.appendingPathComponent("api/stream"), resolvingAgainstBaseURL: false)
        else {
            state = .unconfigured
            return
        }

        // a retry keeps showing the last problem, so the popover does not jump on every try
        if state == .unconfigured || state == .unauthorized { state = .connecting }

        // days start where this mac is
        components.queryItems = [URLQueryItem(name: "tz", value: TimeZone.current.identifier)]

        var request = URLRequest(url: components.url!)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
        // heartbeats come every 15s, so silence this long means the connection is gone
        request.timeoutInterval = 45

        task = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }

                if await !self.listen(request) { return }

                try? await Task.sleep(for: .seconds(self.delay))
            }
        }
    }

    /**
     * follow the stream until it ends
     *
     * @param request stream request
     *
     * @returns whether to reconnect
     */
    private func listen(_ request: URLRequest) async -> Bool {
        do {
            for try await event in EventStream.events(request) {
                handle(event)
            }

            // a live stream that ends, say on a server restart, reconnects quietly first
            if state != .live { fail("Connection closed") }
        } catch StreamError.status(401) {
            // a revoked or wrong token never starts working on its own
            state = .unauthorized
            return false
        } catch StreamError.status(let status) {
            fail(Self.describe(status))
        } catch is CancellationError {
            return false
        } catch {
            if Task.isCancelled { return false }
            fail(error.localizedDescription)
        }

        return true
    }

    /**
     * how long to wait before the next try
     */
    private var delay: Double {
        // a dropped live stream comes back right away, failures back off
        failures == 0 ? 1 : min(Self.retry * pow(2, Double(failures - 1)), Self.longestRetry)
    }

    /**
     * note a failed try
     *
     * @param reason what went wrong
     */
    private func fail(_ reason: String) {
        failures += 1
        state = .offline(reason)
    }

    /**
     * a status code in words
     *
     * @param status http status
     *
     * @returns reason
     */
    private static func describe(_ status: Int) -> String {
        switch status {
        case 404: "No TakaWeb stream at this address"
        case 429: "Too many connections, waiting"
        case 500...599: "TakaWeb is unavailable right now"
        default: "TakaWeb answered \(status)"
        }
    }

    /**
     * apply one event from the stream
     *
     * @param event server event
     */
    private func handle(_ event: ServerEvent) {
        let data = Data(event.data.utf8)

        switch event.name {
        case "snapshot":
            if let snapshot = try? decoder.decode(Snapshot.self, from: data) {
                self.snapshot = snapshot
                now = Date()
            }
            // status has the final say, a snapshot only proves the stream is up
            if state == .connecting { state = .live }
            failures = 0
        case "settings":
            if let settings = try? decoder.decode(Settings.self, from: data) { self.settings = settings }
        case "status":
            let status = try? decoder.decode(ServerStatus.self, from: data)

            switch status?.state {
            case "ready", nil:
                state = .live
                failures = 0
            case "connecting": state = .connecting
            case "unsupported": state = .offline("MongoDB has to run as a replica set")
            case "unconfigured": state = .offline("TakaWeb has no MongoDB set up")
            default: state = .offline(status?.message ?? "TakaWeb cannot reach MongoDB")
            }
        default:
            break
        }
    }
}
