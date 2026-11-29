import Composition
import DomainTypes
import Foundation
import Hummingbird
import ObservationStore
import Observations

struct Routes: Sendable {
    static let maxPlacesPerRequest = 50

    static let cacheControl = "public, max-age=60"

    let cache: ObservationCache

    let sources: [SourceID]

    func add(to router: Router<BasicRequestContext>) {
        router.get("places", use: places)
        router.get("conditions", use: conditions)
    }

    @Sendable
    private func places(request: Request, context: BasicRequestContext) async throws -> Response {
        var places: [Place] = []

        for source in sources {
            places += try await cache.stations(of: source).map(Place.init(station:))
        }

        return try json(places)
    }

    @Sendable
    private func conditions(request: Request, context: BasicRequestContext) async throws
        -> Response
    {
        let requested = try placeIDs(in: request)
        let offered = requested.filter { sources.contains(Self.station(of: $0).source) }

        let readings = try await cache.readings(at: offered.map(Self.station(of:)))

        let entries = Dictionary(
            readings.compactMap { reading in
                SurfEntry(reading: reading).map { (reading.station.id, $0) }
            },
            uniquingKeysWith: { first, _ in first }
        )

        let composed = requested.compactMap { entries[Self.station(of: $0)] }
        let unavailable = requested.filter { entries[Self.station(of: $0)] == nil }

        return try json(ConditionsResponse(entries: composed, unavailable: unavailable))
    }

    private func placeIDs(in request: Request) throws -> [PlaceID] {
        let values = request.uri.queryParameters.getAll("place")

        guard !values.isEmpty else {
            throw HTTPError(.badRequest, message: "Ask for places with place=<place url>.")
        }

        guard values.count <= Self.maxPlacesPerRequest else {
            throw HTTPError(
                .badRequest, message: "Ask for at most \(Self.maxPlacesPerRequest) places.")
        }

        var seen: Set<PlaceID> = []

        return try values.compactMap { value in
            guard let url = URL(string: value), let id = PlaceID(url: url) else {
                throw HTTPError(.badRequest, message: "Not a place url: \(value)")
            }

            return seen.insert(id).inserted ? id : nil
        }
    }

    private static func station(of place: PlaceID) -> StationID {
        StationID(source: SourceID(rawValue: place.plugin.rawValue), key: place.key)
    }

    private func json<Value: Encodable>(_ value: Value) throws -> Response {
        let data = try WireFormat.makeEncoder().encode(value)

        return Response(
            status: .ok,
            headers: [.contentType: "application/json", .cacheControl: Self.cacheControl],
            body: .init(byteBuffer: ByteBuffer(bytes: data))
        )
    }
}
