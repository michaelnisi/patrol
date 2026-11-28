import Foundation
import Observations

#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public struct Portus: SourceAdapter {
    public static let sourceID: SourceID = "ink.codes.Patrol.source.portus"

    static let locale = "en"

    static let apiPath = "/portussvr/api"

    public var id: SourceID {
        Self.sourceID
    }

    public init() {}

    public func stations(using session: URLSession) async throws -> [Station] {
        let response = try await session.checkedData(for: try stationListRequest())

        return try stations(from: response.data, mimeType: response.mimeType)
    }

    public func observations(using session: URLSession) async throws -> [Observation] {
        let stations = try await stations(using: session)

        let readings = try await withThrowingTaskGroup(of: (Int, [Observation]).self) { group in
            for (index, station) in stations.enumerated() {
                group.addTask {
                    (index, try await observations(for: station.id, using: session))
                }
            }

            return try await group.reduce(into: [(Int, [Observation])]()) { $0.append($1) }
        }

        return readings.sorted { $0.0 < $1.0 }.flatMap(\.1)
    }

    func observations(for station: StationID, using session: URLSession) async throws
        -> [Observation]
    {
        let response = try await session.checkedData(for: try request(for: station))

        return try observations(from: response.data, mimeType: response.mimeType, station: station)
    }

    func requireJSON(_ mimeType: String?) throws {
        if let mimeType, mimeType != "application/json" {
            throw SourceFault.unexpectedMediaType(mimeType)
        }
    }
}

extension Portus {
    func stationListRequest() throws -> URLRequest {
        var request = URLRequest(url: try url(path: "/estaciones/rt/WAVE"))

        request.setValue("application/json", forHTTPHeaderField: "Accept")

        return request
    }

    func request(for station: StationID) throws -> URLRequest {
        var request = URLRequest(url: try url(path: "/lastData/station/\(station.key)"))

        request.httpMethod = "POST"
        request.httpBody = try JSONEncoder().encode(["WAVE"])
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        return request
    }

    private func url(path: String) throws -> URL {
        var components = URLComponents()

        components.scheme = "https"
        components.host = "portus.puertos.es"
        components.path = Self.apiPath + path
        components.queryItems = [URLQueryItem(name: "locale", value: Self.locale)]

        guard let url = components.url else {
            throw SourceFault.decoding
        }

        return url
    }
}
