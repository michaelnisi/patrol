import AppIntents
import DomainTypes

nonisolated extension EntityIdentifier {
    init(placeID: PlaceID) {
        self.init(for: PlaceEntity.self, identifier: placeID.description)
    }
}
