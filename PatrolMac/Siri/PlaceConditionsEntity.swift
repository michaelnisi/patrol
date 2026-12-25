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
        description: "The significant wave height. Empty when not reported; don't estimate it."
    )
    var waveHeight: Measurement<UnitLength>?

    @Property(
        title: "Maximum Wave Height",
        description: "The height of the highest wave. Empty when not reported; don't estimate it."
    )
    var maximumWaveHeight: Measurement<UnitLength>?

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
        description: "The wind speed. Empty when not reported; don't estimate it."
    )
    var windSpeed: Measurement<UnitSpeed>?

    @Property(
        title: "Wind Gust",
        description: "The speed of the strongest gusts. Empty when not reported; don't estimate it."
    )
    var windGust: Measurement<UnitSpeed>?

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
        waveHeight = wave?.middle?.metersInFeet
        maximumWaveHeight = wave?.max?.metersInFeet
        wavePeriod = wave?.period.map { Measurement(value: $0, unit: .seconds) }
        waveDirection = wave?.direction?.spoken()
        windSpeed = wind?.speed.current?.metersPerSecondInKnots
        windGust = wind?.speed.gust?.metersPerSecondInKnots
        windDirection = wind?.direction?.spoken()
    }
}

nonisolated extension Double {
    fileprivate var metersInFeet: Measurement<UnitLength> {
        Measurement(value: self, unit: UnitLength.meters).converted(to: .feet)
    }

    fileprivate var metersPerSecondInKnots: Measurement<UnitSpeed> {
        Measurement(value: self, unit: UnitSpeed.metersPerSecond).converted(to: .knots)
    }
}
