import Foundation
import Observations

#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public struct Portus: SourceAdapter {
    public static let sourceID: SourceID = "ink.codes.Patrol.source.portus"

    static let locale = "en"

    static let maxConcurrentRequests = 8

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
        let outcomes = await outcomes(of: stations, using: session)

        let readings = outcomes.compactMap { try? $0.get() }
        let failures = outcomes.compactMap { $0.failure }

        if readings.isEmpty, let failure = failures.first {
            throw failure
        }

        return readings.flatMap { $0 }
    }

    private func outcomes(of stations: [Station], using session: URLSession) async
        -> [Result<[Observation], any Error>]
    {
        await withTaskGroup(of: (Int, Result<[Observation], any Error>).self) { group in
            var outcomes = [Result<[Observation], any Error>?](
                repeating: nil, count: stations.count)

            for (index, station) in stations.enumerated() {
                if index >= Self.maxConcurrentRequests, let (finished, outcome) = await group.next()
                {
                    outcomes[finished] = outcome
                }

                group.addTask {
                    do {
                        return (
                            index, .success(try await observations(for: station.id, using: session))
                        )
                    } catch {
                        return (index, .failure(error))
                    }
                }
            }

            for await (finished, outcome) in group {
                outcomes[finished] = outcome
            }

            return outcomes.compactMap { $0 }
        }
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
        request.httpBody = try JSONEncoder().encode(["WAVE", "WIND"])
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

extension Result {
    fileprivate var failure: Failure? {
        guard case .failure(let error) = self else {
            return nil
        }

        return error
    }
}
