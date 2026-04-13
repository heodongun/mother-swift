import Foundation

public enum TaskPriority: String, Codable, CaseIterable {
    case low = "LOW"
    case normal = "NORMAL"
    case high = "HIGH"
}

public struct Task: Codable, Identifiable, Equatable {
    public var id: String
    public var title: String
    public var description: String
    public var dueDate: Int64?
    public var isCompleted: Bool
    public var createdAt: Int64
    public var completedAt: Int64?
    public var priority: TaskPriority
    public var maxEnforcementLevel: Int
    public var estimatedMinutes: Int?

    public init(
        id: String = UUID().uuidString,
        title: String,
        description: String = "",
        dueDate: Int64? = nil,
        isCompleted: Bool = false,
        createdAt: Int64 = Int64(Date().timeIntervalSince1970 * 1000),
        completedAt: Int64? = nil,
        priority: TaskPriority = .normal,
        maxEnforcementLevel: Int = 3,
        estimatedMinutes: Int? = nil
    ) {
        self.id = id
        self.title = title
        self.description = description
        self.dueDate = dueDate
        self.isCompleted = isCompleted
        self.createdAt = createdAt
        self.completedAt = completedAt
        self.priority = priority
        self.maxEnforcementLevel = maxEnforcementLevel
        self.estimatedMinutes = estimatedMinutes
    }

    public func isOverdue(now: Date = Date()) -> Bool {
        guard let dueDate else { return false }
        return !isCompleted && dueDate < Int64(now.timeIntervalSince1970 * 1000)
    }
}
