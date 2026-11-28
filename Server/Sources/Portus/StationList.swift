import Foundation
import Observations

extension Portus {
    static let offshoreNetwork = "REDEXT"

    struct ListedStation: Decodable {
        struct Network: Decodable {
            let tipoRed: String?
        }

        let id: Int
        let nombre: String
        let latitud: Double
        let longitud: Double
        let altitudProfundidad: Double?
        let red: Network
        let disponible: Bool
    }

    func stations(from data: Data, mimeType: String?) throws -> [Station] {
        try requireJSON(mimeType)

        guard let listed = try? JSONDecoder().decode([ListedStation].self, from: data) else {
            throw SourceFault.decoding
        }

        return
            listed
            .filter { $0.disponible && $0.red.tipoRed == Self.offshoreNetwork }
            .map(station(from:))
    }

    private func station(from listed: ListedStation) -> Station {
        Station(
            id: StationID(source: Self.sourceID, key: String(listed.id)),
            name: listed.nombre,
            latitude: Self.rounded(listed.latitud),
            longitude: Self.rounded(listed.longitud),
            depth: listed.altitudProfundidad
        )
    }

    private static func rounded(_ coordinate: Double) -> Double {
        (coordinate * 100_000).rounded() / 100_000
    }
}
