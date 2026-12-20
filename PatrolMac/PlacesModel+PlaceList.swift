extension PlacesModel {
    static func refreshPlaceList() async -> Bool {
        await PlaceListRefresh.refreshIfDue()
    }
}
