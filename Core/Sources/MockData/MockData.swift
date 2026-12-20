import DomainTypes
import Foundation

public struct MockData {
    public struct SurfEntry {
        public static func makePlace() -> DomainTypes.Place {
            .init(
                pluginID: "mock", key: "hanstholm", name: "Hanstholm", icon: "water.waves",
                coordinate: .init(latitude: 57.12, longitude: 8.62))
        }

        public static func makePlaces() -> [DomainTypes.Place] {
            [
                makePlace(),
                .init(
                    pluginID: "mock", key: "hvide-sande", name: "Hvide Sande", icon: "water.waves",
                    coordinate: .init(latitude: 56.0, longitude: 8.12)),
                .init(
                    pluginID: "mock", key: "thorsminde", name: "Thorsminde", icon: "water.waves",
                    coordinate: .init(latitude: 56.37, longitude: 8.12)),
            ]
        }

        public static func makeSurfEntry(
            status: DomainTypes.SurfEntry.Status = .ok,
            place: DomainTypes.Place = makePlace()
        ) -> DomainTypes.SurfEntry {
            .init(
                date: .now,
                place: place,
                status: status,
                wave: makeWave(),
                wind: makeWind(),
                tide: nil,
                light: nil
            )
        }

        public static func makeWind() -> DomainTypes.SurfEntry.Wind {
            .init(
                speed: .init(gust: 10, middle: 7, current: 5),
                direction: .init(cardinal: .southWest))
        }

        public static func makeWave() -> DomainTypes.SurfEntry.Wave {
            .init(max: 2.0, middle: 1.2, period: 8, direction: .init(cardinal: .northWest))
        }
    }
}
