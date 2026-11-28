import Foundation
import Testing

@testable import ValkeyStore

private let redisURL = ProcessInfo.processInfo.environment["REDIS_URL"]

@Suite("ValkeyKeyValueStore", .enabled(if: redisURL != nil, "set REDIS_URL to run against Redis"))
struct ValkeyKeyValueStoreTests {
    private func withStore(_ body: @Sendable (ValkeyKeyValueStore) async throws -> Void)
        async throws
    {
        let store = ValkeyKeyValueStore(url: try RedisURL(redisURL ?? ""))

        try await withThrowingTaskGroup(of: Void.self) { group in
            group.addTask { await store.run() }

            try await body(store)

            group.cancelAll()
        }
    }

    @Test("a value round trips as the bytes that were stored")
    func roundTrip() async throws {
        let key = "patrol:test:\(UUID().uuidString)"
        let value = Data(#"{"wave":{"significantHeight":3.4}}"#.utf8)

        try await withStore { store in
            try await store.set(value, for: key, expiresIn: .seconds(30))

            let stored = try await store.value(for: key)

            #expect(stored == value)
        }
    }

    @Test("a missing key reads as nil instead of throwing")
    func missingKey() async throws {
        try await withStore { store in
            let stored = try await store.value(for: "patrol:test:\(UUID().uuidString)")

            #expect(stored == nil)
        }
    }

    @Test("a value is gone once its expiry has passed")
    func expires() async throws {
        let key = "patrol:test:\(UUID().uuidString)"

        try await withStore { store in
            try await store.set(Data("x".utf8), for: key, expiresIn: .seconds(1))
            try await Task.sleep(for: .milliseconds(1500))

            let stored = try await store.value(for: key)

            #expect(stored == nil)
        }
    }
}
