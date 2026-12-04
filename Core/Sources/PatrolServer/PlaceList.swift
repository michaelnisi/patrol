import ConditionsPlugin
import DomainTypes
import Foundation

#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public struct PlaceList: Sendable, Equatable, Codable {
    public static let bundled = PlaceList(PatrolServer.bundledPlaces)!

    public let places: [Place]

    public init?(_ places: [Place]) {
        guard !places.isEmpty,
            Set(places.map(\.id)).count == places.count,
            places.allSatisfy(\.isServedByPatrolServer)
        else {
            return nil
        }

        self.places = places
    }

    public init(from decoder: Decoder) throws {
        let places = try [Place](from: decoder)

        guard let list = PlaceList(places) else {
            throw DecodingError.dataCorrupted(
                .init(codingPath: decoder.codingPath, debugDescription: "not a valid place list"))
        }

        self = list
    }

    public func encode(to encoder: Encoder) throws {
        try places.encode(to: encoder)
    }
}

extension Place {
    public static let patrolServerSourcePrefix = "ink.codes.Patrol.source."

    var isServedByPatrolServer: Bool {
        pluginID.rawValue.hasPrefix(Place.patrolServerSourcePrefix) && !key.isEmpty
            && !name.isEmpty
    }
}

extension PatrolServer {
    public static func placeList(
        using session: URLSession,
        baseURL: URL = PatrolServer.defaultBaseURL
    ) async throws -> PlaceList {
        var request = URLRequest(url: baseURL.appendingPathComponent("places"))

        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let (data, response) = try await session.data(for: request)

        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw ConditionsFault.unavailable("HTTP \(http.statusCode)")
        }

        return try decodePlaceList(data, mimeType: response.mimeType)
    }

    static func decodePlaceList(_ data: Data, mimeType: String?) throws -> PlaceList {
        if let mimeType, mimeType != "application/json" {
            throw ConditionsFault.unexpectedMediaType(mimeType)
        }

        guard let list = try? WireFormat.makeDecoder().decode(PlaceList.self, from: data) else {
            throw ConditionsFault.decoding
        }

        return list
    }
}
