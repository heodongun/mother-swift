import Foundation

public final class JSONFileStore<Value: Codable> {
    private let url: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    private let fallback: Value

    public init(url: URL, fallback: Value) {
        self.url = url
        self.fallback = fallback
        self.encoder = JSONEncoder()
        self.encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        self.encoder.dateEncodingStrategy = .iso8601
        self.decoder = JSONDecoder()
        self.decoder.dateDecodingStrategy = .iso8601
    }

    public func load() -> Value {
        guard let data = try? Data(contentsOf: url) else { return fallback }
        return (try? decoder.decode(Value.self, from: data)) ?? fallback
    }

    public func save(_ value: Value) throws {
        let data = try encoder.encode(value)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url, options: .atomic)
    }
}

public enum MotherPaths {
    public static func appSupportRoot(fileManager: FileManager = .default) -> URL {
        let base = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return base.appendingPathComponent("MotherSwift", isDirectory: true)
    }

    public static func penaltySettingsURL() -> URL {
        appSupportRoot().appendingPathComponent("penalty-settings.json")
    }

    public static func penaltyProfilesURL() -> URL {
        appSupportRoot().appendingPathComponent("penalty-profiles.json")
    }

    public static func penaltyTriggersURL() -> URL {
        appSupportRoot().appendingPathComponent("penalty-triggers.json")
    }

    public static func kakaoCacheURL() -> URL {
        appSupportRoot().appendingPathComponent("kakao-rooms.json")
    }
}
