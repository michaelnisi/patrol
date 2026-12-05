import Cache
import ConditionsPlugin
import DomainTypes

struct PlaceRegistry: Sendable {
    let currentPlugins: @Sendable () -> [any ConditionsPlugin]
    let cache: Cache

    init(plugins: @escaping @Sendable () -> [any ConditionsPlugin], cache: Cache) {
        self.currentPlugins = plugins
        self.cache = cache
    }

    init(plugins: [any ConditionsPlugin], cache: Cache) {
        self.init(plugins: { plugins }, cache: cache)
    }

    var plugins: [any ConditionsPlugin] {
        currentPlugins()
    }

    func availablePlaces() -> [Place] {
        plugins.flatMap(\.places)
    }

    func selectedPlace() async throws -> Place {
        let all = availablePlaces()
        let storedID = await cache.selectedPlaceID()

        if let storedID, let place = all.first(where: { $0.id == storedID }) {
            return place
        }

        guard let first = all.first else {
            throw ConditionsFault.noPlaceSelected
        }

        if storedID == nil {
            await cache.setSelectedPlace(first)
        }

        return first
    }

    @discardableResult
    func selectPlace(_ place: Place) async -> Bool {
        let previous = await cache.selectedPlaceID()

        await cache.setSelectedPlace(place)

        return previous != place.id
    }

    func includedPlaces() async -> [Place] {
        let all = availablePlaces()

        guard let ids = await cache.includedPlaceIDs() else {
            return all
        }

        let byID = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })

        return ids.compactMap { byID[$0] }
    }

    @discardableResult
    func setIncludedPlaceIDs(_ ids: [PlaceID]) async -> Bool {
        await cache.setIncludedPlaceIDs(ids)

        guard let selected = await cache.selectedPlaceID(), !ids.contains(selected) else {
            return false
        }

        guard let fallbackID = ids.first,
            let fallback = availablePlaces().first(where: { $0.id == fallbackID })
        else {
            return false
        }

        await cache.setSelectedPlace(fallback)

        return true
    }

    func region(for place: Place) -> GeoRegion? {
        plugin(for: place)?.region
    }

    func plugin(for place: Place) -> (any ConditionsPlugin)? {
        plugins.first(where: { $0.owns(place) })
    }
}
