import Foundation

public enum WireFormat {
    public static func makeEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()

        encoder.outputFormatting = [.sortedKeys]
        encoder.dateEncodingStrategy = .iso8601

        return encoder
    }

    public static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()

        decoder.dateDecodingStrategy = .iso8601

        return decoder
    }
}
