import Foundation

public protocol KeyValueStore: Sendable {
    func value(for key: String) async throws -> Data?
    func set(_ value: Data, for key: String, expiresIn lifetime: Duration) async throws
}

public actor InMemoryKeyValueStore: KeyValueStore {
    private struct Entry {
        let value: Data
        let expires: Date
    }

    private var entries: [String: Entry] = [:]

    private let now: @Sendable () -> Date

    public init(now: @escaping @Sendable () -> Date = { Date() }) {
        self.now = now
    }

    public func value(for key: String) -> Data? {
        guard let entry = entries[key], entry.expires > now() else {
            return nil
        }

        return entry.value
    }

    public func set(_ value: Data, for key: String, expiresIn lifetime: Duration) {
        let seconds = Double(lifetime.components.seconds)

        entries[key] = Entry(value: value, expires: now().addingTimeInterval(seconds))
    }
}
