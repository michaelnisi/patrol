import ObservationStore
import ServiceLifecycle
import ValkeyStore

struct ValkeyService: Service {
    let store: ValkeyKeyValueStore

    func run() async throws {
        await cancelWhenGracefulShutdown {
            await store.run()
        }
    }
}

struct RefreshService: Service {
    let refresher: SourceRefresher

    func run() async throws {
        await cancelWhenGracefulShutdown {
            await refresher.run()
        }
    }
}
