import Foundation
import Testing
@testable import MotherCore

struct MotherCoreTests {
    @Test func deviceRequiredTasksAvoidOverlay() {
        let task = Task(title: "코딩 완료하기", description: "리팩토링 마무리")
        let recommendation = PenaltySelector.recommend(task: task, settings: PenaltySettings(), kakaoStatus: KakaoBridgeStatus())
        #expect(recommendation.type == .proofRequired)
        #expect(recommendation.category == .deviceRequired)
    }

    @Test func kakaoTemplateReplacesTokens() {
        let message = PenaltyMessageFormatter.kakaoMessage(
            settings: PenaltySettings(target: PenaltyTarget(partnerName: "민수", kakaoRoomName: "책임방"), kakaoMessageTemplate: "[마더] {partnerName} {taskTitle} {taskDescription}"),
            task: Task(title: "운동", description: "러닝 30분")
        )
        #expect(message == "[마더] 민수 운동 러닝 30분")
    }

    @Test func jsonFileStoreReturnsFallbackWhenMissing() {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let store = JSONFileStore(url: dir.appendingPathComponent("settings.json"), fallback: PenaltySettings())
        let loaded = store.load()
        #expect(loaded == PenaltySettings())
    }

    @Test func kakaoBridgeStatusIsFalseWithoutBinary() {
        let bridge = KakaoCLIBridge(env: [:])
        #expect(bridge.status().isInstalled == false)
    }
}
