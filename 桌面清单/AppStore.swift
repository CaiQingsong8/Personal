import AppKit
import Foundation
import UniformTypeIdentifiers
import UserNotifications

@MainActor
final class AppStore: ObservableObject {
    static let shared = AppStore()

    @Published private(set) var tasks: [TodoItem] = []
    @Published private(set) var calendarSchedules: [CalendarSchedule] = []
    @Published private(set) var reminderItems: [ReminderItem] = []
    @Published private(set) var focusRecords: [FocusRecord] = []
    @Published private(set) var pendingCalendarDeletions: [PendingCalendarDeletion] = []
    @Published private(set) var pendingReminderDeletions: [PendingReminderDeletion] = []
    @Published private(set) var pendingGoogleTaskDeletions: [UUID] = []
    @Published private(set) var dataLoadError: String?

    @Published var selectedDate: Date = Date().startOfDay
    @Published var selectedTab: AppTab = .tasks
    @Published var displayedMonth: Date = Date().startOfDay
    @Published var todaySection: TodaySection = .tasks
    private var lastRollover = DailyRollover.periodStart(at: Date())

    @Published var sessionLength: Int = 25 * 60
    @Published var remainingSeconds: Int = 25 * 60
    @Published var isTimerRunning = false
    @Published var timerTaskID: UUID?

    private var timer: Timer?
    private var timerEndDate: Date?
    private var sessionStartedAt: Date?
    private var persistenceBlockedByDecodeFailure = false

    private var persistenceBlockedError: NSError {
        NSError(
            domain: "DeskFlow.Persistence",
            code: 1,
            userInfo: [NSLocalizedDescriptionKey: "现有数据文件读取失败，为防止覆盖原数据已锁定保存。请先打开数据目录检查 data.json。"]
        )
    }

    private let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }()

    private let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()

    private init() {
        load()
        restoreTimerIfNeeded()
    }

    deinit {
        timer?.invalidate()
    }

    func showDay(_ date: Date, section: TodaySection) {
        selectedDate = Calendar.current.startOfDay(for: date)
        todaySection = section
        selectedTab = .tasks
    }

    func refreshDayIfNeeded(now: Date = Date()) {
        let period = DailyRollover.periodStart(at: now)
        guard period > lastRollover else { return }
        lastRollover = period
        displayedMonth = Calendar.current.startOfDay(for: now)
        showDay(now, section: .tasks)
    }

    var dataDirectory: URL {
        if let override = ProcessInfo.processInfo.environment["DESKFLOW_DATA_DIR"], !override.isEmpty {
            return URL(fileURLWithPath: override, isDirectory: true)
        }
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("DeskFlow", isDirectory: true)
    }

    var dataFile: URL { dataDirectory.appendingPathComponent("data.json") }

    var timerTaskTitle: String {
        guard let id = timerTaskID else { return "未绑定任务" }
        return tasks.first(where: { $0.id == id })?.title
            ?? reminderItems.first(where: { $0.id == id })?.title
            ?? calendarSchedules.first(where: { $0.id == id })?.title
            ?? "未绑定任务"
    }

    var elapsedSeconds: Int {
        max(0, sessionLength - remainingSeconds)
    }

    func tasks(on date: Date) -> [TodoItem] {
        tasks
            .filter { Calendar.current.isDate($0.dueDate, inSameDayAs: date) }
            .sorted(by: TaskPlanner.earlier)
    }

    func reminderItems(on date: Date) -> [ReminderItem] {
        reminderItems
            .filter { Calendar.current.isDate($0.dueDate, inSameDayAs: date) }
            .sorted {
                if $0.isCompleted != $1.isCompleted { return !$0.isCompleted }
                return $0.dueDate < $1.dueDate
            }
    }

    func addTask(title: String, dueDate: Date? = nil, explicitStart: Date? = nil, duration: TimeInterval = TaskScheduleDefaults.durationSeconds) {
        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        let taskDate = dueDate ?? selectedDate
        let item = TodoItem(title: clean, dueDate: explicitStart ?? taskDate, hasSpecificTime: true,
                            calendarDurationSeconds: duration, localUpdatedAt: Date())
        TaskPlanner.add(item, explicit: explicitStart != nil, to: &tasks, now: Date())
        TaskPlanner.renumber(&tasks)
        if let actualDay = tasks.last?.dueDate.startOfDay, actualDay != taskDate.startOfDay { selectedDate = actualDay }
        save()
    }

    func updateTask(_ task: TodoItem) {
        guard let index = tasks.firstIndex(where: { $0.id == task.id }) else { return }
        let completionChanged = task.isCompleted != tasks[index].isCompleted
        var updated = task
        if updated.hasSpecificTime == true {
            updated.dueDate = TaskScheduleDefaults.outsideLunch(updated.dueDate)
        }
        updated.localUpdatedAt = Date()
        tasks[index] = updated
        if completionChanged { TaskPlanner.reorderCompletion(&tasks, on: updated.dueDate) }
        TaskPlanner.renumber(&tasks)
        save()
    }

    func toggleTask(_ task: TodoItem) {
        guard var current = tasks.first(where: { $0.id == task.id }) else { return }
        current.isCompleted.toggle()
        current.completedAt = current.isCompleted ? Date() : nil
        updateTask(current)
    }

    func moveUnfinished(on day: Date) throws -> DateInterval? {
        guard !persistenceBlockedByDecodeFailure else { throw persistenceBlockedError }
        let moving = tasks(on: day).filter { !$0.isCompleted }
        guard !moving.isEmpty else { return nil }
        let ids = Set(moving.map(\.id))
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: day.startOfDay)!
        var snapshot = currentPersistedData()
        snapshot.tasks.removeAll { ids.contains($0.id) }
        guard TaskPlanner.place(moving, on: tomorrow, into: &snapshot.tasks, for: .carryOver) else {
            throw NSError(domain: "DeskFlow.Schedule", code: 1, userInfo: [NSLocalizedDescriptionKey: "次日无法排下全部任务。请先调整时长或移走部分任务。"])
        }
        TaskPlanner.renumber(&snapshot.tasks)
        try FileManager.default.createDirectory(at: dataDirectory, withIntermediateDirectories: true)
        try encoder.encode(snapshot).write(to: dataFile, options: .atomic)
        tasks = snapshot.tasks
        showDay(tomorrow, section: .tasks)
        return DateInterval(start: day.startOfDay, end: Calendar.current.date(byAdding: .day, value: 1, to: tomorrow)!)
    }

    func moveHistoricalTasks(on day: Date, now: Date = Date()) throws -> DateInterval? {
        guard !persistenceBlockedByDecodeFailure else { throw persistenceBlockedError }
        let moving = tasks(on: day).filter { !$0.isCompleted }
        guard !moving.isEmpty else { return nil }
        let ids = Set(moving.map(\.id))
        let today = now.startOfDay
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: today)!
        var snapshot = currentPersistedData()
        snapshot.tasks.removeAll { ids.contains($0.id) }
        var useTomorrow = false
        var earliestStart = now
        for task in moving {
            if !useTomorrow && TaskPlanner.placeInRemainingDay(task, on: today, now: earliestStart, into: &snapshot.tasks) {
                earliestStart = TaskPlanner.end(snapshot.tasks.last!)
                continue
            }
            useTomorrow = true
            guard TaskPlanner.place([task], on: tomorrow, into: &snapshot.tasks, for: .lateAddition) else {
                throw NSError(domain: "DeskFlow.Schedule", code: 2, userInfo: [NSLocalizedDescriptionKey: "明天无法排下全部任务，请先调整任务时长或明天的排期。"])
            }
        }
        TaskPlanner.renumber(&snapshot.tasks)
        try FileManager.default.createDirectory(at: dataDirectory, withIntermediateDirectories: true)
        try encoder.encode(snapshot).write(to: dataFile, options: .atomic)
        tasks = snapshot.tasks
        showDay(today, section: .tasks)
        return DateInterval(start: day.startOfDay, end: Calendar.current.date(byAdding: .day, value: 1, to: tomorrow)!)
    }

    func moveHistoricalReminders(on day: Date, to destination: Date, now: Date = Date()) throws -> Set<UUID> {
        guard !persistenceBlockedByDecodeFailure else { throw persistenceBlockedError }
        let ids = Set(reminderItems(on: day).filter { !$0.isCompleted }.map(\.id))
        guard !ids.isEmpty else { return ids }
        var snapshot = currentPersistedData()
        for index in snapshot.reminderItems.indices where ids.contains(snapshot.reminderItems[index].id) {
            let old = snapshot.reminderItems[index]
            if old.hasSpecificTime == true {
                let components = Calendar.current.dateComponents([.hour, .minute], from: old.dueDate)
                var date = Calendar.current.date(bySettingHour: components.hour ?? 9, minute: components.minute ?? 0, second: 0, of: destination)!
                if date <= now && Calendar.current.isDate(destination, inSameDayAs: now) {
                    let midnight = Calendar.current.startOfDay(for: now)
                    let halfHours = floor(now.timeIntervalSince(midnight) / 1800) + 1
                    date = midnight.addingTimeInterval(halfHours * 1800)
                }
                snapshot.reminderItems[index].dueDate = date
            } else {
                snapshot.reminderItems[index].dueDate = destination.startOfDay
            }
            snapshot.reminderItems[index].localUpdatedAt = now
        }
        try FileManager.default.createDirectory(at: dataDirectory, withIntermediateDirectories: true)
        try encoder.encode(snapshot).write(to: dataFile, options: .atomic)
        reminderItems = snapshot.reminderItems
        for item in reminderItems where ids.contains(item.id) { updateReminderNotification(item) }
        showDay(destination, section: .reminders)
        return ids
    }

    func recordReminderLink(id: UUID, itemID: String?, externalID: String?, listID: String?, at date: Date) {
        guard let index = reminderItems.firstIndex(where: { $0.id == id }) else { return }
        reminderItems[index].reminderCalendarItemIdentifier = itemID
        reminderItems[index].reminderCalendarItemExternalIdentifier = externalID
        reminderItems[index].reminderListIdentifier = listID
        reminderItems[index].reminderSyncedAt = date
        save()
    }

    func recordTaskCalendarLink(id: UUID, eventID: String?, externalID: String?, calendarID: String) {
        guard let index = tasks.firstIndex(where: { $0.id == id }) else { return }
        tasks[index].calendarEventIdentifier = eventID
        tasks[index].calendarEventExternalIdentifier = externalID
        tasks[index].calendarIdentifier = calendarID
        tasks[index].calendarSyncedAt = Date()
        save()
    }

    func addReminderItem(title: String, dueDate: Date? = nil, hasSpecificTime: Bool = false) {
        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        let date = dueDate ?? selectedDate
        let item = ReminderItem(title: clean, dueDate: hasSpecificTime ? date : date.startOfDay, createdAt: Date(), hasSpecificTime: hasSpecificTime)
        reminderItems.append(item)
        updateReminderNotification(item)
        save()
    }

    func updateReminderItem(_ item: ReminderItem) {
        guard let index = reminderItems.firstIndex(where: { $0.id == item.id }) else { return }
        var updated = item
        updated.localUpdatedAt = Date()
        reminderItems[index] = updated
        updateReminderNotification(updated)
        save()
    }

    func toggleReminderItem(_ item: ReminderItem) {
        guard let index = reminderItems.firstIndex(where: { $0.id == item.id }) else { return }
        reminderItems[index].isCompleted.toggle()
        reminderItems[index].completedAt = reminderItems[index].isCompleted ? Date() : nil
        reminderItems[index].localUpdatedAt = Date()
        updateReminderNotification(reminderItems[index])
        save()
    }

    func deleteReminderItem(_ item: ReminderItem) { deleteReminderItems(ids: [item.id]) }

    func deleteReminderItems(ids: Set<UUID>) {
        guard !ids.isEmpty else { return }
        for item in reminderItems where ids.contains(item.id) {
            removeReminderNotification(item.id)
            if item.googleTaskSyncedAt != nil, !pendingGoogleTaskDeletions.contains(item.id) {
                pendingGoogleTaskDeletions.append(item.id)
            }
            if item.reminderCalendarItemIdentifier != nil || item.reminderCalendarItemExternalIdentifier != nil || item.reminderListIdentifier != nil,
               !pendingReminderDeletions.contains(where: { $0.taskID == item.id }) {
                pendingReminderDeletions.append(PendingReminderDeletion(
                    taskID: item.id,
                    itemIdentifier: item.reminderCalendarItemIdentifier,
                    externalIdentifier: item.reminderCalendarItemExternalIdentifier,
                    listIdentifier: item.reminderListIdentifier
                ))
            }
        }
        reminderItems.removeAll { ids.contains($0.id) }
        if let timerTaskID, ids.contains(timerTaskID) { self.timerTaskID = nil }
        save()
    }

    func deleteCalendarSchedules(ids: Set<UUID>) {
        guard !ids.isEmpty else { return }
        for schedule in calendarSchedules where ids.contains(schedule.id) {
            if schedule.calendarEventIdentifier != nil || schedule.calendarEventExternalIdentifier != nil || schedule.calendarIdentifier != nil,
               !pendingCalendarDeletions.contains(where: { $0.taskID == schedule.id }) {
                pendingCalendarDeletions.append(PendingCalendarDeletion(
                    taskID: schedule.id,
                    eventIdentifier: schedule.calendarEventIdentifier,
                    externalIdentifier: schedule.calendarEventExternalIdentifier,
                    calendarIdentifier: schedule.calendarIdentifier,
                    kind: .schedule
                ))
            }
        }
        calendarSchedules.removeAll { ids.contains($0.id) }
        save()
    }

    func applyCalendarSchedules(_ schedules: [CalendarSchedule]) {
        calendarSchedules = schedules
        save()
    }

    func applyTasks(_ tasks: [TodoItem]) {
        self.tasks = tasks
        save()
    }

    func updateCalendarSchedule(_ schedule: CalendarSchedule) {
        guard let index = calendarSchedules.firstIndex(where: { $0.id == schedule.id }) else { return }
        var updated = schedule
        updated.localUpdatedAt = Date()
        calendarSchedules[index] = updated
        save()
    }

    func deleteTask(_ task: TodoItem) {
        deleteTasks(ids: [task.id])
    }

    func deleteTasks(ids: Set<UUID>) {
        guard !ids.isEmpty else { return }
        for task in tasks where ids.contains(task.id) {
            if task.calendarEventIdentifier != nil || task.calendarEventExternalIdentifier != nil || task.calendarIdentifier != nil,
               !pendingCalendarDeletions.contains(where: { $0.taskID == task.id }) {
                pendingCalendarDeletions.append(PendingCalendarDeletion(
                    taskID: task.id,
                    eventIdentifier: task.calendarEventIdentifier,
                    externalIdentifier: task.calendarEventExternalIdentifier,
                    calendarIdentifier: task.calendarIdentifier,
                    kind: .task
                ))
            }
        }
        tasks.removeAll { ids.contains($0.id) }
        TaskPlanner.renumber(&tasks)
        if let timerTaskID, ids.contains(timerTaskID) { self.timerTaskID = nil }
        save()
    }

    func finishCalendarDeletion(taskID: UUID) {
        pendingCalendarDeletions.removeAll { $0.taskID == taskID }
        save()
    }

    func finishReminderDeletion(taskID: UUID) {
        pendingReminderDeletions.removeAll { $0.taskID == taskID }
        save()
    }

    func markReminderGoogleTasksSynced(
        ids: Set<UUID>,
        deletedIDs: Set<UUID>,
        remoteUpdatedAtByID: [UUID: String] = [:],
        at date: Date
    ) {
        for index in reminderItems.indices where ids.contains(reminderItems[index].id) {
            reminderItems[index].googleTaskSyncedAt = date
            if let remoteUpdated = remoteUpdatedAtByID[reminderItems[index].id] {
                reminderItems[index].googleTaskRemoteUpdatedAt = remoteUpdated
            }
        }
        if !deletedIDs.isEmpty {
            pendingGoogleTaskDeletions.removeAll { deletedIDs.contains($0) }
        }
        save()
    }

    @discardableResult
    func applyGoogleTaskUpdates(
        _ remoteItems: [GoogleTaskPullItem],
        importNewItems: Bool,
        at now: Date = Date()
    ) -> (imported: Int, updated: Int) {
        var imported = 0
        var updated = 0
        var touched = false
        var blockedIDs = Set(pendingGoogleTaskDeletions).union(pendingReminderDeletions.map(\.taskID))
        var existingByID: [UUID: Int] = [:]
        for (index, item) in reminderItems.enumerated() {
            existingByID[item.id] = index
        }

        for remote in remoteItems {
            let parsedID = remote.deskFlowID.flatMap(UUID.init(uuidString:))
            if let id = parsedID, let index = existingByID[id] {
                var item = reminderItems[index]
                if !remote.updatedAt.isEmpty, item.googleTaskRemoteUpdatedAt == remote.updatedAt {
                    continue
                }
                let remoteTime = Self.parseISODate(remote.updatedAt) ?? now
                let localTime = item.localUpdatedAt ?? item.createdAt
                let lastSynced = item.googleTaskSyncedAt ?? .distantPast
                // If edited locally after the last sync, keep local unless remote is strictly newer.
                if localTime > lastSynced && localTime >= remoteTime {
                    continue
                }

                var changed = false
                let cleanTitle = remote.title.trimmingCharacters(in: .whitespacesAndNewlines)
                if !cleanTitle.isEmpty && item.title != cleanTitle {
                    item.title = cleanTitle
                    changed = true
                }
                if item.notes != remote.notes {
                    item.notes = remote.notes
                    changed = true
                }
                if let dueDay = remote.dueDay, let mergedDate = Self.mergeGoogleTaskDay(dueDay, onto: item) {
                    if item.dueDate != mergedDate {
                        item.dueDate = mergedDate
                        changed = true
                    }
                }
                if item.isCompleted != remote.isCompleted {
                    item.isCompleted = remote.isCompleted
                    item.completedAt = remote.isCompleted ? (Self.parseISODate(remote.completedAt ?? "") ?? remoteTime) : nil
                    changed = true
                }

                item.googleTaskSyncedAt = now
                if !remote.updatedAt.isEmpty {
                    item.googleTaskRemoteUpdatedAt = remote.updatedAt
                }
                touched = true
                if changed {
                    item.localUpdatedAt = remoteTime
                    reminderItems[index] = item
                    updateReminderNotification(item)
                    updated += 1
                } else {
                    reminderItems[index] = item
                }
                continue
            }

            guard importNewItems else { continue }
            let cleanTitle = remote.title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !cleanTitle.isEmpty else { continue }
            let itemID = parsedID ?? UUID()
            guard blockedIDs.insert(itemID).inserted, existingByID[itemID] == nil else { continue }

            let dueDate = remote.dueDay.flatMap { Self.googleDayFormatter.date(from: $0)?.startOfDay } ?? now.startOfDay
            let remoteTime = Self.parseISODate(remote.updatedAt) ?? now
            let newItem = ReminderItem(
                id: itemID,
                title: cleanTitle,
                notes: remote.notes,
                dueDate: dueDate,
                isCompleted: remote.isCompleted,
                createdAt: remoteTime,
                completedAt: remote.isCompleted ? (Self.parseISODate(remote.completedAt ?? "") ?? remoteTime) : nil,
                hasSpecificTime: false,
                googleTaskSyncedAt: now,
                googleTaskRemoteUpdatedAt: remote.updatedAt.isEmpty ? nil : remote.updatedAt,
                localUpdatedAt: remoteTime
            )
            reminderItems.append(newItem)
            existingByID[itemID] = reminderItems.count - 1
            imported += 1
            touched = true
        }

        if touched {
            save()
        }
        return (imported, updated)
    }

    func applyReminderItems(_ items: [ReminderItem]) {
        for item in reminderItems { removeReminderNotification(item.id) }
        reminderItems = items
        for item in items { updateReminderNotification(item) }
        save()
    }

    private func removeReminderNotification(_ id: UUID) {
        guard Bundle.main.bundleIdentifier != nil else { return }
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["deskflow-reminder-\(id.uuidString)"])
    }

    private func updateReminderNotification(_ item: ReminderItem) {
        guard Bundle.main.bundleIdentifier != nil else { return }
        removeReminderNotification(item.id)
        guard item.hasSpecificTime == true, !item.isCompleted, item.dueDate > Date(),
              item.reminderCalendarItemIdentifier == nil else { return }
        let content = UNMutableNotificationContent()
        content.title = "事项提醒"
        content.body = item.title
        content.sound = .default
        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: item.dueDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "deskflow-reminder-\(item.id.uuidString)", content: content, trigger: trigger))
    }

    func selectTaskForTimer(_ task: TodoItem) {
        if isTimerRunning { pauseTimer() }
        if elapsedSeconds > 0 { resetTimer() }
        timerTaskID = task.id
        persist()
    }

    func setSessionLength(minutes: Int) {
        guard !isTimerRunning else { return }
        sessionLength = minutes * 60
        remainingSeconds = sessionLength
        persist()
    }

    func toggleTimer() {
        isTimerRunning ? pauseTimer() : startTimer()
    }

    func startTimer() {
        guard !isTimerRunning, remainingSeconds > 0 else { return }
        isTimerRunning = true
        if sessionStartedAt == nil { sessionStartedAt = Date() }
        timerEndDate = Date().addingTimeInterval(TimeInterval(remainingSeconds))
        installTimer()
        persist()
    }

    func pauseTimer() {
        guard isTimerRunning else { return }
        updateRemainingFromEndDate()
        isTimerRunning = false
        timer?.invalidate()
        timer = nil
        timerEndDate = nil
        persist()
    }

    func resetTimer() {
        clearTimerState()
        persist()
    }

    func finishAndSaveTimer() {
        if isTimerRunning { updateRemainingFromEndDate() }
        let duration = elapsedSeconds
        guard duration >= 60 else {
            resetTimer()
            return
        }
        completeTimerRecording(duration: duration, notify: false)
    }

    func deleteFocusRecord(_ record: FocusRecord) {
        focusRecords.removeAll { $0.id == record.id }
        save()
    }

    func focusSeconds(on date: Date) -> Int {
        focusRecords
            .filter { Calendar.current.isDate($0.startedAt, inSameDayAs: date) }
            .reduce(0) { $0 + $1.durationSeconds }
    }

    func focusSeconds(from start: Date, to end: Date) -> Int {
        focusRecords
            .filter { $0.startedAt >= start && $0.startedAt < end }
            .reduce(0) { $0 + $1.durationSeconds }
    }

    func exportJSON() {
        if isTimerRunning { updateRemainingFromEndDate() }
        let panel = NSSavePanel()
        panel.title = "导出桌面清单备份"
        panel.nameFieldStringValue = "桌面清单备份-\(Self.fileDateFormatter.string(from: Date())).json"
        panel.allowedContentTypes = [.json]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let data = try encoder.encode(currentPersistedData())
            try data.write(to: url, options: .atomic)
        } catch {
            showError("导出失败", detail: error.localizedDescription)
        }
    }

    func exportChecklistJSON(_ kind: ChecklistBackupKind) {
        let panel = NSSavePanel()
        let label = kind == .tasks ? "任务" : "事项"
        panel.title = "导出\(label)"
        panel.nameFieldStringValue = "桌面清单-\(label)-\(Self.fileDateFormatter.string(from: Date())).json"
        panel.allowedContentTypes = [.json]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let backup = ChecklistBackup(kind: kind,
                                     tasks: kind == .tasks ? tasks : nil,
                                     reminderItems: kind == .reminders ? reminderItems : nil)
        do { try encoder.encode(backup).write(to: url, options: .atomic) }
        catch { showError("导出失败", detail: error.localizedDescription) }
    }

    func importChecklistJSON(_ selection: ChecklistBackupKind? = nil) {
        let panel = NSOpenPanel()
        panel.title = "导入桌面清单 JSON"
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let result = try importChecklistData(Data(contentsOf: url), selection: selection)
            let alert = NSAlert()
            alert.messageText = "导入完成"
            alert.informativeText = "新增任务 \(result.tasks) 项、事项 \(result.reminders) 项；已存在或待删除 \(result.skipped) 项。Mac 日历和提醒事项可在需要时手动同步。"
            alert.runModal()
        } catch { showError("导入失败", detail: error.localizedDescription) }
    }

    @discardableResult
    func importChecklistData(_ data: Data, selection: ChecklistBackupKind? = nil) throws -> (tasks: Int, reminders: Int, skipped: Int) {
        guard !persistenceBlockedByDecodeFailure else { throw persistenceBlockedError }
        let backup = try ChecklistBackupReader.read(data)
        var taskIDs = Set(tasks.map(\.id)).union(pendingCalendarDeletions.filter { $0.kind == .task }.map(\.taskID))
        var reminderIDs = Set(reminderItems.map(\.id)).union(pendingReminderDeletions.map(\.taskID))
        let selectedTasks = selection == .reminders ? [] : backup.tasks
        let selectedReminders = selection == .tasks ? [] : backup.reminders
        let newTasks = selectedTasks.filter { taskIDs.insert($0.id).inserted }
        let newReminders = selectedReminders.filter { reminderIDs.insert($0.id).inserted }
        var snapshot = currentPersistedData()
        snapshot.tasks += newTasks
        TaskPlanner.renumber(&snapshot.tasks)
        snapshot.reminderItems += newReminders
        try FileManager.default.createDirectory(at: dataDirectory, withIntermediateDirectories: true)
        try encoder.encode(snapshot).write(to: dataFile, options: .atomic)
        tasks = snapshot.tasks
        reminderItems = snapshot.reminderItems
        for item in newReminders { updateReminderNotification(item) }
        return (newTasks.count, newReminders.count, selectedTasks.count + selectedReminders.count - newTasks.count - newReminders.count)
    }

    func exportCSV() {
        let panel = NSSavePanel()
        panel.title = "导出本地清单任务"
        panel.nameFieldStringValue = "桌面清单-本地任务-\(Self.fileDateFormatter.string(from: Date())).csv"
        panel.allowedContentTypes = [.commaSeparatedText]
        guard panel.runModal() == .OK, let url = panel.url else { return }

        var rows = ["状态,任务,日期时间,是否指定时间,备注"]
        for task in tasks.sorted(by: { $0.dueDate < $1.dueDate }) {
            rows.append([
                task.isCompleted ? "已完成" : "未完成",
                task.title,
                (task.hasSpecificTime ?? false) ? Self.dateTimeFormatter.string(from: task.dueDate) : Self.dayFormatter.string(from: task.dueDate),
                (task.hasSpecificTime ?? false) ? "是" : "否",
                task.notes,
            ].map(Self.csvField).joined(separator: ","))
        }
        do {
            try ("\u{FEFF}" + rows.joined(separator: "\n")).write(to: url, atomically: true, encoding: .utf8)
        } catch {
            showError("导出失败", detail: error.localizedDescription)
        }
    }

    func prepareForTermination() {
        if isTimerRunning { updateRemainingFromEndDate() }
        persist()
    }

    private func makeFocusRecord(duration: Int) -> FocusRecord {
        let title = timerTaskID.flatMap { id in
            tasks.first(where: { $0.id == id })?.title
                ?? reminderItems.first(where: { $0.id == id })?.title
                ?? calendarSchedules.first(where: { $0.id == id })?.title
        } ?? "自由专注"
        return FocusRecord(
            taskID: timerTaskID,
            taskTitle: title,
            startedAt: sessionStartedAt ?? Date().addingTimeInterval(TimeInterval(-duration)),
            durationSeconds: duration
        )
    }

    private func completeTimerRecording(duration: Int, notify: Bool) {
        let record = makeFocusRecord(duration: duration)
        clearTimerState()
        focusRecords.append(record)
        persist()
        if notify { notifyTimerFinished(duration: duration) }
    }

    private func clearTimerState() {
        isTimerRunning = false
        timer?.invalidate()
        timer = nil
        timerEndDate = nil
        sessionStartedAt = nil
        remainingSeconds = sessionLength
    }

    private func installTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        if let timer { RunLoop.main.add(timer, forMode: .common) }
    }

    private func tick() {
        updateRemainingFromEndDate()
        if remainingSeconds <= 0 {
            completeTimerRecording(duration: sessionLength, notify: true)
        }
    }

    private func updateRemainingFromEndDate() {
        guard let end = timerEndDate else { return }
        remainingSeconds = max(0, Int(ceil(end.timeIntervalSinceNow)))
    }

    private func notifyTimerFinished(duration: Int) {
        let content = UNMutableNotificationContent()
        content.title = "一个番茄完成了"
        let title = focusRecords.last?.taskTitle ?? "自由专注"
        content.body = title == "自由专注" ? "休息一下，再继续。" : "“\(title)”已记录 \(duration / 60) 分钟。"
        content.sound = .default
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }

    private func load() {
        do {
            let data = try Data(contentsOf: dataFile)
            let decoded = try decoder.decode(PersistedData.self, from: data)
            tasks = decoded.tasks
            let correctedLunchStarts = TaskScheduleDefaults.normalizeUpcomingTasks(&tasks)
            TaskPlanner.renumber(&tasks)
            calendarSchedules = decoded.calendarSchedules
            reminderItems = decoded.reminderItems
            focusRecords = decoded.focusRecords
            pendingCalendarDeletions = decoded.pendingCalendarDeletions
            pendingReminderDeletions = decoded.pendingReminderDeletions
            pendingGoogleTaskDeletions = decoded.pendingGoogleTaskDeletions
            if let snapshot = decoded.timer {
                remainingSeconds = snapshot.remainingSeconds
                sessionLength = snapshot.sessionLength
                isTimerRunning = snapshot.isRunning
                timerEndDate = snapshot.endDate
                sessionStartedAt = snapshot.startedAt
                timerTaskID = snapshot.taskID
            }
            if decoded.didMigrateLegacyRecords || correctedLunchStarts || tasks != decoded.tasks { persist() }
        } catch {
            if (error as NSError).code != NSFileReadNoSuchFileError {
                persistenceBlockedByDecodeFailure = true
                dataLoadError = "数据文件 data.json 读取失败，已锁定写入以保护原数据：\(error.localizedDescription)"
                NSLog("DeskFlow data load failed: %@", error.localizedDescription)
            }
        }
    }

    private func restoreTimerIfNeeded() {
        guard isTimerRunning, let end = timerEndDate else { return }
        remainingSeconds = max(0, Int(ceil(end.timeIntervalSinceNow)))
        if remainingSeconds > 0 {
            installTimer()
        } else {
            isTimerRunning = false
            remainingSeconds = sessionLength
            timerEndDate = nil
            sessionStartedAt = nil
            persist()
        }
    }

    private func currentPersistedData() -> PersistedData {
        PersistedData(
            tasks: tasks,
            calendarSchedules: calendarSchedules,
            reminderItems: reminderItems,
            focusRecords: focusRecords,
            timer: TimerSnapshot(
                remainingSeconds: remainingSeconds,
                sessionLength: sessionLength,
                isRunning: isTimerRunning,
                endDate: timerEndDate,
                startedAt: sessionStartedAt,
                taskID: timerTaskID
            ),
            pendingCalendarDeletions: pendingCalendarDeletions,
            pendingReminderDeletions: pendingReminderDeletions,
            pendingGoogleTaskDeletions: pendingGoogleTaskDeletions
        )
    }

    private func save() { persist() }

    private func persist() {
        guard !persistenceBlockedByDecodeFailure else { return }
        do {
            try FileManager.default.createDirectory(at: dataDirectory, withIntermediateDirectories: true)
            let data = try encoder.encode(currentPersistedData())
            try data.write(to: dataFile, options: .atomic)
        } catch {
            NSLog("DeskFlow data save failed: %@", error.localizedDescription)
        }
    }

    private func showError(_ title: String, detail: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = detail
        alert.alertStyle = .warning
        alert.runModal()
    }

    private static let fileDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd-HHmm"
        return formatter
    }()

    static let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    static let dateTimeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        return formatter
    }()

    private static func csvField(_ value: String) -> String {
        "\"\(value.replacingOccurrences(of: "\"", with: "\"\""))\""
    }

    private static let googleDayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private static let isoWithFractional: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    private static let isoBasic: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()

    private static func parseISODate(_ value: String) -> Date? {
        guard !value.isEmpty else { return nil }
        return isoWithFractional.date(from: value) ?? isoBasic.date(from: value)
    }

    private static func mergeGoogleTaskDay(_ dueDay: String, onto item: ReminderItem) -> Date? {
        guard let day = googleDayFormatter.date(from: dueDay)?.startOfDay else { return nil }
        guard item.hasSpecificTime == true else { return day }
        let calendar = Calendar.current
        let hm = calendar.dateComponents([.hour, .minute], from: item.dueDate)
        return calendar.date(bySettingHour: hm.hour ?? 9, minute: hm.minute ?? 0, second: 0, of: day) ?? day
    }
}
