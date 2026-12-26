import Foundation

struct BuildStamp: Decodable {
    let build: String
    let commit: String?
    let hasUncommittedChanges: Bool

    static func load(from bundle: Bundle) -> BuildStamp? {
        guard
            let url = bundle.url(forResource: "BuildStamp", withExtension: "plist"),
            let data = try? Data(contentsOf: url)
        else {
            return nil
        }

        return try? PropertyListDecoder().decode(BuildStamp.self, from: data)
    }
}
