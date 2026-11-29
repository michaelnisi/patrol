import App
import Foundation

@main
struct Server {
    static func main() async throws {
        let configuration = try ServerConfiguration(
            environment: ProcessInfo.processInfo.environment)

        let application = buildProductionApplication(configuration: configuration)

        switch configuration.storage {
        case .memory:
            application.logger.info("REDIS_URL is not set, caching in memory")
        case .redis(let url):
            application.logger.info("caching in Redis at \(url.hostAndPort)")
        }

        if configuration.originSecret == nil {
            application.logger.info("ORIGIN_SECRET is not set, the origin is open")
        } else {
            application.logger.info("origin locked to requests that carry the origin secret")
        }

        try await application.runService()
    }
}
