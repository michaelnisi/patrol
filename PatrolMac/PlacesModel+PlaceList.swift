extension PlacesModel {
    static func refreshPlaceList() async -> Bool {
        let didChange = await PlaceListRefresh.refreshIfDue()

        if didChange {
            await PlaceIndex.shared.rebuild()
        } else {
            await PlaceIndex.shared.rebuildOncePerLaunch()
        }

        return didChange
    }
}
