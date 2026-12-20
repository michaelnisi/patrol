extension PatrolShortcuts {
    @discardableResult
    static func refreshPlaces() async -> Bool {
        guard await PlaceListRefresh.refreshIfDue() else {
            return false
        }

        updateAppShortcutParameters()

        return true
    }
}
