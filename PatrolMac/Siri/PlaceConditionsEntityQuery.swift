import AppIntents
import Conditions
import DomainTypes

nonisolated struct PlaceConditionsEntityQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [PlaceConditionsEntity] {
        let coordinator = ConditionsCoordinator.shared
        let wanted = Set(identifiers)
        var entities: [PlaceConditionsEntity] = []

        for place in coordinator.availablePlaces() where wanted.contains(place.id.description) {
            let conditions = PlaceConditions(
                place: place, entry: await coordinator.cached(for: place))

            entities.append(await PlaceConditionsEntity(conditions: conditions))
        }

        return entities
    }
}
