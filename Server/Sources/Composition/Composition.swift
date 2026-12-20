import DomainTypes
import ObservationStore
import Observations

extension Place {
    public init(station: Station) {
        self.init(
            pluginID: PluginID(rawValue: station.id.source.rawValue),
            key: station.id.key,
            name: station.name,
            coordinate: Coordinate(latitude: station.latitude, longitude: station.longitude)
        )
    }
}

extension SurfEntry {
    public init?(reading: StationReading) {
        let wave = reading.wave.flatMap { $0.hasMeasurements ? $0 : nil }
        let wind = reading.wind.flatMap { $0.hasMeasurements ? $0 : nil }

        guard let date = [wave?.date, wind?.date].compactMap({ $0 }).min() else {
            return nil
        }

        self.init(
            date: date,
            place: Place(station: reading.station),
            status: .ok,
            wave: Wave(wave),
            wind: wind.map(Wind.init),
            tide: nil,
            light: nil
        )
    }
}

extension SurfEntry.Wave {
    fileprivate init(_ observation: WaveObservation?) {
        self.init(
            max: observation?.maxHeight,
            middle: observation?.significantHeight,
            period: observation?.period,
            direction: observation?.direction.map(Direction.init(degreesFromNorth:))
        )
    }
}

extension SurfEntry.Wind {
    fileprivate init(_ observation: WindObservation) {
        self.init(
            speed: Speed(
                gust: observation.gust, middle: observation.speed, current: observation.speed),
            direction: observation.direction.map(Direction.init(degreesFromNorth:))
        )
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
