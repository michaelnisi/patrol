import DomainTypes
import Foundation

public final class PlaceListStore: @unchecked Sendable {
    public static let shared = PlaceListStore()

    static let placesKey = "ink.codes.Patrol.PlaceList.places"
    static let fetchedKey = "ink.codes.Patrol.PlaceList.fetched"

    private let defaults: UserDefaults?
    private let baseURL: URL
    private let lock = NSLock()
    private var memo: (data: Data?, plugins: [PatrolServer])?

    public init(
        userDefaults: UserDefaults? = UserDefaults(suiteName: "group.ink.codes.Patrol"),
        baseURL: URL = PatrolServer.defaultBaseURL
    ) {
        self.defaults = userDefaults
        self.baseURL = baseURL
    }
}

extension PlaceListStore {
    public func current() -> PlaceList {
        list(from: storedData()) ?? .bundled
    }

    public func plugins() -> [PatrolServer] {
        let data = storedData()

        lock.lock()

        defer {
            lock.unlock()
        }

        if let memo, memo.data == data {
            return memo.plugins
        }

        let plugins = PatrolServer.plugins(
            for: (list(from: data) ?? .bundled).places, baseURL: baseURL)

        memo = (data, plugins)

        return plugins
    }

    func lastFetched() -> Date? {
        defaults?.object(forKey: Self.fetchedKey) as? Date
    }

    func save(_ list: PlaceList, fetched: Date) {
        guard let data = try? WireFormat.makeEncoder().encode(list) else {
            return
        }

        defaults?.set(data, forKey: Self.placesKey)
        defaults?.set(fetched, forKey: Self.fetchedKey)
    }

    private func storedData() -> Data? {
        defaults?.data(forKey: Self.placesKey)
    }

    private func list(from data: Data?) -> PlaceList? {
        data.flatMap { try? WireFormat.makeDecoder().decode(PlaceList.self, from: $0) }
    }
}
