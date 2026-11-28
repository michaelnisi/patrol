#if canImport(Darwin)
extension SurfEntry.Wind {
    public var spoken: String {
        let clauses = [
            speed.current.map { $0.knots(width: .wide) },
            direction.map { "from \($0.spoken())" },
        ].compactMap { $0 }

        guard !clauses.isEmpty else {
            return "wind conditions are unavailable"
        }

        return (["wind is"] + clauses).joined(separator: " ")
    }
}

extension SurfEntry.Wave {
    public var spoken: String {
        let clauses = [
            middle.map { $0.feet(width: .wide) },
            period.map { "at \($0.seconds(width: .wide))" },
            direction.map { "from \($0.spoken())" },
        ].compactMap { $0 }

        guard !clauses.isEmpty else {
            return "wave conditions are unavailable"
        }

        return (["waves are"] + clauses).joined(separator: " ")
    }
}

extension SurfEntry {
    public var spokenSummary: String {
        guard let wind else {
            return "At \(place.name), \(wave.spoken)."
        }

        return "At \(place.name), \(wind.spoken), and \(wave.spoken)."
    }
}
#endif
