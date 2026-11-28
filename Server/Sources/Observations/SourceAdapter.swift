import Foundation

#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public protocol SourceAdapter: Sendable {
    var id: SourceID { get }

    func stations(using session: URLSession) async throws -> [Station]
    func observations(using session: URLSession) async throws -> [Observation]
}

public protocol BatchSourceAdapter: SourceAdapter {
    var stations: [Station] { get }

    func request() throws -> URLRequest
    func observations(from data: Data, mimeType: String?) throws -> [Observation]
}

extension BatchSourceAdapter {
    public func stations(using session: URLSession) async throws -> [Station] {
        stations
    }

    public func observations(using session: URLSession) async throws -> [Observation] {
        let response = try await session.checkedData(for: try request())

        return try observations(from: response.data, mimeType: response.mimeType)
    }
}

extension URLSession {
    public func checkedData(for request: URLRequest) async throws -> (
        data: Data, mimeType: String?
    ) {
        let (data, response) = try await self.data(for: request)

        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw SourceFault.httpStatus(http.statusCode)
        }

        return (data, response.mimeType)
    }
}
