import Foundation

#if canImport(Darwin)
extension Place {
    public func matches(_ query: String) -> Bool {
        let words = query.searchable.split { !$0.isLetter && !$0.isNumber }
        let name = name.searchable

        return !words.isEmpty && words.allSatisfy { name.contains($0) }
    }
}

extension String {
    fileprivate var searchable: String {
        let latin = applyingTransform(StringTransform("Latin-ASCII"), reverse: false) ?? self

        return latin.lowercased()
    }
}
#endif
