import Conditions
import PatrolServer

enum PlaceListRefresh {
    static func refreshIfDue() async -> Bool {
        let refresher = PlaceListRefresher.live(session: .conditionsDefault)

        guard await refresher.refreshIfDue() != nil else {
            return false
        }

        await ConditionsCoordinator.shared.placesDidChange()

        return true
    }
}
