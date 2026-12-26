import AppIntents
import Conditions
import CoreSpotlight
import os.log

nonisolated private let placeIndexLogger = Logger(
    subsystem: "ink.codes.Patrol", category: "PlaceIndex")

final class PlaceIndex {
    static let shared = PlaceIndex()

    private var latestRebuild: Task<Void, Never>?

    func rebuildOncePerLaunch() async {
        guard latestRebuild == nil else {
            return
        }

        await rebuild()
    }

    func rebuild() async {
        let previous = latestRebuild

        let rebuild = Task {
            await previous?.value
            await Self.replaceIndexedPlaces()
        }

        latestRebuild = rebuild

        await rebuild.value
    }

    nonisolated private static func replaceIndexedPlaces() async {
        let index = CSSearchableIndex(name: "ink.codes.Patrol.places")
        let places = ConditionsCoordinator.shared.availablePlaces().map(PlaceEntity.init(place:))

        do {
            try await index.deleteAppEntities(ofType: PlaceEntity.self)
            try await index.indexAppEntities(places)
        } catch {
            placeIndexLogger.error("indexing places failed: \(error)")
        }
    }
}
