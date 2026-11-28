import Foundation
import Observations

public struct StationReading: Hashable, Sendable {
    public let station: Station
    public let wave: WaveObservation?
    public let wind: WindObservation?

    public init(station: Station, wave: WaveObservation?, wind: WindObservation?) {
        self.station = station
        self.wave = wave
        self.wind = wind
    }
}

struct StationObservations: Codable, Equatable {
    var wave: WaveObservation?
    var wind: WindObservation?
}

enum Key {
    static let prefix = "patrol:v1:"

    static func stations(of source: SourceID) -> String {
        "\(prefix)stations/\(source.rawValue)"
    }

    static func observations(of station: StationID) -> String {
        "\(prefix)observations/\(station)"
    }
}

enum Codec {
    static func encode<Value: Encodable>(_ value: Value) throws -> Data {
        let encoder = JSONEncoder()

        encoder.outputFormatting = [.sortedKeys]
        encoder.dateEncodingStrategy = .iso8601

        return try encoder.encode(value)
    }

    static func decode<Value: Decodable>(_ type: Value.Type, from data: Data) throws -> Value {
        let decoder = JSONDecoder()

        decoder.dateDecodingStrategy = .iso8601

        return try decoder.decode(type, from: data)
    }
}

extension WaveObservation {
    func merged(with incoming: WaveObservation) -> WaveObservation {
        guard incoming.date == date else {
            return incoming.date > date ? incoming : self
        }

        return WaveObservation(
            station: station,
            date: date,
            significantHeight: incoming.significantHeight ?? significantHeight,
            maxHeight: incoming.maxHeight ?? maxHeight,
            period: incoming.period ?? period,
            direction: incoming.direction ?? direction
        )
    }
}

extension WindObservation {
    func merged(with incoming: WindObservation) -> WindObservation {
        guard incoming.date == date else {
            return incoming.date > date ? incoming : self
        }

        return WindObservation(
            station: station,
            date: date,
            speed: incoming.speed ?? speed,
            gust: incoming.gust ?? gust,
            direction: incoming.direction ?? direction
        )
    }
}
