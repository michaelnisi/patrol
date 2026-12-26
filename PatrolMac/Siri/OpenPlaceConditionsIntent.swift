import AppIntents

@AppIntent(schema: .system.open)
struct OpenPlaceConditionsIntent: OpenIntent {
    static let title: LocalizedStringResource = "Open Surf Conditions"

    var target: PlaceConditionsEntity

    @MainActor
    func perform() async throws -> some IntentResult {
        PlacesModel.live.presentPlace(target.place.place.id)

        return .result()
    }
}
