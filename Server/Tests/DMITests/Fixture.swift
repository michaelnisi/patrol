import Foundation

enum Fixture {
    static let reading = Data(
        """
        {"type": "FeatureCollection","features": [{"type":"Feature","geometry":{"type":"Point","coordinates":[8.466667219996452,57.050003605894744]},"properties":{"dominant-wave-period":5.038603,"mean-wave-dir":272.0091,"wind-speed":5.28373,"step":"2026-12-05T07:00:00.000Z","significant-wave-height":0.89453524,"wind-dir":200.09665}}]}
        """.utf8)

    static let readingWithNullWind = Data(
        """
        {"type": "FeatureCollection","features": [{"type":"Feature","properties":{"dominant-wave-period":5.0,"mean-wave-dir":272.0,"wind-speed":null,"step":"2026-12-05T07:00:00.000Z","significant-wave-height":0.9,"wind-dir":null}}]}
        """.utf8)

    static let readingWithNullWaves = Data(
        """
        {"type": "FeatureCollection","features": [{"type":"Feature","properties":{"dominant-wave-period":null,"mean-wave-dir":null,"wind-speed":5.0,"step":"2026-12-05T07:00:00.000Z","significant-wave-height":null,"wind-dir":200.0}}]}
        """.utf8)

    static let readingWithoutPeriod = Data(
        """
        {"type": "FeatureCollection","features": [{"type":"Feature","properties":{"mean-wave-dir":272.0,"wind-speed":5.0,"step":"2026-12-05T07:00:00.000Z","significant-wave-height":0.9,"wind-dir":200.0}}]}
        """.utf8)

    static let readingWithoutStep = Data(
        """
        {"type": "FeatureCollection","features": [{"type":"Feature","properties":{"dominant-wave-period":5.0,"mean-wave-dir":272.0,"wind-speed":5.0,"significant-wave-height":0.9,"wind-dir":200.0}}]}
        """.utf8)

    static let readingWithTextValue = Data(
        """
        {"type": "FeatureCollection","features": [{"type":"Feature","properties":{"dominant-wave-period":"five","mean-wave-dir":272.0,"wind-speed":5.0,"step":"2026-12-05T07:00:00.000Z","significant-wave-height":0.9,"wind-dir":200.0}}]}
        """.utf8)

    static let noFeatures = Data(
        """
        {"type": "FeatureCollection","features": []}
        """.utf8)
}
