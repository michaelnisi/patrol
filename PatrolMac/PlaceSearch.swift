import Observation

@Observable final class PlaceSearch {
    static let shared = PlaceSearch()

    var query = ""
}
