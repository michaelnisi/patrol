import Foundation
import ObservationStore
import Valkey

public struct ValkeyKeyValueStore: KeyValueStore {
    private let client: ValkeyClient

    public init(url: RedisURL) {
        client = ValkeyClient(
            url.address,
            configuration: .init(authentication: url.authentication)
        )
    }

    public func run() async {
        await client.run()
    }

    public func value(for key: String) async throws -> Data? {
        guard let bulkString = try await client.get(ValkeyKey(key)) else {
            return nil
        }

        return Data(bulkString)
    }

    public func set(_ value: Data, for key: String, expiresIn lifetime: Duration) async throws {
        try await client.set(
            ValkeyKey(key),
            value: value,
            expiration: .seconds(Int(lifetime.components.seconds))
        )
    }
}
