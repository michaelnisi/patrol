import DomainTypes

public struct PlaceConditions: Sendable, Equatable {
    public let place: Place
    public let entry: SurfEntry?

    public init(place: Place, entry: SurfEntry?) {
        self.place = place
        self.entry = entry
    }
}
