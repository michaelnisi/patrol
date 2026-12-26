import Conditions
import CoreLocation
import DomainTypes
import MockData
import Observation
import os.log

nonisolated private let placesLogger = Logger(subsystem: "ink.codes.Patrol", category: "Places")

@Observable final class PlacesModel {
    struct Dependencies: Sendable {
        var availablePlaces: @Sendable () -> [Place]
        var cached: @Sendable (Place) async -> SurfEntry?
        var fetch: @Sendable (Place, FreshnessPolicy) async throws -> SurfEntry
        var refreshPlaces: @Sendable () async -> Bool
    }

    static let automaticPolicy = FreshnessPolicy.cached(maxAge: 5 * 60)
    static let pullToRefreshPolicy = FreshnessPolicy.cached(maxAge: 60)

    enum Phase {
        case idle
        case loading
        case failed
    }

    enum Card: Hashable {
        case place(PlaceID)
        case dataSources
    }

    private(set) var places: [Place] = []
    private(set) var entries: [PlaceID: SurfEntry] = [:]
    private(set) var phases: [PlaceID: Phase] = [:]
    private(set) var card: Card?

    private let dependencies: Dependencies

    nonisolated init(dependencies: Dependencies) {
        self.dependencies = dependencies
    }

    var selection: PlaceID? {
        get {
            guard case .place(let id) = card else {
                return nil
            }

            return id
        }
        set {
            if let newValue {
                presentPlace(newValue)
            } else if selection != nil {
                dismissCard()
            }
        }
    }

    var selectedPlace: Place? {
        places.first { $0.id == selection }
    }

    var mappablePlaces: [MappablePlace] {
        places.compactMap(MappablePlace.init(place:))
    }

    func phase(for place: Place) -> Phase {
        phases[place.id] ?? .idle
    }

    func places(matching query: String) -> [Place] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let sorted = places.sorted {
            $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }

        guard !trimmed.isEmpty else {
            return sorted
        }

        return sorted.filter { $0.matches(trimmed) }
    }

    func presentPlace(_ id: PlaceID) {
        card = .place(id)
    }

    func presentDataSources() {
        card = .dataSources
    }

    func dismissCard() {
        card = nil
    }
}

extension PlacesModel {
    func load() async {
        let available = dependencies.availablePlaces()
        var loaded: [PlaceID: SurfEntry] = [:]

        for place in available {
            loaded[place.id] = await dependencies.cached(place)
        }

        places = available
        entries = loaded
    }

    func refresh(_ place: Place, policy: FreshnessPolicy = PlacesModel.automaticPolicy) async {
        phases[place.id] = .loading

        do {
            entries[place.id] = try await dependencies.fetch(place, policy)
            phases[place.id] = .idle
        } catch is CancellationError {
            phases[place.id] = .idle
        } catch {
            placesLogger.error("fetch failed for \(place.id): \(error)")
            phases[place.id] = .failed
        }
    }

    func refreshPlaces() async {
        guard await dependencies.refreshPlaces() else {
            return
        }

        await load()
    }

}

struct MappablePlace: Identifiable {
    let place: Place
    let coordinate: CLLocationCoordinate2D

    var id: PlaceID {
        place.id
    }

    init?(place: Place) {
        guard let coordinate = place.coordinate else {
            return nil
        }

        self.place = place
        self.coordinate = CLLocationCoordinate2D(
            latitude: coordinate.latitude, longitude: coordinate.longitude)
    }
}

extension PlacesModel {
    nonisolated static let live = PlacesModel(
        dependencies: .init(
            availablePlaces: {
                ConditionsCoordinator.shared.availablePlaces()
            },
            cached: { place in
                await ConditionsCoordinator.shared.cached(for: place)
            },
            fetch: { place, policy in
                try await ConditionsCoordinator.shared.conditions(
                    for: place,
                    policy: policy,
                    trigger: .userInterface
                )
            },
            refreshPlaces: {
                await PlacesModel.refreshPlaceList()
            }
        )
    )

    static var mock: PlacesModel {
        makeMock(places: MockData.SurfEntry.makePlaces())
    }

    static var mockWithUnlocatedPlace: PlacesModel {
        let unlocated = Place(pluginID: "mock", key: "unlocated", name: "Unlocated")

        return makeMock(places: MockData.SurfEntry.makePlaces() + [unlocated])
    }

    private static func makeMock(places: [Place]) -> PlacesModel {
        PlacesModel(
            dependencies: .init(
                availablePlaces: { places },
                cached: { place in
                    place == places.last
                        ? nil : MockData.SurfEntry.makeSurfEntry(place: place)
                },
                fetch: { place, _ in
                    guard place != places.last else {
                        throw MockFault()
                    }

                    return MockData.SurfEntry.makeSurfEntry(place: place)
                },
                refreshPlaces: { false }
            )
        )
    }
}

private struct MockFault: Error {}
