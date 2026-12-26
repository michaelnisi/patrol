import AppIntents
import Conditions
import DomainTypes
import Foundation

struct PlaceConditionsEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Surf Conditions"
    static let defaultQuery = PlaceConditionsEntityQuery()

    let id: String

    @Property(title: "Surf Spot", description: "The surf spot these conditions are for.")
    var place: PlaceEntity

    @Property(
        title: "Available",
        description: "Whether there are conditions. When false, say so and don't estimate them."
    )
    var isAvailable: Bool

    @Property(
        title: "Updated",
        description: "The time the values are for. Say so when it is more than an hour ago."
    )
    var date: Date?

    @Property(
        title: "Wave Height",
        description: """
            The significant wave height in feet. Keep the unit, don't convert it. Empty when not \
            reported; don't estimate it.
            """
    )
    var waveHeight: String?

    @Property(
        title: "Maximum Wave Height",
        description: """
            The height of the highest wave in feet. Keep the unit, don't convert it. Empty when \
            not reported; don't estimate it.
            """
    )
    var maximumWaveHeight: String?

    @Property(
        title: "Wave Period",
        description: "The time between waves. Empty when not reported; don't estimate it."
    )
    var wavePeriod: Measurement<UnitDuration>?

    @Property(
        title: "Wave Direction",
        description: "The compass direction the waves come from. Empty when not reported."
    )
    var waveDirection: String?

    @Property(
        title: "Wind Speed",
        description: """
            The wind speed in knots. Keep the unit, don't convert it. Empty when not reported; \
            don't estimate it.
            """
    )
    var windSpeed: String?

    @Property(
        title: "Wind Gust",
        description: """
            The speed of the strongest gusts in knots. Keep the unit, don't convert it. Empty when \
            not reported; don't estimate it.
            """
    )
    var windGust: String?

    @Property(
        title: "Wind Direction",
        description: "The compass direction the wind comes from. Empty when not reported."
    )
    var windDirection: String?

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(place.place.name)")
    }

    init(conditions: PlaceConditions) {
        let entry = conditions.entry
        let wave = entry?.wave
        let wind = entry?.wind

        id = conditions.place.id.description
        place = PlaceEntity(place: conditions.place)
        isAvailable = entry != nil
        date = entry?.date
        waveHeight = wave?.middle?.feet(width: .wide)
        maximumWaveHeight = wave?.max?.feet(width: .wide)
        wavePeriod = wave?.period.map { Measurement(value: $0, unit: .seconds) }
        waveDirection = wave?.direction?.spoken()
        windSpeed = wind?.speed.current?.knots(width: .wide)
        windGust = wind?.speed.gust?.knots(width: .wide)
        windDirection = wind?.direction?.spoken()
    }
}
