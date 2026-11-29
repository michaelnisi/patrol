import Testing

@testable import ValkeyStore

@Suite("RedisURL")
struct RedisURLTests {
    @Test("Fly's form has the password before the host and the default user")
    func flyForm() throws {
        let url = try RedisURL("redis://secret@fly-cache.upstash.io")

        #expect(url.host == "fly-cache.upstash.io")
        #expect(url.port == 6379)
        #expect(url.username == "default")
        #expect(url.password == "secret")
    }

    @Test("an empty user means the default user")
    func emptyUser() throws {
        let url = try RedisURL("redis://:secret@127.0.0.1:16379")

        #expect(url.username == "default")
        #expect(url.password == "secret")
        #expect(url.port == 16379)
    }

    @Test("a named user keeps its name")
    func namedUser() throws {
        let url = try RedisURL("redis://patrol:secret@host")

        #expect(url.username == "patrol")
        #expect(url.password == "secret")
    }

    @Test("without credentials there is no authentication")
    func noCredentials() throws {
        let url = try RedisURL("redis://127.0.0.1")

        #expect(url.username == nil)
        #expect(url.password == nil)
        #expect(url.authentication == nil)
    }

    @Test("the host and port for logging never contain the password")
    func loggingOmitsPassword() throws {
        let url = try RedisURL("redis://secret@host:6380")

        #expect(url.hostAndPort == "host:6380")
    }

    @Test("an IPv6 host keeps its brackets in the host and port")
    func ipv6HostAndPort() throws {
        let url = try RedisURL("redis://secret@[fdaa::1]:6379")

        #expect(url.host == "fdaa::1")
        #expect(url.hostAndPort == "[fdaa::1]:6379")
    }

    @Test("rediss is rejected instead of silently connecting without TLS")
    func rejectsTLSScheme() {
        #expect(throws: RedisURL.ParseError.unsupportedScheme("rediss")) {
            try RedisURL("rediss://secret@host")
        }
    }

    @Test("a string without a host is malformed")
    func malformed() {
        #expect(throws: RedisURL.ParseError.malformed) {
            try RedisURL("redis://")
        }
    }
}
