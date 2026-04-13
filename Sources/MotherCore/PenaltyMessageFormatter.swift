import Foundation

public enum PenaltyMessageFormatter {
    public static func kakaoMessage(settings: PenaltySettings, task: Task) -> String {
        let partnerName = settings.target.partnerName.isEmpty ? "책임 파트너" : settings.target.partnerName
        return settings.kakaoMessageTemplate
            .replacingOccurrences(of: "{partnerName}", with: partnerName)
            .replacingOccurrences(of: "{taskTitle}", with: task.title)
            .replacingOccurrences(of: "{taskDescription}", with: task.description)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
