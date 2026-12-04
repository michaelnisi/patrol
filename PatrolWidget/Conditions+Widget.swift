import Conditions
import PatrolServer
import WidgetKit

extension ConditionsCoordinator {
    nonisolated static let shared = ConditionsCoordinator(
        configuration: .init(
            plugins: { PlaceListStore.shared.plugins() },
            deferredDownloads: .init(
                sessionIdentifier: DeferredDownloadConfiguration.defaultSessionIdentifier(),
                sharedContainerIdentifier: "group.ink.codes.Patrol"
            ),
            reloadWidgetTimelines: {
                WidgetCenter.shared.reloadAllTimelines()
            }
        )
    )
}
