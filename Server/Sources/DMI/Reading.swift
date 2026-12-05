import Foundation
import Observations

extension DMI {
    struct Collection: Decodable {
        struct Feature: Decodable {
            let properties: [String: Property]
        }

        let features: [Feature]
    }

    enum Property: Decodable {
        case number(Double)
        case text(String)
        case null

        init(from decoder: any Decoder) throws {
            let container = try decoder.singleValueContainer()

            if container.decodeNil() {
                self = .null
            } else if let number = try? container.decode(Double.self) {
                self = .number(number)
            } else {
                self = .text(try container.decode(String.self))
            }
        }
    }

    func observations(from data: Data, mimeType: String?, station: StationID) throws
        -> [Observation]
    {
        try requireGeoJSON(mimeType)

        guard let collection = try? JSONDecoder().decode(Collection.self, from: data),
            let properties = collection.features.first?.properties,
            case .text(let step)? = properties[Self.stepProperty],
            let date = Self.date(from: step)
        else {
            throw SourceFault.decoding
        }

        let wave = WaveObservation(
            station: station,
            date: date,
            significantHeight: try properties.measurement(Parameter.significantHeight),
            maxHeight: nil,
            period: try properties.measurement(Parameter.dominantPeriod),
            direction: try properties.measurement(Parameter.meanDirection)
        )

        let wind = WindObservation(
            station: station,
            date: date,
            speed: try properties.measurement(Parameter.windSpeed),
            gust: nil,
            direction: try properties.measurement(Parameter.windDirection)
        )

        var observations: [Observation] = []

        if wave.hasMeasurements {
            observations.append(.wave(wave))
        }

        if wind.hasMeasurements {
            observations.append(.wind(wind))
        }

        return observations
    }

    static let stepProperty = "step"

    static func date(from step: String) -> Date? {
        let formatter = ISO8601DateFormatter()

        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

        return formatter.date(from: step)
    }

    func requireGeoJSON(_ mimeType: String?) throws {
        if let mimeType, mimeType != "application/geo+json", mimeType != "application/json" {
            throw SourceFault.unexpectedMediaType(mimeType)
        }
    }
}

extension Dictionary where Key == String, Value == DMI.Property {
    fileprivate func measurement(_ parameter: String) throws -> Double? {
        switch self[parameter] {
        case nil:
            throw SourceFault.missingColumn(parameter)
        case .null:
            return nil
        case .number(let value):
            return value
        case .text:
            throw SourceFault.decoding
        }
    }
}

extension WaveObservation {
    fileprivate var hasMeasurements: Bool {
        [significantHeight, maxHeight, period, direction].contains { $0 != nil }
    }
}

extension WindObservation {
    fileprivate var hasMeasurements: Bool {
        [speed, gust, direction].contains { $0 != nil }
    }
}
