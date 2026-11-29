import ConditionsPlugin
import DomainTypes
import Foundation

#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public struct PatrolServer: ConditionsPlugin, DeferredDownloadable {
    public static let defaultBaseURL = URL(string: "https://patrol.michaelnisi.com")!

    public let id: PluginID

    public let places: [Place]

    public let baseURL: URL

    public var region: GeoRegion? {
        nil
    }

    public init(id: PluginID, places: [Place], baseURL: URL = PatrolServer.defaultBaseURL) {
        self.id = id
        self.places = places
        self.baseURL = baseURL
    }

    public static func plugins(
        for places: [Place] = PatrolServer.bundledPlaces,
        baseURL: URL = PatrolServer.defaultBaseURL
    ) -> [PatrolServer] {
        var order: [PluginID] = []
        var grouped: [PluginID: [Place]] = [:]

        for place in places {
            if grouped[place.pluginID] == nil {
                order.append(place.pluginID)
            }

            grouped[place.pluginID, default: []].append(place)
        }

        return order.map { PatrolServer(id: $0, places: grouped[$0] ?? [], baseURL: baseURL) }
    }
}

extension PatrolServer {
    public func conditions(for place: Place, using session: URLSession) async throws -> SurfEntry {
        let request = try deferredRequest(for: place)
        let (data, response) = try await session.data(for: request)

        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw ConditionsFault.unavailable("HTTP \(http.statusCode)")
        }

        return try await decodeDeferred(data, mimeType: response.mimeType, for: place)
    }

    public func deferredRequest(for place: Place) throws -> URLRequest {
        guard owns(place), let placeURL = place.id.url else {
            throw ConditionsFault.unknownPlace(place.id)
        }

        var components = URLComponents(
            url: baseURL.appendingPathComponent("conditions"), resolvingAgainstBaseURL: false)

        components?.queryItems = [URLQueryItem(name: "place", value: placeURL.absoluteString)]

        guard let url = components?.url else {
            throw ConditionsFault.unknownPlace(place.id)
        }

        var request = URLRequest(url: url)

        request.setValue("application/json", forHTTPHeaderField: "Accept")

        return request
    }
}

extension PatrolServer {
    public func decodeDeferred(
        _ data: Data,
        mimeType: String?,
        for place: Place
    ) async throws -> SurfEntry {
        if let mimeType, mimeType != "application/json" {
            throw ConditionsFault.unexpectedMediaType(mimeType)
        }

        guard owns(place) else {
            throw ConditionsFault.unknownPlace(place.id)
        }

        guard
            let response = try? WireFormat.makeDecoder().decode(ConditionsResponse.self, from: data)
        else {
            throw ConditionsFault.decoding
        }

        guard let entry = response.entries.first else {
            throw ConditionsFault.unavailable("no recent reading for \(place.name)")
        }

        guard entry.place.id == place.id else {
            throw ConditionsFault.placeMismatch(expected: place.id, actual: entry.place.id)
        }

        return entry
    }
}
