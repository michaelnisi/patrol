import Conditions
import PatrolServer

extension PatrolShortcuts {
    @discardableResult
    static func refreshPlaces() async -> Bool {
        let refresher = PlaceListRefresher.live(session: .conditionsDefault)

        guard await refresher.refreshIfDue() != nil else {
            return false
        }

        await ConditionsCoordinator.shared.placesDidChange()

        updateAppShortcutParameters()

        return true
    }
}
