import Conditions
import PatrolServer
import WidgetKit

extension ConditionsCoordinator {
    nonisolated static let shared = ConditionsCoordinator(
        configuration: .init(
            plugins: { PlaceListStore.shared.plugins() },
            deferredDownloads: nil,
            reloadWidgetTimelines: {
                WidgetCenter.shared.reloadAllTimelines()
                WidgetCenter.shared.invalidateConfigurationRecommendations()
            }
        )
    )
}
