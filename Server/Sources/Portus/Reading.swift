import Foundation
import Observations

extension Portus {
    enum Column {
        static let significantHeight = "hm0"
        static let maxHeight = "hmax"
        static let peakPeriod = "tp"
        static let meanDirection = "dmd"
    }

    struct Reading: Decodable {
        struct Datum: Decodable {
            let nombreColumna: String
            let valor: String?
            let factor: Double
        }

        let fecha: String
        let datos: [Datum]
    }

    func observations(from data: Data, mimeType: String?, station: StationID) throws
        -> [Observation]
    {
        try requireJSON(mimeType)

        guard let reading = try? JSONDecoder().decode(Reading.self, from: data),
            let date = Self.date(from: reading.fecha)
        else {
            throw SourceFault.decoding
        }

        let wave = WaveObservation(
            station: station,
            date: date,
            significantHeight: try reading.measurement(Column.significantHeight),
            maxHeight: try reading.measurementIfReported(Column.maxHeight),
            period: try reading.measurement(Column.peakPeriod),
            direction: try reading.measurement(Column.meanDirection)
        )

        guard wave.hasMeasurements else {
            return []
        }

        return [.wave(wave)]
    }

    static func date(from fecha: String) -> Date? {
        let formatter = DateFormatter()

        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss.S"

        return formatter.date(from: fecha)
    }
}

extension Portus.Reading {
    func measurement(_ column: String) throws -> Double? {
        guard let datum = datum(column) else {
            throw SourceFault.missingColumn(column)
        }

        return try Self.measurement(of: datum)
    }

    func measurementIfReported(_ column: String) throws -> Double? {
        guard let datum = datum(column) else {
            return nil
        }

        return try Self.measurement(of: datum)
    }

    private func datum(_ column: String) -> Datum? {
        datos.first { $0.nombreColumna == column }
    }

    private static func measurement(of datum: Datum) throws -> Double? {
        guard let valor = datum.valor else {
            return nil
        }

        guard let scaled = Double(valor), datum.factor != 0 else {
            throw SourceFault.decoding
        }

        return scaled / datum.factor
    }
}

extension WaveObservation {
    fileprivate var hasMeasurements: Bool {
        [significantHeight, maxHeight, period, direction].contains { $0 != nil }
    }
}
