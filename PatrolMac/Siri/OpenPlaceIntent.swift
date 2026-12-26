import AppIntents

@AppIntent(schema: .system.open)
struct OpenPlaceIntent: OpenIntent {
    static let title: LocalizedStringResource = "Open Surf Spot"

    var target: PlaceEntity

    @MainActor
    func perform() async throws -> some IntentResult {
        PlacesModel.live.presentPlace(target.place.id)

        return .result()
    }
}
