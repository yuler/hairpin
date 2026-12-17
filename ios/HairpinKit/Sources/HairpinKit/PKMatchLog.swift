import Foundation

/// Bounded in-memory lobby history. Never include player names, IDs or error userInfo.
public struct PKMatchLog: Sendable {
    public private(set) var events: [String] = []
    public init() {}

    public mutating func record(_ event: String, error: (any Error)? = nil, at date: Date = .now) {
        var line = date.ISO8601Format() + " " + event
        if let error = error as NSError? {
            line += " \(error.domain) \(error.code)"
        }
        events.append(line)
        if events.count > 30 { events.removeFirst() }
    }
}
