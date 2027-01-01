import Foundation

/**
 * one server-sent event
 */
struct ServerEvent: Sendable, Equatable {
    let name: String
    let data: String
}

/**
 * why a stream could not open
 */
enum StreamError: Error {
    case status(Int)
}

/**
 * turns server-sent event lines into events, following the html spec closely enough for takaweb
 */
struct EventParser {
    private var name = ""
    private var data: [String] = []

    /**
     * feed one line, without its line break
     *
     * @param line raw line
     *
     * @returns the event a blank line completes, if any
     */
    mutating func feed(_ line: String) -> ServerEvent? {
        if line.isEmpty {
            defer {
                name = ""
                data = []
            }

            return data.isEmpty ? nil : ServerEvent(name: name.isEmpty ? "message" : name, data: data.joined(separator: "\n"))
        }

        // comments, such as heartbeats
        if line.hasPrefix(":") { return nil }

        let field: Substring
        var value: Substring

        if let colon = line.firstIndex(of: ":") {
            field = line[..<colon]
            value = line[line.index(after: colon)...]
            if value.hasPrefix(" ") { value = value.dropFirst() }
        } else {
            field = Substring(line)
            value = ""
        }

        switch field {
        case "event": name = String(value)
        case "data": data.append(String(value))
        default: break
        }

        return nil
    }
}

/**
 * server-sent events from a url
 */
enum EventStream {
    /**
     * open a stream and yield its events until it ends
     *
     * @param request request to send
     * @param session url session
     *
     * @returns events, throwing StreamError.status for anything but a 200
     */
    static func events(_ request: URLRequest, session: URLSession = .shared) -> AsyncThrowingStream<ServerEvent, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    let (bytes, response) = try await session.bytes(for: request)
                    let status = (response as? HTTPURLResponse)?.statusCode ?? 0

                    guard status == 200 else { throw StreamError.status(status) }

                    var parser = EventParser()
                    var line: [UInt8] = []

                    for try await byte in bytes {
                        switch byte {
                        case 0x0A:
                            if let event = parser.feed(String(decoding: line, as: UTF8.self)) {
                                continuation.yield(event)
                            }
                            line.removeAll(keepingCapacity: true)
                        case 0x0D:
                            break
                        default:
                            line.append(byte)
                        }
                    }

                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }

            continuation.onTermination = { _ in task.cancel() }
        }
    }
}
