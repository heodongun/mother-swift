import AppKit
import MotherCore

@MainActor
final class MainWindowController: NSWindowController {
    private let contentController: MainViewController

    init(controller: AppController) {
        self.contentController = MainViewController(controller: controller)
        let window = NSWindow(contentViewController: contentController)
        window.title = "마더"
        window.setContentSize(NSSize(width: 980, height: 760))
        window.center()
        super.init(window: window)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    func render(tasks: [Task], settings: PenaltySettings, profiles: [String: PenaltyProfile], kakaoStatus: KakaoBridgeStatus) {
        contentController.render(tasks: tasks, settings: settings, profiles: profiles, kakaoStatus: kakaoStatus)
    }
}

@MainActor
private final class MainViewController: NSViewController {
    private weak var controller: AppController?
    private let headerLabel = NSTextField(labelWithString: "마더")
    private let subtitleLabel = NSTextField(labelWithString: "미루지 않게, 환경이 도와줘요")
    private let summaryLabel = NSTextField(labelWithString: "로딩 중...")
    private let scrollView = NSScrollView()
    private let stackView = NSStackView()

    init(controller: AppController) {
        self.controller = controller
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override func loadView() {
        view = NSView()
        view.wantsLayer = true
        view.layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor
        buildUI()
    }

    func render(tasks: [Task], settings: PenaltySettings, profiles: [String: PenaltyProfile], kakaoStatus: KakaoBridgeStatus) {
        summaryLabel.stringValue = "총 \(tasks.count)개 · 완료 \(tasks.filter(\.isCompleted).count)개 · overdue \(tasks.filter { $0.isOverdue() }.count)개"
        stackView.arrangedSubviews.forEach { subview in
            stackView.removeArrangedSubview(subview)
            subview.removeFromSuperview()
        }
        for task in tasks {
            let resolution = PenaltySelector.resolve(task: task, profile: profiles[task.id], settings: settings, kakaoStatus: kakaoStatus)
            let row = TaskRowView(task: task, resolution: resolution)
            row.onEdit = { [weak self] in self?.controller?.showEditor(for: task) }
            row.onDelete = { [weak self] in self?.controller?.deleteTask(task) }
            row.onToggle = { [weak self] in self?.controller?.toggleTask(task) }
            row.onVerify = { [weak self] in self?.controller?.verifyTaskNow(task) }
            stackView.addArrangedSubview(row)
        }
        if tasks.isEmpty {
            let empty = NSTextField(labelWithString: "할 일이 없어요. 상단의 추가 버튼으로 첫 작업을 만드세요.")
            empty.textColor = .secondaryLabelColor
            stackView.addArrangedSubview(empty)
        }
    }

    private func buildUI() {
        headerLabel.font = .systemFont(ofSize: 28, weight: .bold)
        subtitleLabel.font = .systemFont(ofSize: 13)
        subtitleLabel.textColor = .secondaryLabelColor
        summaryLabel.font = .systemFont(ofSize: 12)
        summaryLabel.textColor = .secondaryLabelColor

        let addButton = NSButton(title: "추가", target: self, action: #selector(handleAdd))
        let refreshButton = NSButton(title: "새로고침", target: self, action: #selector(handleRefresh))
        let settingsButton = NSButton(title: "설정", target: self, action: #selector(handleSettings))
        addButton.bezelStyle = .rounded
        refreshButton.bezelStyle = .rounded
        settingsButton.bezelStyle = .rounded

        let headerStack = NSStackView(views: [headerLabel, subtitleLabel, summaryLabel])
        headerStack.orientation = .vertical
        headerStack.alignment = .leading
        headerStack.spacing = 4

        let actionsStack = NSStackView(views: [addButton, refreshButton, settingsButton])
        actionsStack.orientation = .horizontal
        actionsStack.spacing = 8

        let topRow = NSStackView(views: [headerStack, NSView(), actionsStack])
        topRow.orientation = .horizontal
        topRow.alignment = .centerY

        stackView.orientation = .vertical
        stackView.alignment = .leading
        stackView.spacing = 12
        stackView.translatesAutoresizingMaskIntoConstraints = false

        scrollView.documentView = stackView
        scrollView.hasVerticalScroller = true
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.drawsBackground = false

        let root = NSStackView(views: [topRow, scrollView])
        root.orientation = .vertical
        root.spacing = 16
        root.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(root)

        NSLayoutConstraint.activate([
            root.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            root.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            root.topAnchor.constraint(equalTo: view.topAnchor, constant: 20),
            root.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -20),
            stackView.widthAnchor.constraint(equalTo: scrollView.contentView.widthAnchor)
        ])
    }

    @objc private func handleAdd() {
        controller?.showEditor(for: nil)
    }

    @objc private func handleRefresh() {
        _Concurrency.Task { await controller?.refreshAll() }
    }

    @objc private func handleSettings() {
        controller?.showSettings()
    }
}

@MainActor
private final class TaskRowView: NSBox {
    var onEdit: (() -> Void)?
    var onDelete: (() -> Void)?
    var onToggle: (() -> Void)?
    var onVerify: (() -> Void)?

    init(task: Task, resolution: PenaltyResolution) {
        super.init(frame: .zero)
        boxType = .custom
        borderType = .lineBorder
        cornerRadius = 14
        borderColor = task.isOverdue() ? .systemRed : .separatorColor
        fillColor = task.isCompleted ? NSColor.controlBackgroundColor : NSColor.windowBackgroundColor
        contentViewMargins = NSSize(width: 14, height: 14)

        let titleLabel = NSTextField(labelWithString: task.title)
        titleLabel.font = .systemFont(ofSize: 16, weight: .semibold)
        let descLabel = NSTextField(wrappingLabelWithString: task.description)
        descLabel.textColor = .secondaryLabelColor
        let metaLabel = NSTextField(labelWithString: metaText(for: task))
        metaLabel.font = .systemFont(ofSize: 12)
        metaLabel.textColor = .secondaryLabelColor
        let penaltyLabel = NSTextField(labelWithString: "벌칙: \(resolution.selectedType.label) · \(resolution.recommendation.reason)")
        penaltyLabel.font = .systemFont(ofSize: 12, weight: .medium)
        penaltyLabel.textColor = .systemBlue

        let completeButton = NSButton(title: task.isCompleted ? "되돌리기" : "완료", target: self, action: #selector(handleToggle))
        let editButton = NSButton(title: "편집", target: self, action: #selector(handleEdit))
        let deleteButton = NSButton(title: "삭제", target: self, action: #selector(handleDelete))
        let verifyButton = NSButton(title: "인증", target: self, action: #selector(handleVerify))
        verifyButton.isHidden = task.isCompleted

        let buttons = NSStackView(views: [verifyButton, completeButton, editButton, deleteButton])
        buttons.orientation = .horizontal
        buttons.spacing = 8

        let body = NSStackView(views: [titleLabel, descLabel, metaLabel, penaltyLabel, buttons])
        body.orientation = .vertical
        body.alignment = .leading
        body.spacing = 6
        contentView = body
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    @objc private func handleEdit() { onEdit?() }
    @objc private func handleDelete() { onDelete?() }
    @objc private func handleToggle() { onToggle?() }
    @objc private func handleVerify() { onVerify?() }

    private func metaText(for task: Task) -> String {
        var parts = [task.priority.rawValue]
        if let dueDate = task.dueDate {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "ko_KR")
            formatter.dateFormat = "M월 d일 HH:mm"
            parts.append(formatter.string(from: Date(timeIntervalSince1970: TimeInterval(dueDate) / 1000)))
        }
        if let estimatedMinutes = task.estimatedMinutes {
            parts.append("예상 \(estimatedMinutes)분")
        }
        return parts.joined(separator: " · ")
    }
}
