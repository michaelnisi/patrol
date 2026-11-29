public struct ConditionsResponse: Hashable, Sendable, Codable {
    public let entries: [SurfEntry]
    public let unavailable: [PlaceID]

    public init(entries: [SurfEntry], unavailable: [PlaceID]) {
        self.entries = entries
        self.unavailable = unavailable
    }
}
