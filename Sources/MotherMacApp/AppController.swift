import AppKit
import MotherCore

@MainActor
final class AppController {
    private let apiClient = MotherAPIClient()
    private let settingsStore = JSONFileStore(url: MotherPaths.penaltySettingsURL(), fallback: PenaltySettings())
    private let profilesStore = JSONFileStore(url: MotherPaths.penaltyProfilesURL(), fallback: [String: PenaltyProfile]())
    private let triggersStore = JSONFileStore(url: MotherPaths.penaltyTriggersURL(), fallback: [String: PenaltyTriggerRecord]())
    private let kakaoBridge = KakaoCLIBridge()
    private let overlayStormController = OverlayStormController()

    private(set) var tasks: [Task] = []
    private(set) var penaltySettings: PenaltySettings
    private(set) var penaltyProfiles: [String: PenaltyProfile]
    private(set) var triggerRecords: [String: PenaltyTriggerRecord]
    private(set) var kakaoStatus: KakaoBridgeStatus

    private lazy var mainWindowController = MainWindowController(controller: self)
    private lazy var settingsWindowController = SettingsWindowController(controller: self)
    private var overdueWindowController: OverdueWindowController?
    private var refreshTimer: Timer?

    init() {
        self.penaltySettings = settingsStore.load()
        self.penaltyProfiles = profilesStore.load()
        self.triggerRecords = triggersStore.load()
        self.kakaoStatus = kakaoBridge.status()
    }

    func start() {
        mainWindowController.showWindow(nil)
        _Concurrency.Task { await refreshAll() }
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            _Concurrency.Task { await self?.refreshAll() }
        }
    }

    func currentResolution(for task: Task) -> PenaltyResolution {
        PenaltySelector.resolve(task: task, profile: penaltyProfiles[task.id], settings: penaltySettings, kakaoStatus: kakaoStatus)
    }

    func refreshAll() async {
        penaltySettings = settingsStore.load()
        penaltyProfiles = profilesStore.load()
        triggerRecords = triggersStore.load()
        kakaoStatus = kakaoBridge.status()
        do {
            tasks = try await apiClient.loadTasks().sorted { lhs, rhs in
                (lhs.dueDate ?? Int64.max) < (rhs.dueDate ?? Int64.max)
            }
            mainWindowController.render(tasks: tasks, settings: penaltySettings, profiles: penaltyProfiles, kakaoStatus: kakaoStatus)
            evaluateOverdueTasksIfNeeded()
        } catch {
            presentError(error)
        }
    }

    func showSettings() {
        settingsWindowController.render(settings: penaltySettings, kakaoStatus: kakaoStatus)
        settingsWindowController.showWindow(nil)
        settingsWindowController.window?.makeKeyAndOrderFront(nil)
    }

    func saveSettings(_ settings: PenaltySettings) {
        penaltySettings = settings
        try? settingsStore.save(settings)
        _Concurrency.Task { await refreshAll() }
    }

    func refreshKakaoRooms() {
        do {
            _ = try kakaoBridge.refreshCachedRooms()
            kakaoStatus = kakaoBridge.status()
            settingsWindowController.render(settings: penaltySettings, kakaoStatus: kakaoStatus)
            mainWindowController.render(tasks: tasks, settings: penaltySettings, profiles: penaltyProfiles, kakaoStatus: kakaoStatus)
        } catch {
            presentError(error)
        }
    }

    func showEditor(for task: Task?) {
        let controller = TaskEditorWindowController(
            task: task,
            penaltyProfile: task.flatMap { penaltyProfiles[$0.id] },
            penaltySettings: penaltySettings,
            kakaoStatus: kakaoStatus
        ) { [weak self] editedTask, penaltyProfile in
            guard let self else { return }
            penaltyProfiles[penaltyProfile.taskId] = penaltyProfile
            try? profilesStore.save(penaltyProfiles)
            _Concurrency.Task {
                await self.persist(task: editedTask, existing: task)
            }
        }
        mainWindowController.window?.beginSheet(controller.window!, completionHandler: nil)
    }

    func toggleTask(_ task: Task) {
        _Concurrency.Task {
            do {
                tasks = try await apiClient.toggleTaskCompletion(id: task.id)
                triggerRecords.removeValue(forKey: task.id)
                try? triggersStore.save(triggerRecords)
                mainWindowController.render(tasks: tasks, settings: penaltySettings, profiles: penaltyProfiles, kakaoStatus: kakaoStatus)
            } catch {
                presentError(error)
            }
        }
    }

    func deleteTask(_ task: Task) {
        _Concurrency.Task {
            do {
                tasks = try await apiClient.deleteTask(id: task.id)
                mainWindowController.render(tasks: tasks, settings: penaltySettings, profiles: penaltyProfiles, kakaoStatus: kakaoStatus)
            } catch {
                presentError(error)
            }
        }
    }

    func verifyTaskNow(_ task: Task) {
        showOverdueWindow(for: task)
    }

    private func persist(task: Task, existing: Task?) async {
        do {
            if existing == nil {
                tasks = try await apiClient.addTask(task)
            } else {
                tasks = try await apiClient.updateTask(task)
            }
            mainWindowController.render(tasks: tasks, settings: penaltySettings, profiles: penaltyProfiles, kakaoStatus: kakaoStatus)
        } catch {
            presentError(error)
        }
    }

    private func evaluateOverdueTasksIfNeeded() {
        guard overdueWindowController == nil else { return }
        guard let overdue = tasks.first(where: { $0.isOverdue() }) else { return }
        showOverdueWindow(for: overdue)
    }

    private func showOverdueWindow(for task: Task) {
        let resolution = currentResolution(for: task)
        let triggerMessage = triggerPenalty(for: task, resolution: resolution)
        let controller = OverdueWindowController(task: task, resolution: resolution, triggerMessage: triggerMessage) { [weak self] imageURL in
            guard let self else { return }
            _Concurrency.Task { await self.completeVerification(for: task, imageURL: imageURL, resolution: resolution) }
        }
        controller.onDidClose = { [weak self] in
            self?.overdueWindowController = nil
        }
        overdueWindowController = controller
        controller.showWindow(self)
        controller.window?.makeKeyAndOrderFront(self)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func triggerPenalty(for task: Task, resolution: PenaltyResolution) -> String {
        if triggerRecords[task.id]?.penaltyType == resolution.selectedType {
            return "같은 벌칙은 이미 한 번 실행했어요. 인증을 완료하세요."
        }

        let message: String
        switch resolution.selectedType {
        case .proofRequired:
            message = "인증 성공 전까지 완료로 처리되지 않습니다."
        case .accountabilityKakao:
            do {
                try kakaoBridge.sendMessage(chatName: penaltySettings.target.kakaoRoomName, message: PenaltyMessageFormatter.kakaoMessage(settings: penaltySettings, task: task))
                message = "책임 파트너 카카오톡으로 상황을 전송했어요."
            } catch {
                message = error.localizedDescription
            }
        case .screenObscuringOverlay:
            do {
                try overlayStormController.showOverlayStorm()
                message = "GIF overlay를 띄워 화면을 가리고 있어요. 인증 성공 후에만 사라집니다."
            } catch {
                message = error.localizedDescription
            }
        }

        triggerRecords[task.id] = PenaltyTriggerRecord(taskId: task.id, penaltyType: resolution.selectedType)
        try? triggersStore.save(triggerRecords)
        return message
    }

    private func completeVerification(for task: Task, imageURL: URL, resolution: PenaltyResolution) async {
        do {
            let verification = try await apiClient.verifyPhoto(taskId: task.id, task: "\(task.title) \(task.description)", imageURL: imageURL)
            guard verification.verified else {
                overdueWindowController?.updateStatus(verification.message)
                return
            }
            tasks = try await apiClient.toggleTaskCompletion(id: task.id)
            triggerRecords.removeValue(forKey: task.id)
            try? triggersStore.save(triggerRecords)
            overlayStormController.hideOverlayStorm()
            overdueWindowController?.markResolvedAndClose(message: verification.message)
            overdueWindowController = nil
            mainWindowController.render(tasks: tasks, settings: penaltySettings, profiles: penaltyProfiles, kakaoStatus: kakaoStatus)
        } catch {
            overdueWindowController?.updateStatus(error.localizedDescription)
        }
    }

    func overdueWindowDidClose() {
        overdueWindowController = nil
        overlayStormController.hideOverlayStorm()
    }

    private func presentError(_ error: Error) {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "작업 실패"
        alert.informativeText = error.localizedDescription
        alert.beginSheetModal(for: mainWindowController.window!)
    }
}
