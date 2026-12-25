import AppIntents

@AppIntent(schema: .system.searchInApp)
struct SearchPlacesIntent: ShowInAppSearchResultsIntent {
    static let title: LocalizedStringResource = "Search Surf Spots"
    static let searchScopes: [StringSearchScope] = [.general]

    var criteria: StringSearchCriteria

    @MainActor
    func perform() async throws -> some IntentResult {
        PlaceSearch.shared.query = criteria.term

        return .result()
    }
}
