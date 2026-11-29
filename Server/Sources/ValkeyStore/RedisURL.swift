import Foundation
import Valkey

public struct RedisURL: Equatable {
    public enum ParseError: Error, Equatable, CustomStringConvertible {
        case malformed
        case unsupportedScheme(String?)

        public var description: String {
            switch self {
            case .malformed:
                "REDIS_URL is not a valid redis://[user:]password@host[:port] URL"
            case .unsupportedScheme(let scheme):
                "REDIS_URL scheme \(scheme ?? "nil") is not supported, only redis:// (TLS is not supported)"
            }
        }
    }

    public let host: String

    public let port: Int

    public let username: String?

    public let password: String?

    public var hostAndPort: String {
        host.contains(":") ? "[\(host)]:\(port)" : "\(host):\(port)"
    }

    public init(_ string: String) throws {
        guard let components = URLComponents(string: string),
            let host = components.host, !host.isEmpty
        else {
            throw ParseError.malformed
        }

        guard components.scheme == "redis" else {
            throw ParseError.unsupportedScheme(components.scheme)
        }

        self.host = host.trimmingCharacters(in: CharacterSet(charactersIn: "[]"))
        self.port = components.port ?? 6379

        switch (components.user, components.password) {
        case (let password?, nil):
            username = "default"
            self.password = password
        case (let user?, let password?):
            username = user.isEmpty ? "default" : user
            self.password = password
        default:
            username = nil
            password = nil
        }
    }
}

extension RedisURL {
    var address: ValkeyServerAddress {
        .hostname(host, port: port)
    }

    var authentication: ValkeyClientConfiguration.Authentication? {
        guard let username, let password else {
            return nil
        }

        return .init(username: username, password: password)
    }
}
