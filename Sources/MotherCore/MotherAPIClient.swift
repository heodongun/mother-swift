import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public struct VerificationResult: Equatable {
    public let verified: Bool
    public let message: String
}

@MainActor
public final class MotherAPIClient {
    private let tasksBaseURL: URL
    private let verifyURL: URL
    private let session: URLSession

    public init(
        tasksBaseURL: URL = URL(string: ProcessInfo.processInfo.environment["MOTHER_TASKS_BASE_URL"] ?? "https://heodongun.com/webhook/mother/tasks")!,
        verifyURL: URL = URL(string: ProcessInfo.processInfo.environment["MOTHER_VERIFY_URL"] ?? "https://heodongun.com/webhook/mother/verify-photo")!,
        session: URLSession = .shared
    ) {
        self.tasksBaseURL = tasksBaseURL
        self.verifyURL = verifyURL
        self.session = session
    }

    public func loadTasks() async throws -> [Task] {
        try await requestTasks(path: "list", payload: [:])
    }

    public func addTask(_ task: Task) async throws -> [Task] {
        try await requestTasks(path: "create", payload: ["task": task.payload])
    }

    public func updateTask(_ task: Task) async throws -> [Task] {
        try await requestTasks(path: "update", payload: ["task": task.payload])
    }

    public func deleteTask(id: String) async throws -> [Task] {
        try await requestTasks(path: "delete", payload: ["id": id])
    }

    public func toggleTaskCompletion(id: String) async throws -> [Task] {
        try await requestTasks(path: "toggle", payload: ["id": id])
    }

    public func upsertTask(_ task: Task) async throws -> [Task] {
        try await requestTasks(path: "upsert", payload: ["task": task.payload])
    }

    public func verifyPhoto(taskId: String, task: String, imageURL: URL) async throws -> VerificationResult {
        let imageData = try Data(contentsOf: imageURL)
        let mimeType = imageURL.pathExtension.lowercased() == "png" ? "image/png" : "image/jpeg"
        let boundary = "----MotherSwiftBoundary\(UUID().uuidString)"
        var request = URLRequest(url: verifyURL)
        request.httpMethod = "POST"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        request.httpBody = multipartBody(
            boundary: boundary,
            taskId: taskId,
            task: task,
            filename: imageURL.lastPathComponent,
            mimeType: mimeType,
            imageData: imageData
        )
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        let root = try JSONSerialization.jsonObject(with: data)
        if let array = root as? [[String: Any]], let first = array.first {
            return VerificationResult(
                verified: (first["verified"] as? Bool) == true,
                message: (first["message"] as? String) ?? (first["reason"] as? String) ?? "검증 결과를 확인하세요."
            )
        }
        if let object = root as? [String: Any] {
            return VerificationResult(
                verified: (object["verified"] as? Bool) == true,
                message: (object["message"] as? String) ?? (object["reason"] as? String) ?? "검증 결과를 확인하세요."
            )
        }
        throw URLError(.cannotParseResponse)
    }

    private func requestTasks(path: String, payload: [String: Any]) async throws -> [Task] {
        var request = URLRequest(url: tasksBaseURL.appendingPathComponent(path))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return try decodeTasks(from: data)
    }

    private func decodeTasks(from data: Data) throws -> [Task] {
        let root = try JSONSerialization.jsonObject(with: data)
        let object: [String: Any]
        if let array = root as? [[String: Any]], let first = array.first {
            object = first
        } else if let dict = root as? [String: Any] {
            object = dict
        } else {
            throw URLError(.cannotParseResponse)
        }
        let tasks = (object["tasks"] as? [[String: Any]]) ?? []
        return tasks.map(Task.init(map:))
    }

    private func multipartBody(boundary: String, taskId: String, task: String, filename: String, mimeType: String, imageData: Data) -> Data {
        var data = Data()
        data.appendString("--\(boundary)\r\n")
        data.appendString("Content-Disposition: form-data; name=\"task\"\r\n\r\n")
        data.appendString(task)
        data.appendString("\r\n")
        data.appendString("--\(boundary)\r\n")
        data.appendString("Content-Disposition: form-data; name=\"taskId\"\r\n\r\n")
        data.appendString(taskId)
        data.appendString("\r\n")
        data.appendString("--\(boundary)\r\n")
        data.appendString("Content-Disposition: form-data; name=\"image\"; filename=\"\(filename)\"\r\n")
        data.appendString("Content-Type: \(mimeType)\r\n\r\n")
        data.append(imageData)
        data.appendString("\r\n--\(boundary)--\r\n")
        return data
    }
}

private extension Task {
    init(map: [String: Any]) {
        func int64(_ value: Any?) -> Int64? {
            if let number = value as? NSNumber { return number.int64Value }
            if let string = value as? String { return Int64(string) }
            return nil
        }

        self.init(
            id: (map["id"] as? String) ?? UUID().uuidString,
            title: (map["title"] as? String) ?? "",
            description: (map["description"] as? String) ?? "",
            dueDate: int64(map["dueDate"]),
            isCompleted: (map["isCompleted"] as? Bool) ?? ((map["isCompleted"] as? NSNumber)?.intValue == 1),
            createdAt: int64(map["createdAt"]) ?? Int64(Date().timeIntervalSince1970 * 1000),
            completedAt: int64(map["completedAt"]),
            priority: TaskPriority(rawValue: ((map["priority"] as? String) ?? "NORMAL").uppercased()) ?? .normal,
            maxEnforcementLevel: Int((map["maxEnforcementLevel"] as? NSNumber)?.intValue ?? 3),
            estimatedMinutes: (map["estimatedMinutes"] as? NSNumber)?.intValue
        )
    }

    var payload: [String: Any] {
        [
            "id": id,
            "title": title,
            "description": description,
            "dueDate": dueDate as Any,
            "isCompleted": isCompleted,
            "createdAt": createdAt,
            "completedAt": completedAt as Any,
            "priority": priority.rawValue,
            "maxEnforcementLevel": maxEnforcementLevel,
            "estimatedMinutes": estimatedMinutes as Any
        ]
    }
}

private extension Data {
    mutating func appendString(_ string: String) {
        append(Data(string.utf8))
    }
}
