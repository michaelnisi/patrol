import AppIntents
import Conditions
import DomainTypes

nonisolated extension PlaceEntityQuery: EnumerableEntityQuery {
    func allEntities() async throws -> [PlaceEntity] {
        ConditionsCoordinator.shared.availablePlaces().map(PlaceEntity.init(place:))
    }
}

nonisolated extension PlaceEntityQuery: EntityStringQuery {
    func entities(matching string: String) async throws -> [PlaceEntity] {
        ConditionsCoordinator.shared.availablePlaces()
            .filter { $0.matches(string) }
            .map(PlaceEntity.init(place:))
    }
}
