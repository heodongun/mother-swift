import Foundation

public enum PenaltyType: String, Codable, CaseIterable {
    case proofRequired = "PROOF_REQUIRED"
    case accountabilityKakao = "ACCOUNTABILITY_KAKAO"
    case screenObscuringOverlay = "SCREEN_OBSCURING_OVERLAY"

    public var label: String {
        switch self {
        case .proofRequired: return "인증 고정"
        case .accountabilityKakao: return "책임 파트너 카카오톡"
        case .screenObscuringOverlay: return "화면 가리기"
        }
    }
}

public enum PenaltySelectionMode: String, Codable, CaseIterable {
    case auto = "AUTO"
    case manual = "MANUAL"
}

public enum TaskCategory: String, Codable, CaseIterable {
    case deviceRequired = "DEVICE_REQUIRED"
    case photoVerifiable = "PHOTO_VERIFIABLE"
    case offlinePhysical = "OFFLINE_PHYSICAL"
    case generic = "GENERIC"
}

public struct PenaltyTarget: Codable, Equatable {
    public var partnerName: String
    public var kakaoRoomName: String

    public init(partnerName: String = "", kakaoRoomName: String = "") {
        self.partnerName = partnerName
        self.kakaoRoomName = kakaoRoomName
    }
}

public struct PenaltySettings: Codable, Equatable {
    public static let defaultKakaoTemplate = "[마더] {partnerName}님, \"{taskTitle}\" 작업이 아직 완료되지 않았어요. 지금 확인 부탁드려요."

    public var target: PenaltyTarget
    public var kakaoMessageTemplate: String

    public init(target: PenaltyTarget = PenaltyTarget(), kakaoMessageTemplate: String = PenaltySettings.defaultKakaoTemplate) {
        self.target = target
        self.kakaoMessageTemplate = kakaoMessageTemplate
    }
}

public struct PenaltyProfile: Codable, Equatable {
    public var taskId: String
    public var selectionMode: PenaltySelectionMode
    public var manualPenaltyType: PenaltyType?
    public var updatedAt: Date

    public init(taskId: String, selectionMode: PenaltySelectionMode = .auto, manualPenaltyType: PenaltyType? = nil, updatedAt: Date = Date()) {
        self.taskId = taskId
        self.selectionMode = selectionMode
        self.manualPenaltyType = manualPenaltyType
        self.updatedAt = updatedAt
    }
}

public struct PenaltyRecommendation: Equatable {
    public var category: TaskCategory
    public var type: PenaltyType
    public var reason: String
}

public struct PenaltyResolution: Equatable {
    public var recommendation: PenaltyRecommendation
    public var profile: PenaltyProfile
    public var selectedType: PenaltyType
    public var usingManualOverride: Bool
}

public struct PenaltyTriggerRecord: Codable, Equatable {
    public var taskId: String
    public var penaltyType: PenaltyType
    public var triggeredAt: Date

    public init(taskId: String, penaltyType: PenaltyType, triggeredAt: Date = Date()) {
        self.taskId = taskId
        self.penaltyType = penaltyType
        self.triggeredAt = triggeredAt
    }
}

public struct KakaoBridgeStatus: Equatable {
    public var binaryPath: String?
    public var cachedRooms: [String]

    public init(binaryPath: String? = nil, cachedRooms: [String] = []) {
        self.binaryPath = binaryPath
        self.cachedRooms = cachedRooms
    }

    public var isInstalled: Bool { binaryPath != nil }
}
