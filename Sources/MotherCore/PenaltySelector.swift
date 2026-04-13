import Foundation

public enum PenaltySelector {
    private static let deviceRequiredKeywords = [
        "코딩", "개발", "프로그래밍", "디버깅", "리팩토링", "문서", "조사", "공부", "강의",
        "coding", "development", "debug", "study", "research", "docs", "documentation"
    ]
    private static let photoKeywords = [
        "운동", "러닝", "산책", "설거지", "청소", "빨래", "정리", "요리", "식사", "스트레칭",
        "workout", "run", "walk", "clean", "laundry", "cook", "meal", "dish"
    ]
    private static let offlineKeywords = [
        "회의", "미팅", "연습", "준비", "숙제", "운동", "장보기", "외출", "meeting", "practice", "prep", "shopping"
    ]

    public static func classify(task: Task) -> TaskCategory {
        let haystack = "\(task.title) \(task.description)".lowercased()
        if deviceRequiredKeywords.contains(where: haystack.contains) { return .deviceRequired }
        if photoKeywords.contains(where: haystack.contains) { return .photoVerifiable }
        if offlineKeywords.contains(where: haystack.contains) { return .offlinePhysical }
        return .generic
    }

    public static func recommend(task: Task, settings: PenaltySettings, kakaoStatus: KakaoBridgeStatus) -> PenaltyRecommendation {
        let category = classify(task: task)
        switch category {
        case .deviceRequired:
            return PenaltyRecommendation(category: category, type: .proofRequired, reason: "디바이스가 필요한 목표라 화면 가리기 벌칙을 제외하고 인증형으로 고정했어요.")
        case .photoVerifiable:
            return PenaltyRecommendation(category: category, type: .proofRequired, reason: "사진 검증이 가능한 작업이라 인증형 벌칙이 가장 직접적이에요.")
        case .offlinePhysical, .generic:
            if !settings.target.kakaoRoomName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && kakaoStatus.isInstalled {
                return PenaltyRecommendation(category: category, type: .accountabilityKakao, reason: "책임 파트너에게 카카오톡으로 즉시 상황을 공유해요.")
            }
            return PenaltyRecommendation(category: category, type: .screenObscuringOverlay, reason: "외부 메신저가 준비되지 않아 화면 가리기 벌칙으로 집중을 끊어요.")
        }
    }

    public static func resolve(task: Task, profile: PenaltyProfile?, settings: PenaltySettings, kakaoStatus: KakaoBridgeStatus) -> PenaltyResolution {
        let recommendation = recommend(task: task, settings: settings, kakaoStatus: kakaoStatus)
        let safeProfile = profile ?? PenaltyProfile(taskId: task.id)
        let selectedType = (safeProfile.selectionMode == .manual ? safeProfile.manualPenaltyType : nil) ?? recommendation.type
        return PenaltyResolution(
            recommendation: recommendation,
            profile: safeProfile,
            selectedType: selectedType,
            usingManualOverride: safeProfile.selectionMode == .manual && safeProfile.manualPenaltyType != nil
        )
    }
}
