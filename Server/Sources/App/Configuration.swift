import Foundation
import ValkeyStore

public struct ServerConfiguration: Equatable {
    public enum Storage: Equatable {
        case memory
        case redis(RedisURL)
    }

    public enum Fault: Error, Equatable, CustomStringConvertible {
        case invalidPort(String)
        case emptyOriginSecret

        public var description: String {
            switch self {
            case .invalidPort(let value):
                "PORT is not a port number: \(value)"
            case .emptyOriginSecret:
                "ORIGIN_SECRET is set but empty, which would leave the origin open"
            }
        }
    }

    public static let defaultHost = "127.0.0.1"

    public static let defaultPort = 8080

    public let storage: Storage

    public let host: String

    public let port: Int

    public let originSecret: String?

    public init(environment: [String: String]) throws {
        host = environment["HOST"] ?? Self.defaultHost
        port = try environment["PORT"].map(Self.port(from:)) ?? Self.defaultPort
        storage = try environment["REDIS_URL"].map { .redis(try RedisURL($0)) } ?? .memory
        originSecret = try environment["ORIGIN_SECRET"].map(Self.secret(from:))
    }

    private static func secret(from value: String) throws -> String {
        guard !value.isEmpty else {
            throw Fault.emptyOriginSecret
        }

        return value
    }

    private static func port(from value: String) throws -> Int {
        guard let port = Int(value), (1...65535).contains(port) else {
            throw Fault.invalidPort(value)
        }

        return port
    }
}
