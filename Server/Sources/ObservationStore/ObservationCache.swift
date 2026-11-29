import Foundation
import Observations

public actor ObservationCache {
    public static let defaultMaxAge: TimeInterval = 6 * 60 * 60

    static let stationsLifetime = Duration.seconds(7 * 24 * 60 * 60)

    private let keyValues: any KeyValueStore

    private let maxAge: TimeInterval

    private let now: @Sendable () -> Date

    private var lastStore: Task<Void, any Error>?

    public init(
        store: any KeyValueStore,
        maxAge: TimeInterval = ObservationCache.defaultMaxAge,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.keyValues = store
        self.maxAge = maxAge
        self.now = now
    }

    public func store(_ observations: [Observation]) async throws {
        let previous = lastStore

        let write = Task {
            _ = await previous?.result

            try await self.write(observations)
        }

        lastStore = write

        try await write.value
    }

    private func write(_ observations: [Observation]) async throws {
        var incoming: [StationID: StationObservations] = [:]

        for observation in observations {
            var pending = incoming[observation.station] ?? StationObservations()

            switch observation {
            case .wave(let wave):
                pending.wave = pending.wave.map { $0.merged(with: wave) } ?? wave
            case .wind(let wind):
                pending.wind = pending.wind.map { $0.merged(with: wind) } ?? wind
            }

            incoming[observation.station] = pending
        }

        for (station, pending) in incoming {
            let stored = try await storedObservations(at: station)

            let merged = StationObservations(
                wave: merge(stored.wave, pending.wave) { $0.merged(with: $1) },
                wind: merge(stored.wind, pending.wind) { $0.merged(with: $1) }
            )

            try await keyValues.set(
                try Codec.encode(merged),
                for: Key.observations(of: station),
                expiresIn: .seconds(maxAge)
            )
        }
    }

    public func replaceStations(of source: SourceID, with stations: [Station]) async throws {
        try await keyValues.set(
            try Codec.encode(stations),
            for: Key.stations(of: source),
            expiresIn: Self.stationsLifetime
        )
    }

    public func stations(of source: SourceID) async throws -> [Station] {
        guard let data = try await keyValues.value(for: Key.stations(of: source)) else {
            return []
        }

        return try Codec.decode([Station].self, from: data)
    }

    public func readings(of sources: [SourceID]) async throws -> [StationReading] {
        var readings: [StationReading] = []

        for source in sources {
            for station in try await stations(of: source) {
                readings.append(try await reading(of: station))
            }
        }

        return readings
    }

    public func readings(at ids: [StationID]) async throws -> [StationReading] {
        var listed: [SourceID: [Station]] = [:]
        var readings: [StationReading] = []

        for id in ids {
            if listed[id.source] == nil {
                listed[id.source] = try await stations(of: id.source)
            }

            guard let station = listed[id.source]?.first(where: { $0.id == id }) else {
                continue
            }

            readings.append(try await reading(of: station))
        }

        return readings
    }

    public func reading(at id: StationID) async throws -> StationReading? {
        guard let station = try await stations(of: id.source).first(where: { $0.id == id }) else {
            return nil
        }

        return try await reading(of: station)
    }

    private func reading(of station: Station) async throws -> StationReading {
        let stored = try await storedObservations(at: station.id)
        let oldest = now().addingTimeInterval(-maxAge)

        return StationReading(
            station: station,
            wave: stored.wave.flatMap { $0.date >= oldest ? $0 : nil },
            wind: stored.wind.flatMap { $0.date >= oldest ? $0 : nil }
        )
    }

    private func storedObservations(at station: StationID) async throws -> StationObservations {
        guard let data = try await keyValues.value(for: Key.observations(of: station)) else {
            return StationObservations()
        }

        return try Codec.decode(StationObservations.self, from: data)
    }

    private func merge<Value>(
        _ stored: Value?, _ incoming: Value?, using merged: (Value, Value) -> Value
    ) -> Value? {
        guard let stored else {
            return incoming
        }

        guard let incoming else {
            return stored
        }

        return merged(stored, incoming)
    }
}
