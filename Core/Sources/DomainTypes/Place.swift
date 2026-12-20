import Foundation

public struct Place: Hashable, Sendable, Codable, Identifiable {
    public let pluginID: PluginID
    public let key: String
    public let name: String
    public let icon: String
    public let coordinate: Coordinate?

    public var id: PlaceID {
        PlaceID(plugin: pluginID, key: key)
    }

    public init(
        pluginID: PluginID,
        key: String,
        name: String,
        icon: String = "mappin.and.ellipse",
        coordinate: Coordinate? = nil
    ) {
        self.pluginID = pluginID
        self.key = key
        self.name = name
        self.icon = icon
        self.coordinate = coordinate
    }
}
