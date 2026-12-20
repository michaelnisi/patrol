extension PlacesModel {
    static func refreshPlaceList() async -> Bool {
        await PatrolShortcuts.refreshPlaces()
    }
}
