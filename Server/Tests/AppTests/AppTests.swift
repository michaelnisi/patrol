import DomainTypes
import Foundation
import Hummingbird
import HummingbirdTesting
import ObservationStore
import Observations
import Testing
import ValkeyStore

@testable import App

private let source: SourceID = "test.source"

private let date = Date(timeIntervalSince1970: 1_700_000_000)

private func station(_ key: String) -> Station {
    Station(
        id: StationID(source: source, key: key), name: "Buoy \(key)", latitude: 43.75,
        longitude: -6.18)
}

private func place(_ key: String, plugin: PluginID = "test.source") -> String {
    PlaceID(plugin: plugin, key: key).url?.absoluteString ?? ""
}

private func makeCache() async throws -> ObservationCache {
    let cache = ObservationCache(store: InMemoryKeyValueStore(now: { date }), now: { date })

    try await cache.replaceStations(of: source, with: [station("a"), station("b"), station("c")])
    try await cache.store([
        .wave(
            WaveObservation(
                station: StationID(source: source, key: "a"), date: date, significantHeight: 3.4,
                maxHeight: nil, period: 13.28, direction: 311)),
        .wind(
            WindObservation(
                station: StationID(source: source, key: "a"), date: date, speed: 4.45, gust: nil,
                direction: 250)),
        .wave(
            WaveObservation(
                station: StationID(source: source, key: "b"), date: date, significantHeight: 1,
                maxHeight: nil, period: 8, direction: nil)),
    ])

    return cache
}

private func decode(_ buffer: ByteBuffer) throws -> ConditionsResponse {
    try WireFormat.makeDecoder().decode(
        ConditionsResponse.self, from: Data(buffer.readableBytesView))
}

@Suite("Application")
struct ApplicationTests {
    private func application() async throws -> some ApplicationProtocol {
        buildApplication(cache: try await makeCache(), sources: [source])
    }

    @Test("health check responds with 200")
    func healthResponds() async throws {
        try await application().test(.router) { client in
            try await client.execute(uri: "/health", method: .get) { response in
                #expect(response.status == .ok)
            }
        }
    }

    @Test("places lists the offered buoys by name, key and coordinate")
    func listsPlaces() async throws {
        try await application().test(.router) { client in
            try await client.execute(uri: "/places", method: .get) { response in
                #expect(response.status == .ok)
                #expect(response.headers[.contentType] == "application/json")
                #expect(
                    String(buffer: response.body)
                        == #"[{"coordinate":{"latitude":43.75,"longitude":-6.18},"icon":"mappin.and.ellipse","key":"a","name":"Buoy a","pluginID":"test.source"},{"coordinate":{"latitude":43.75,"longitude":-6.18},"icon":"mappin.and.ellipse","key":"b","name":"Buoy b","pluginID":"test.source"},{"coordinate":{"latitude":43.75,"longitude":-6.18},"icon":"mappin.and.ellipse","key":"c","name":"Buoy c","pluginID":"test.source"}]"#
                )
            }
        }
    }

    @Test("conditions answers for several places in one request, in request order")
    func conditionsForSeveralPlaces() async throws {
        try await application().test(.router) { client in
            let uri = "/conditions?place=\(place("b"))&place=\(place("a"))"

            try await client.execute(uri: uri, method: .get) { response in
                let decoded = try decode(response.body)

                #expect(response.status == .ok)
                #expect(response.headers[.contentType] == "application/json")
                #expect(decoded.entries.map(\.place.key) == ["b", "a"])
                #expect(decoded.unavailable.isEmpty)
            }
        }
    }

    @Test("a composed entry carries wave and wind with the date as ISO 8601")
    func entryContent() async throws {
        try await application().test(.router) { client in
            try await client.execute(uri: "/conditions?place=\(place("a"))", method: .get) {
                response in
                let entry = try #require(try decode(response.body).entries.first)

                #expect(entry.wave.middle == 3.4)
                #expect(entry.wave.direction?.cardinal == .northWest)
                #expect(entry.wind?.speed.current == 4.45)
                #expect(String(buffer: response.body).contains(#""date":"2023-11-14T22:13:20Z""#))
            }
        }
    }

    @Test("a place without a fresh reading is listed as unavailable instead of being dropped")
    func noReadingIsUnavailable() async throws {
        try await application().test(.router) { client in
            try await client.execute(uri: "/conditions?place=\(place("c"))", method: .get) {
                response in
                let decoded = try decode(response.body)

                #expect(response.status == .ok)
                #expect(decoded.entries.isEmpty)
                #expect(decoded.unavailable == [PlaceID(plugin: "test.source", key: "c")])
            }
        }
    }

    @Test("a place nobody offers is listed as unavailable")
    func unknownPlace() async throws {
        try await application().test(.router) { client in
            let uri =
                "/conditions?place=\(place("a"))&place=\(place("a", plugin: "other.source"))&place=\(place("ghost"))"

            try await client.execute(uri: uri, method: .get) { response in
                let decoded = try decode(response.body)

                #expect(decoded.entries.map(\.place.key) == ["a"])
                #expect(
                    decoded.unavailable == [
                        PlaceID(plugin: "other.source", key: "a"),
                        PlaceID(plugin: "test.source", key: "ghost"),
                    ])
            }
        }
    }

    @Test("asking for the same place twice answers once")
    func duplicatesAnswerOnce() async throws {
        try await application().test(.router) { client in
            let uri = "/conditions?place=\(place("a"))&place=\(place("a"))"

            try await client.execute(uri: uri, method: .get) { response in
                let decoded = try decode(response.body)

                #expect(decoded.entries.count == 1)
            }
        }
    }

    @Test("a request without any place is rejected")
    func noPlace() async throws {
        try await application().test(.router) { client in
            try await client.execute(uri: "/conditions", method: .get) { response in
                #expect(response.status == .badRequest)
            }
        }
    }

    @Test("a place that is not a place url is rejected instead of ignored")
    func malformedPlace() async throws {
        try await application().test(.router) { client in
            try await client.execute(uri: "/conditions?place=hanstholm", method: .get) { response in
                #expect(response.status == .badRequest)
            }
        }
    }

    @Test("a request for too many places is rejected instead of costing a read for each")
    func tooManyPlaces() async throws {
        try await application().test(.router) { client in
            let places = (0..<51).map { "place=\(place("p\($0)"))" }.joined(separator: "&")

            try await client.execute(uri: "/conditions?\(places)", method: .get) { response in
                #expect(response.status == .badRequest)
            }
        }
    }

    @Test("the largest allowed request is answered")
    func largestRequest() async throws {
        try await application().test(.router) { client in
            let places = (0..<50).map { "place=\(place("p\($0)"))" }.joined(separator: "&")

            try await client.execute(uri: "/conditions?\(places)", method: .get) { response in
                let decoded = try decode(response.body)

                #expect(response.status == .ok)
                #expect(decoded.unavailable.count == 50)
            }
        }
    }

    @Test("places and conditions can be cached for a minute, errors and health cannot")
    func cacheControl() async throws {
        try await application().test(.router) { client in
            try await client.execute(uri: "/places", method: .get) { response in
                #expect(response.headers[.cacheControl] == "public, max-age=60")
            }

            try await client.execute(uri: "/conditions?place=\(place("a"))", method: .get) {
                response in
                #expect(response.headers[.cacheControl] == "public, max-age=60")
            }

            try await client.execute(uri: "/conditions", method: .get) { response in
                #expect(response.headers[.cacheControl] == nil)
            }

            try await client.execute(uri: "/health", method: .get) { response in
                #expect(response.headers[.cacheControl] == nil)
            }
        }
    }

    @Test("DomainTypes encodes a Place on the server")
    func placeEncodes() throws {
        let place = Place(pluginID: "test", key: "spot", name: "Spot")

        let data = try JSONEncoder().encode(place)
        let decoded = try JSONDecoder().decode(Place.self, from: data)

        #expect(decoded == place)
    }
}

@Suite("ServerConfiguration")
struct ServerConfigurationTests {
    @Test("without any environment the server listens locally and caches in memory")
    func defaults() throws {
        let configuration = try ServerConfiguration(environment: [:])

        #expect(configuration.host == "127.0.0.1")
        #expect(configuration.port == 8080)
        #expect(configuration.storage == .memory)
    }

    @Test("host and port can be set from the environment")
    func hostAndPort() throws {
        let configuration = try ServerConfiguration(
            environment: ["HOST": "0.0.0.0", "PORT": "9090"])

        #expect(configuration.host == "0.0.0.0")
        #expect(configuration.port == 9090)
    }

    @Test("a port that is not a number is rejected")
    func invalidPort() {
        #expect(throws: ServerConfiguration.Fault.invalidPort("http")) {
            try ServerConfiguration(environment: ["PORT": "http"])
        }
    }

    @Test("a port outside the valid range is rejected")
    func portOutOfRange() {
        #expect(throws: ServerConfiguration.Fault.invalidPort("70000")) {
            try ServerConfiguration(environment: ["PORT": "70000"])
        }
    }

    @Test("the origin secret is read from the environment and absent by default")
    func originSecret() throws {
        #expect(try ServerConfiguration(environment: [:]).originSecret == nil)
        #expect(
            try ServerConfiguration(environment: ["ORIGIN_SECRET": "abc"]).originSecret == "abc")
    }

    @Test("an empty origin secret fails loudly instead of leaving the origin open")
    func emptyOriginSecret() {
        #expect(throws: ServerConfiguration.Fault.emptyOriginSecret) {
            try ServerConfiguration(environment: ["ORIGIN_SECRET": ""])
        }
    }

    @Test("a redis url selects Redis storage")
    func redisStorage() throws {
        let configuration = try ServerConfiguration(
            environment: ["REDIS_URL": "redis://secret@fly-cache.upstash.io"])

        let expected = try RedisURL("redis://secret@fly-cache.upstash.io")

        #expect(configuration.storage == .redis(expected))
    }

    @Test("a malformed redis url fails loudly instead of falling back to memory")
    func malformedRedisURL() {
        #expect(throws: RedisURL.ParseError.unsupportedScheme("rediss")) {
            try ServerConfiguration(environment: ["REDIS_URL": "rediss://secret@host"])
        }
    }
}

@Suite("OriginLock")
struct OriginLockTests {
    private let secret = "s3cret-value"

    private func application(originSecret: String?) async throws -> some ApplicationProtocol {
        buildApplication(
            cache: try await makeCache(), sources: [source], originSecret: originSecret)
    }

    @Test("without the origin secret a request is refused")
    func missingHeader() async throws {
        try await application(originSecret: secret).test(.router) { client in
            for uri in ["/places", "/conditions?place=\(place("a"))"] {
                try await client.execute(uri: uri, method: .get) { response in
                    #expect(response.status == .forbidden)
                }
            }
        }
    }

    @Test("a wrong origin secret is refused")
    func wrongHeader() async throws {
        try await application(originSecret: secret).test(.router) { client in
            try await client.execute(
                uri: "/places", method: .get, headers: [OriginLock.header: "wrong"]
            ) { response in
                #expect(response.status == .forbidden)
            }
        }
    }

    @Test("the right origin secret is answered")
    func rightHeader() async throws {
        try await application(originSecret: secret).test(.router) { client in
            try await client.execute(
                uri: "/conditions?place=\(place("a"))", method: .get,
                headers: [OriginLock.header: secret]
            ) { response in
                let decoded = try decode(response.body)

                #expect(response.status == .ok)
                #expect(decoded.entries.map(\.place.key) == ["a"])
            }
        }
    }

    @Test("health stays open, because Fly's own check calls the machine directly")
    func healthStaysOpen() async throws {
        try await application(originSecret: secret).test(.router) { client in
            try await client.execute(uri: "/health", method: .get) { response in
                #expect(response.status == .ok)
            }
        }
    }

    @Test("a refusal does not reveal the secret")
    func refusalKeepsTheSecret() async throws {
        try await application(originSecret: secret).test(.router) { client in
            try await client.execute(
                uri: "/places", method: .get, headers: [OriginLock.header: "wrong"]
            ) { response in
                #expect(!String(buffer: response.body).contains(secret))
            }
        }
    }

    @Test("without a configured secret nothing is locked")
    func openWithoutSecret() async throws {
        try await application(originSecret: nil).test(.router) { client in
            try await client.execute(uri: "/places", method: .get) { response in
                #expect(response.status == .ok)
            }
        }
    }
}

@Suite("constantTimeEquals")
struct ConstantTimeEqualsTests {
    @Test("equal strings match")
    func equal() {
        #expect(constantTimeEquals("abc123", "abc123"))
    }

    @Test("different strings of the same length do not match")
    func differentSameLength() {
        #expect(!constantTimeEquals("abc123", "abc124"))
    }

    @Test("a prefix, an extension and an empty string do not match")
    func differentLengths() {
        #expect(!constantTimeEquals("abc", "abc123"))
        #expect(!constantTimeEquals("abc1234", "abc123"))
        #expect(!constantTimeEquals("", "abc123"))
    }

    @Test("two empty strings match, which is why an empty secret is a configuration error")
    func empty() {
        #expect(constantTimeEquals("", ""))
    }
}
