import Foundation
import Observations

#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public struct DMI: SourceAdapter {
    public static let sourceID: SourceID = "ink.codes.Patrol.source.dmi"

    public enum Spot: CaseIterable, Equatable, Sendable {
        case hanstholm
        case klitmoller
        case vorupor
        case stenbjerg
    }

    private let now: @Sendable () -> Date

    public var id: SourceID {
        Self.sourceID
    }

    public init(now: @escaping @Sendable () -> Date = { Date() }) {
        self.now = now
    }

    public func stations(using session: URLSession) async throws -> [Station] {
        Spot.allCases.map(\.station)
    }

    public func observations(using session: URLSession) async throws -> [Observation] {
        let outcomes = await outcomes(of: Spot.allCases.map(\.station), using: session)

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
            for (index, station) in stations.enumerated() {
                group.addTask {
                    do {
                        return (
                            index, .success(try await observations(for: station, using: session))
                        )
                    } catch {
                        return (index, .failure(error))
                    }
                }
            }

            var outcomes = [Result<[Observation], any Error>?](
                repeating: nil, count: stations.count)

            for await (index, outcome) in group {
                outcomes[index] = outcome
            }

            return outcomes.compactMap { $0 }
        }
    }

    func observations(for station: Station, using session: URLSession) async throws
        -> [Observation]
    {
        let response = try await session.checkedData(for: try request(for: station))

        return try observations(
            from: response.data, mimeType: response.mimeType, station: station.id)
    }
}

extension DMI.Spot {
    public var key: String {
        switch self {
        case .hanstholm:
            "hanstholm"
        case .klitmoller:
            "klitmoller"
        case .vorupor:
            "vorupor"
        case .stenbjerg:
            "stenbjerg"
        }
    }

    public var name: String {
        switch self {
        case .hanstholm:
            "Hanstholm"
        case .klitmoller:
            "Klitmøller"
        case .vorupor:
            "Vorupør"
        case .stenbjerg:
            "Stenbjerg"
        }
    }

    public var station: Station {
        Station(
            id: StationID(source: DMI.sourceID, key: key),
            name: name,
            latitude: latitude,
            longitude: longitude
        )
    }

    private var latitude: Double {
        switch self {
        case .hanstholm:
            57.15
        case .klitmoller:
            57.05
        case .vorupor:
            56.96
        case .stenbjerg:
            56.93
        }
    }

    private var longitude: Double {
        switch self {
        case .hanstholm:
            8.58
        case .klitmoller:
            8.46
        case .vorupor:
            8.33
        case .stenbjerg:
            8.29
        }
    }
}

extension DMI {
    enum Parameter {
        static let significantHeight = "significant-wave-height"
        static let dominantPeriod = "dominant-wave-period"
        static let meanDirection = "mean-wave-dir"
        static let windSpeed = "wind-speed"
        static let windDirection = "wind-dir"

        static let requested = [
            significantHeight, dominantPeriod, meanDirection, windSpeed, windDirection,
        ]
    }

    func request(for station: Station) throws -> URLRequest {
        var components = URLComponents()

        components.scheme = "https"
        components.host = "opendataapi.dmi.dk"
        components.path = "/v1/forecastedr/collections/wam_dw/position"
        components.queryItems = [
            URLQueryItem(name: "coords", value: "POINT(\(station.longitude) \(station.latitude))"),
            URLQueryItem(name: "crs", value: "crs84"),
            URLQueryItem(
                name: "parameter-name", value: Parameter.requested.joined(separator: ",")),
            URLQueryItem(name: "datetime", value: Self.hour(containing: now())),
            URLQueryItem(name: "f", value: "GeoJSON"),
        ]

        guard let url = components.url else {
            throw SourceFault.decoding
        }

        return URLRequest(url: url)
    }

    static func hour(containing date: Date) -> String {
        let startOfHour = Date(
            timeIntervalSince1970: (date.timeIntervalSince1970 / 3600).rounded(.down) * 3600)

        return ISO8601DateFormatter().string(from: startOfHour)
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
