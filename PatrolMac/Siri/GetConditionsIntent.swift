import AppIntents
import Conditions
import DomainTypes

@AppIntent(.tool)
struct GetConditionsIntent: AppIntent {
    static let title: LocalizedStringResource = "Get Surf Conditions"
    static let description = IntentDescription(
        """
        Gets the latest wave and wind conditions for one or more surf spots, to report or compare \
        them. Values are the most recent buoy readings or model values, never a forecast for a \
        later time.
        """
    )

    static let openAppWhenRun = false

    @Parameter(
        title: "Surf Spots",
        description: "The surf spots to get conditions for. Leave empty to get every surf spot."
    )
    var places: [PlaceEntity]?

    static var parameterSummary: some ParameterSummary {
        Summary("Get surf conditions for \(\.$places)")
    }

    func perform() async throws -> some IntentResult & ReturnsValue<[PlaceConditionsEntity]> {
        let coordinator = ConditionsCoordinator.shared
        let requested = places?.map(\.place) ?? []

        let conditions = try await coordinator.conditions(
            for: requested.isEmpty ? coordinator.availablePlaces() : requested,
            policy: PlacesModel.automaticPolicy,
            trigger: .userInterface
        )

        guard conditions.contains(where: { $0.entry != nil }) else {
            throw GetConditionsFault.unavailable
        }

        return .result(value: conditions.map(PlaceConditionsEntity.init(conditions:)))
    }
}

nonisolated enum GetConditionsFault: Error, CustomLocalizedStringResourceConvertible {
    case unavailable

    var localizedStringResource: LocalizedStringResource {
        "Surf conditions aren't available right now."
    }
}
