import Foundation

public struct KakaoChatsResponse: Decodable {
    public struct Chat: Decodable {
        public let title: String
    }
    public let chats: [Chat]
}

public enum KakaoBridgeError: Error, LocalizedError {
    case binaryNotFound
    case processFailed(String)

    public var errorDescription: String? {
        switch self {
        case .binaryNotFound:
            return "katalk-ax 실행 파일을 찾지 못했어요. README의 설치 절차를 먼저 완료하세요."
        case .processFailed(let message):
            return message
        }
    }
}

public final class KakaoCLIBridge {
    private let cacheStore: JSONFileStore<[String]>
    private let env: [String: String]

    public init(env: [String: String] = ProcessInfo.processInfo.environment) {
        self.env = env
        self.cacheStore = JSONFileStore(url: MotherPaths.kakaoCacheURL(), fallback: [])
    }

    public func status() -> KakaoBridgeStatus {
        KakaoBridgeStatus(binaryPath: resolveBinaryPath(), cachedRooms: cacheStore.load())
    }

    public func refreshCachedRooms(limit: Int = 40) throws -> [String] {
        let binary = try requiredBinary()
        let output = try run(binary: binary, arguments: ["chats", "--limit", String(limit), "--json"])
        let response = try JSONDecoder().decode(KakaoChatsResponse.self, from: Data(output.utf8))
        let rooms = response.chats.map(\.title)
        try cacheStore.save(rooms)
        return rooms
    }

    public func sendMessage(chatName: String, message: String) throws {
        let binary = try requiredBinary()
        _ = try run(binary: binary, arguments: ["send", "--chat", chatName, "--message", message, "--json"])
    }

    private func requiredBinary() throws -> String {
        guard let binary = resolveBinaryPath() else { throw KakaoBridgeError.binaryNotFound }
        return binary
    }

    private func resolveBinaryPath() -> String? {
        let candidates = [
            env["MOTHER_KATALK_AX_BINARY"],
            "/opt/homebrew/bin/katalk-ax",
            "/usr/local/bin/katalk-ax"
        ].compactMap { $0 }
        return candidates.first(where: { FileManager.default.isExecutableFile(atPath: $0) })
    }

    private func run(binary: String, arguments: [String]) throws -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: binary)
        process.arguments = arguments
        let stdout = Pipe()
        let stderr = Pipe()
        process.standardOutput = stdout
        process.standardError = stderr
        try process.run()
        process.waitUntilExit()
        let output = String(data: stdout.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        let errorText = String(data: stderr.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        guard process.terminationStatus == 0 else {
            throw KakaoBridgeError.processFailed(errorText.isEmpty ? output : errorText)
        }
        return output
    }
}
