import AppKit
import MotherCore

@MainActor
final class TaskEditorWindowController: NSWindowController, NSTextFieldDelegate {
    private let titleField = NSTextField(string: "")
    private let descriptionField = NSTextField(string: "")
    private let dueToggle = NSButton(checkboxWithTitle: "마감일 사용", target: nil, action: nil)
    private let dueDatePicker = NSDatePicker()
    private let priorityPopup = NSPopUpButton()
    private let enforcementPopup = NSPopUpButton()
    private let estimatedMinutesField = NSTextField(string: "")
    private let selectionModePopup = NSPopUpButton()
    private let manualPenaltyPopup = NSPopUpButton()
    private let recommendationLabel = NSTextField(labelWithString: "")

    private let initialTask: Task?
    private let initialPenaltyProfile: PenaltyProfile?
    private let penaltySettings: PenaltySettings
    private let kakaoStatus: KakaoBridgeStatus
    private let onSaveHandler: (Task, PenaltyProfile) -> Void

    init(
        task: Task?,
        penaltyProfile: PenaltyProfile?,
        penaltySettings: PenaltySettings,
        kakaoStatus: KakaoBridgeStatus,
        onSave: @escaping (Task, PenaltyProfile) -> Void
    ) {
        self.initialTask = task
        self.initialPenaltyProfile = penaltyProfile
        self.penaltySettings = penaltySettings
        self.kakaoStatus = kakaoStatus
        self.onSaveHandler = onSave

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 460, height: 430),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = task == nil ? "할 일 추가" : "할 일 편집"
        super.init(window: window)
        buildUI()
        populate()
        updateRecommendation()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    private func buildUI() {
        titleField.placeholderString = "제목"
        descriptionField.placeholderString = "설명"
        estimatedMinutesField.placeholderString = "예상 소요 시간(분)"
        titleField.delegate = self
        descriptionField.delegate = self

        dueToggle.target = self
        dueToggle.action = #selector(handleDueToggle)
        dueDatePicker.datePickerElements = [.yearMonthDay, .hourMinute]
        dueDatePicker.datePickerStyle = .textFieldAndStepper
        dueDatePicker.isEnabled = false

        priorityPopup.addItems(withTitles: TaskPriority.allCases.map(\.rawValue))
        enforcementPopup.addItems(withTitles: ["1", "2", "3"])
        selectionModePopup.addItems(withTitles: ["AUTO", "MANUAL"])
        selectionModePopup.target = self
        selectionModePopup.action = #selector(handleSelectionModeChanged)
        manualPenaltyPopup.addItems(withTitles: PenaltyType.allCases.map(\.rawValue))
        manualPenaltyPopup.target = self
        manualPenaltyPopup.action = #selector(handleSelectionModeChanged)

        recommendationLabel.lineBreakMode = .byWordWrapping
        recommendationLabel.maximumNumberOfLines = 0
        recommendationLabel.textColor = .secondaryLabelColor

        let form = NSGridView(views: [
            [NSTextField(labelWithString: "제목"), titleField],
            [NSTextField(labelWithString: "설명"), descriptionField],
            [dueToggle, dueDatePicker],
            [NSTextField(labelWithString: "우선순위"), priorityPopup],
            [NSTextField(labelWithString: "강제 단계"), enforcementPopup],
            [NSTextField(labelWithString: "예상 시간"), estimatedMinutesField],
            [NSTextField(labelWithString: "벌칙 선택"), selectionModePopup],
            [NSTextField(labelWithString: "수동 벌칙"), manualPenaltyPopup]
        ])
        form.rowSpacing = 10
        form.columnSpacing = 12

        let cancelButton = NSButton(title: "취소", target: self, action: #selector(handleCancel))
        let saveButton = NSButton(title: "저장", target: self, action: #selector(handleSave))
        let buttons = NSStackView(views: [NSView(), cancelButton, saveButton])
        buttons.orientation = .horizontal
        buttons.spacing = 8

        let stack = NSStackView(views: [form, recommendationLabel, buttons])
        stack.orientation = .vertical
        stack.spacing = 16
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

    private func populate() {
        titleField.stringValue = initialTask?.title ?? ""
        descriptionField.stringValue = initialTask?.description ?? ""
        if let dueDate = initialTask?.dueDate {
            dueToggle.state = .on
            dueDatePicker.isEnabled = true
            dueDatePicker.dateValue = Date(timeIntervalSince1970: TimeInterval(dueDate) / 1000)
        }
        priorityPopup.selectItem(withTitle: initialTask?.priority.rawValue ?? TaskPriority.normal.rawValue)
        enforcementPopup.selectItem(withTitle: String(initialTask?.maxEnforcementLevel ?? 3))
        estimatedMinutesField.stringValue = initialTask?.estimatedMinutes.map(String.init) ?? ""
        selectionModePopup.selectItem(withTitle: initialPenaltyProfile?.selectionMode.rawValue ?? PenaltySelectionMode.auto.rawValue)
        manualPenaltyPopup.selectItem(withTitle: initialPenaltyProfile?.manualPenaltyType?.rawValue ?? PenaltyType.proofRequired.rawValue)
        manualPenaltyPopup.isEnabled = selectionModePopup.titleOfSelectedItem == PenaltySelectionMode.manual.rawValue
    }

    func controlTextDidChange(_ obj: Notification) {
        updateRecommendation()
    }

    @objc private func handleDueToggle() {
        dueDatePicker.isEnabled = dueToggle.state == .on
    }

    @objc private func handleSelectionModeChanged() {
        manualPenaltyPopup.isEnabled = selectionModePopup.titleOfSelectedItem == PenaltySelectionMode.manual.rawValue
        updateRecommendation()
    }

    @objc private func handleCancel() {
        closeSheet()
    }

    @objc private func handleSave() {
        let title = titleField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }
        let description = descriptionField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        let priority = TaskPriority(rawValue: priorityPopup.titleOfSelectedItem ?? TaskPriority.normal.rawValue) ?? .normal
        let maxLevel = Int(enforcementPopup.titleOfSelectedItem ?? "3") ?? 3
        let estimatedMinutes = Int(estimatedMinutesField.stringValue)
        let dueDate = dueToggle.state == .on ? Int64(dueDatePicker.dateValue.timeIntervalSince1970 * 1000) : nil
        let task = Task(
            id: initialTask?.id ?? UUID().uuidString,
            title: title,
            description: description,
            dueDate: dueDate,
            isCompleted: initialTask?.isCompleted ?? false,
            createdAt: initialTask?.createdAt ?? Int64(Date().timeIntervalSince1970 * 1000),
            completedAt: initialTask?.completedAt,
            priority: priority,
            maxEnforcementLevel: maxLevel,
            estimatedMinutes: estimatedMinutes
        )
        let profile = PenaltyProfile(
            taskId: task.id,
            selectionMode: PenaltySelectionMode(rawValue: selectionModePopup.titleOfSelectedItem ?? PenaltySelectionMode.auto.rawValue) ?? .auto,
            manualPenaltyType: selectionModePopup.titleOfSelectedItem == PenaltySelectionMode.manual.rawValue
                ? PenaltyType(rawValue: manualPenaltyPopup.titleOfSelectedItem ?? PenaltyType.proofRequired.rawValue)
                : nil
        )
        onSaveHandler(task, profile)
        closeSheet()
    }

    private func closeSheet() {
        if let sheetParent = window?.sheetParent, let window {
            sheetParent.endSheet(window)
        }
        window?.close()
    }

    private func updateRecommendation() {
        let draftTask = Task(
            id: initialTask?.id ?? "draft",
            title: titleField.stringValue.isEmpty ? "임시 제목" : titleField.stringValue,
            description: descriptionField.stringValue,
            dueDate: dueToggle.state == .on ? Int64(dueDatePicker.dateValue.timeIntervalSince1970 * 1000) : nil,
            priority: TaskPriority(rawValue: priorityPopup.titleOfSelectedItem ?? TaskPriority.normal.rawValue) ?? .normal,
            maxEnforcementLevel: Int(enforcementPopup.titleOfSelectedItem ?? "3") ?? 3,
            estimatedMinutes: Int(estimatedMinutesField.stringValue)
        )
        let recommendation = PenaltySelector.recommend(task: draftTask, settings: penaltySettings, kakaoStatus: kakaoStatus)
        recommendationLabel.stringValue = "자동 추천: \(recommendation.type.label) · \(recommendation.reason)"
    }
}
