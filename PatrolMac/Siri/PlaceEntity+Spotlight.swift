import AppIntents
import CoreSpotlight
import DomainTypes

nonisolated extension PlaceEntity: IndexedEntity {
    var attributeSet: CSSearchableItemAttributeSet {
        let attributes = CSSearchableItemAttributeSet()

        attributes.latitude = place.coordinate.map { NSNumber(value: $0.latitude) }
        attributes.longitude = place.coordinate.map { NSNumber(value: $0.longitude) }

        return attributes
    }
}

nonisolated extension PlaceEntityQuery: IndexedEntityQuery {
    func reindexEntities(
        for identifiers: [String],
        indexDescription: CSSearchableIndexDescription
    ) async throws {
        await PlaceIndex.shared.rebuild()
    }

    func reindexAllEntities(indexDescription: CSSearchableIndexDescription) async throws {
        await PlaceIndex.shared.rebuild()
    }
}
