import AppKit
import MotherCore

@MainActor
final class SettingsWindowController: NSWindowController {
    private weak var controller: AppController?
    private let partnerNameField = NSTextField(string: "")
    private let kakaoRoomField = NSTextField(string: "")
    private let kakaoTemplateField = NSTextField(string: "")
    private let kakaoStatusLabel = NSTextField(labelWithString: "")
    private let kakaoRoomsLabel = NSTextField(wrappingLabelWithString: "")

    init(controller: AppController) {
        self.controller = controller
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 520, height: 360),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "벌칙 설정"
        super.init(window: window)
        buildUI()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    func render(settings: PenaltySettings, kakaoStatus: KakaoBridgeStatus) {
        partnerNameField.stringValue = settings.target.partnerName
        kakaoRoomField.stringValue = settings.target.kakaoRoomName
        kakaoTemplateField.stringValue = settings.kakaoMessageTemplate
        kakaoStatusLabel.stringValue = kakaoStatus.isInstalled ? "katalk-ax 감지됨: \(kakaoStatus.binaryPath ?? "")" : "katalk-ax 미설치"
        kakaoStatusLabel.textColor = kakaoStatus.isInstalled ? .systemGreen : .systemOrange
        kakaoRoomsLabel.stringValue = kakaoStatus.cachedRooms.isEmpty ? "캐시된 방 없음" : "캐시된 방: \(kakaoStatus.cachedRooms.joined(separator: ", "))"
    }

    private func buildUI() {
        let refreshRoomsButton = NSButton(title: "Kakao 방 새로고침", target: self, action: #selector(handleRefreshRooms))
        let saveButton = NSButton(title: "저장", target: self, action: #selector(handleSave))

        let form = NSGridView(views: [
            [NSTextField(labelWithString: "책임 파트너 이름"), partnerNameField],
            [NSTextField(labelWithString: "Kakao 방 이름"), kakaoRoomField],
            [NSTextField(labelWithString: "Kakao 템플릿"), kakaoTemplateField]
        ])
        form.rowSpacing = 10
        form.columnSpacing = 12

        kakaoRoomsLabel.maximumNumberOfLines = 0
        kakaoRoomsLabel.textColor = .secondaryLabelColor

        let stack = NSStackView(views: [form, kakaoStatusLabel, kakaoRoomsLabel, refreshRoomsButton, saveButton])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        window?.contentView = NSView()
        window?.contentView?.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: window!.contentView!.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: window!.contentView!.trailingAnchor, constant: -20),
            stack.topAnchor.constraint(equalTo: window!.contentView!.topAnchor, constant: 20),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: window!.contentView!.bottomAnchor, constant: -20)
        ])
    }

    @objc private func handleRefreshRooms() {
        controller?.refreshKakaoRooms()
    }

    @objc private func handleSave() {
        controller?.saveSettings(
            PenaltySettings(
                target: PenaltyTarget(
                    partnerName: partnerNameField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines),
                    kakaoRoomName: kakaoRoomField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
                ),
                kakaoMessageTemplate: kakaoTemplateField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            )
        )
        window?.close()
    }
}
