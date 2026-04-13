import AppKit
import MotherCore

@MainActor
final class OverdueWindowController: NSWindowController, NSWindowDelegate {
    private let statusLabel = NSTextField(wrappingLabelWithString: "")
    private var isResolved = false
    var onDidClose: (() -> Void)?
    private let onVerify: (URL) -> Void

    init(task: Task, resolution: PenaltyResolution, triggerMessage: String, onVerify: @escaping (URL) -> Void) {
        self.onVerify = onVerify
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 480, height: 320),
            styleMask: [.titled],
            backing: .buffered,
            defer: false
        )
        window.title = "긴급 경고"
        super.init(window: window)
        window.delegate = self
        buildUI(task: task, resolution: resolution, triggerMessage: triggerMessage)
        window.standardWindowButton(.closeButton)?.isHidden = true
        window.standardWindowButton(.miniaturizeButton)?.isHidden = true
        window.standardWindowButton(.zoomButton)?.isHidden = true
        window.level = .modalPanel
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    func updateStatus(_ message: String) {
        statusLabel.stringValue = message
    }

    func markResolvedAndClose(message: String) {
        isResolved = true
        statusLabel.stringValue = message
        close()
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        isResolved
    }

    override func close() {
        super.close()
        onDidClose?()
    }

    private func buildUI(task: Task, resolution: PenaltyResolution, triggerMessage: String) {
        let titleLabel = NSTextField(labelWithString: "\(resolution.selectedType.label)")
        titleLabel.font = .systemFont(ofSize: 24, weight: .bold)

        let taskLabel = NSTextField(wrappingLabelWithString: task.title)
        taskLabel.font = .systemFont(ofSize: 18, weight: .semibold)
        let descriptionLabel = NSTextField(wrappingLabelWithString: task.description)
        descriptionLabel.textColor = .secondaryLabelColor
        statusLabel.stringValue = triggerMessage
        statusLabel.maximumNumberOfLines = 0
        statusLabel.textColor = .systemRed

        let verifyButton = NSButton(title: "사진 선택해서 인증", target: self, action: #selector(handleVerify))
        let hintLabel = NSTextField(wrappingLabelWithString: "이 창은 인증 성공 전까지 닫히지 않습니다. 디바이스가 필요한 목표는 자동으로 인증형 벌칙만 사용합니다.")
        hintLabel.textColor = .secondaryLabelColor
        hintLabel.maximumNumberOfLines = 0

        let stack = NSStackView(views: [titleLabel, taskLabel, descriptionLabel, statusLabel, verifyButton, hintLabel])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        window?.contentView = NSView()
        window?.contentView?.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: window!.contentView!.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: window!.contentView!.trailingAnchor, constant: -20),
            stack.centerYAnchor.constraint(equalTo: window!.contentView!.centerYAnchor)
        ])
    }

    @objc private func handleVerify() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.begin { [weak self] response in
            guard response == .OK, let url = panel.url else { return }
            self?.statusLabel.stringValue = "검증 중..."
            self?.onVerify(url)
        }
    }
}
