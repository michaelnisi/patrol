import Foundation
import ValkeyStore

public struct ServerConfiguration: Equatable {
    public enum Storage: Equatable {
        case memory
        case redis(RedisURL)
    }

    public enum Fault: Error, Equatable, CustomStringConvertible {
        case invalidPort(String)

        public var description: String {
            switch self {
            case .invalidPort(let value):
                "PORT is not a port number: \(value)"
            }
        }
    }

    public static let defaultHost = "127.0.0.1"

    public static let defaultPort = 8080

    public let storage: Storage

    public let host: String

    public let port: Int

    public init(environment: [String: String]) throws {
        host = environment["HOST"] ?? Self.defaultHost
        port = try environment["PORT"].map(Self.port(from:)) ?? Self.defaultPort
        storage = try environment["REDIS_URL"].map { .redis(try RedisURL($0)) } ?? .memory
    }

    private static func port(from value: String) throws -> Int {
        guard let port = Int(value), (1...65535).contains(port) else {
            throw Fault.invalidPort(value)
        }

        return port
    }
}
