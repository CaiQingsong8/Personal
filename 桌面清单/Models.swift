import Foundation

struct TodoItem: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var title: String
    var notes: String = ""
    var dueDate: Date
    var isCompleted: Bool = false
    var createdAt: Date = Date()
    var completedAt: Date?
    // Optional fields keep older local JSON backups fully compatible.
    var hasSpecificTime: Bool?
    var calendarDurationSeconds: Double?
    var calendarEventIdentifier: String?
    var calendarEventExternalIdentifier: String?
    var calendarIdentifier: String?
    var calendarSyncedAt: Date?
    var localUpdatedAt: Date?
}

struct CalendarSchedule: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var title: String
    var notes: String = ""
    var dueDate: Date
    var hasSpecificTime: Bool?
    var calendarDurationSeconds: Double?
    var calendarAllDaySpanDays: Int?
    var calendarEventIdentifier: String?
    var calendarEventExternalIdentifier: String?
    var calendarIdentifier: String?
    var calendarSyncedAt: Date?
    var localUpdatedAt: Date?

    init(id: UUID = UUID(), title: String, notes: String = "", dueDate: Date,
         hasSpecificTime: Bool? = nil, calendarDurationSeconds: Double? = nil,
         calendarAllDaySpanDays: Int? = nil, calendarEventIdentifier: String? = nil,
         calendarEventExternalIdentifier: String? = nil, calendarIdentifier: String? = nil,
         calendarSyncedAt: Date? = nil, localUpdatedAt: Date? = nil) {
        self.id = id
        self.title = title
        self.notes = notes
        self.dueDate = dueDate
        self.hasSpecificTime = hasSpecificTime
        self.calendarDurationSeconds = calendarDurationSeconds
        self.calendarAllDaySpanDays = calendarAllDaySpanDays
        self.calendarEventIdentifier = calendarEventIdentifier
        self.calendarEventExternalIdentifier = calendarEventExternalIdentifier
        self.calendarIdentifier = calendarIdentifier
        self.calendarSyncedAt = calendarSyncedAt
        self.localUpdatedAt = localUpdatedAt
    }

    init(legacy: LegacyTodoItem) {
        id = legacy.id
        title = legacy.title
        notes = legacy.notes
        dueDate = legacy.dueDate
        hasSpecificTime = legacy.hasSpecificTime
        calendarDurationSeconds = legacy.calendarDurationSeconds
        calendarAllDaySpanDays = legacy.calendarAllDaySpanDays
        calendarEventIdentifier = legacy.calendarEventIdentifier
        calendarEventExternalIdentifier = legacy.calendarEventExternalIdentifier
        calendarIdentifier = legacy.calendarIdentifier
        calendarSyncedAt = legacy.calendarSyncedAt
        localUpdatedAt = legacy.localUpdatedAt
    }
}

struct ReminderItem: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var title: String
    var notes: String = ""
    var dueDate: Date
    var isCompleted: Bool = false
    var createdAt: Date = Date()
    var completedAt: Date?
    var hasSpecificTime: Bool?
    var reminderCalendarItemIdentifier: String?
    var reminderCalendarItemExternalIdentifier: String?
    var reminderListIdentifier: String?
    var reminderSyncedAt: Date?
    var googleTaskSyncedAt: Date?
    var googleTaskRemoteUpdatedAt: String?
    var localUpdatedAt: Date?

    init(id: UUID = UUID(), title: String, notes: String = "", dueDate: Date,
         isCompleted: Bool = false, createdAt: Date = Date(), completedAt: Date? = nil,
         hasSpecificTime: Bool? = nil, reminderCalendarItemIdentifier: String? = nil,
         reminderCalendarItemExternalIdentifier: String? = nil, reminderListIdentifier: String? = nil,
         reminderSyncedAt: Date? = nil, googleTaskSyncedAt: Date? = nil,
         googleTaskRemoteUpdatedAt: String? = nil, localUpdatedAt: Date? = nil) {
        self.id = id
        self.title = title
        self.notes = notes
        self.dueDate = dueDate
        self.isCompleted = isCompleted
        self.createdAt = createdAt
        self.completedAt = completedAt
        self.hasSpecificTime = hasSpecificTime
        self.reminderCalendarItemIdentifier = reminderCalendarItemIdentifier
        self.reminderCalendarItemExternalIdentifier = reminderCalendarItemExternalIdentifier
        self.reminderListIdentifier = reminderListIdentifier
        self.reminderSyncedAt = reminderSyncedAt
        self.googleTaskSyncedAt = googleTaskSyncedAt
        self.googleTaskRemoteUpdatedAt = googleTaskRemoteUpdatedAt
        self.localUpdatedAt = localUpdatedAt
    }

    init(legacy: LegacyTodoItem) {
        id = legacy.id
        title = legacy.title
        notes = legacy.notes
        dueDate = legacy.dueDate
        isCompleted = legacy.isCompleted
        createdAt = legacy.createdAt
        completedAt = legacy.completedAt
        hasSpecificTime = legacy.hasSpecificTime
        reminderCalendarItemIdentifier = legacy.reminderCalendarItemIdentifier
        reminderCalendarItemExternalIdentifier = legacy.reminderCalendarItemExternalIdentifier
        reminderListIdentifier = legacy.reminderListIdentifier
        reminderSyncedAt = legacy.reminderSyncedAt
        localUpdatedAt = legacy.localUpdatedAt
    }
}

struct GoogleTaskPullItem: Codable, Equatable {
    let deskFlowID: String?
    let title: String
    let notes: String
    let dueDay: String?
    let isCompleted: Bool
    let updatedAt: String
    let completedAt: String?
}

struct LegacyTodoItem: Codable {
    var id: UUID
    var title: String
    var notes: String
    var dueDate: Date
    var isCompleted: Bool
    var createdAt: Date
    var completedAt: Date?
    var hasSpecificTime: Bool?
    var calendarDurationSeconds: Double?
    var calendarAllDaySpanDays: Int?
    var calendarEventIdentifier: String?
    var calendarEventExternalIdentifier: String?
    var calendarIdentifier: String?
    var calendarSyncedAt: Date?
    var reminderCalendarItemIdentifier: String?
    var reminderCalendarItemExternalIdentifier: String?
    var reminderListIdentifier: String?
    var reminderSyncedAt: Date?
    var localUpdatedAt: Date?

    var hasCalendarIdentity: Bool {
        calendarEventIdentifier != nil || calendarEventExternalIdentifier != nil || calendarIdentifier != nil
    }

    var hasReminderIdentity: Bool {
        reminderCalendarItemIdentifier != nil || reminderCalendarItemExternalIdentifier != nil || reminderListIdentifier != nil
    }

    func localTask() -> TodoItem {
        TodoItem(
            id: id,
            title: title,
            notes: notes,
            dueDate: dueDate,
            isCompleted: isCompleted,
            createdAt: createdAt,
            completedAt: completedAt,
            hasSpecificTime: hasSpecificTime,
            calendarDurationSeconds: calendarDurationSeconds,
            localUpdatedAt: localUpdatedAt
        )
    }
}

struct CalendarEventIdentity: Hashable {
    var taskID: UUID?
    var eventIdentifier: String
    var externalIdentifier: String?
    var calendarIdentifier: String
}

enum CalendarEventIdentityMatcher {
    static func matchingIdentifiers(
        taskID: UUID,
        eventIdentifier: String?,
        externalIdentifier: String?,
        calendarIdentifier: String?,
        candidates: [CalendarEventIdentity]
    ) -> [String] {
        let taskMatches = candidates.filter { $0.taskID == taskID }
        if !taskMatches.isEmpty {
            return Array(Set(taskMatches.map(\.eventIdentifier))).sorted()
        }

        if let eventIdentifier {
            let identifierMatches = candidates.filter { $0.eventIdentifier == eventIdentifier }
            if !identifierMatches.isEmpty {
                return Array(Set(identifierMatches.map(\.eventIdentifier))).sorted()
            }
        }

        guard let externalIdentifier else { return [] }
        let externalMatches = candidates.filter { $0.externalIdentifier == externalIdentifier }
        if let calendarIdentifier {
            let calendarMatches = externalMatches.filter { $0.calendarIdentifier == calendarIdentifier }
            if !calendarMatches.isEmpty {
                return Array(Set(calendarMatches.map(\.eventIdentifier))).sorted()
            }
        }
        return Array(Set(externalMatches.map(\.eventIdentifier))).sorted()
    }
}

enum CalendarLinkedRecordKind: String, Codable {
    case schedule
    case task
}

struct PendingCalendarDeletion: Codable, Hashable {
    var taskID: UUID
    var eventIdentifier: String?
    var externalIdentifier: String?
    var calendarIdentifier: String?
    // Missing means a pre-1.6.2 calendar-schedule deletion.
    var kind: CalendarLinkedRecordKind? = nil
}

struct ReminderItemIdentity: Hashable {
    var taskID: UUID?
    var itemIdentifier: String
    var externalIdentifier: String?
    var listIdentifier: String
}

enum ReminderItemIdentityMatcher {
    static func matchingIdentifiers(
        taskID: UUID,
        itemIdentifier: String?,
        externalIdentifier: String?,
        listIdentifier: String?,
        candidates: [ReminderItemIdentity]
    ) -> [String] {
        let taskMatches = candidates.filter { $0.taskID == taskID }
        if !taskMatches.isEmpty {
            return Array(Set(taskMatches.map(\.itemIdentifier))).sorted()
        }

        if let itemIdentifier {
            let identifierMatches = candidates.filter { $0.itemIdentifier == itemIdentifier }
            if !identifierMatches.isEmpty {
                return Array(Set(identifierMatches.map(\.itemIdentifier))).sorted()
            }
        }

        guard let externalIdentifier else { return [] }
        let externalMatches = candidates.filter { $0.externalIdentifier == externalIdentifier }
        if let listIdentifier {
            let listMatches = externalMatches.filter { $0.listIdentifier == listIdentifier }
            if !listMatches.isEmpty {
                return Array(Set(listMatches.map(\.itemIdentifier))).sorted()
            }
        }
        return Array(Set(externalMatches.map(\.itemIdentifier))).sorted()
    }
}

struct PendingReminderDeletion: Codable, Hashable {
    var taskID: UUID
    var itemIdentifier: String?
    var externalIdentifier: String?
    var listIdentifier: String?
}

struct ReminderDueDate: Equatable {
    var date: Date
    var hasSpecificTime: Bool
}

enum ReminderDateSemantics {
    static func dueDate(
        components: DateComponents?,
        creationDate: Date?,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> ReminderDueDate {
        if let components,
           components.year != nil,
           components.month != nil,
           components.day != nil,
           let date = (components.calendar ?? calendar).date(from: components) {
            return ReminderDueDate(
                date: date,
                hasSpecificTime: components.hour != nil || components.minute != nil
            )
        }

        let fallback = creationDate ?? now
        return ReminderDueDate(date: calendar.startOfDay(for: fallback), hasSpecificTime: false)
    }

    static func components(
        from date: Date,
        hasSpecificTime: Bool,
        calendar: Calendar = .current
    ) -> DateComponents {
        var keys: Set<Calendar.Component> = [.year, .month, .day]
        if hasSpecificTime {
            keys.formUnion([.hour, .minute])
        }
        var result = calendar.dateComponents(keys, from: date)
        result.calendar = calendar
        result.timeZone = calendar.timeZone
        return result
    }
}

struct FocusRecord: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var taskID: UUID?
    var taskTitle: String
    var startedAt: Date
    var durationSeconds: Int
}

struct TimerSnapshot: Codable {
    var remainingSeconds: Int
    var sessionLength: Int
    var isRunning: Bool
    var endDate: Date?
    var startedAt: Date?
    var taskID: UUID?
}

enum ChecklistBackupKind: String, Codable {
    case tasks, reminders
}

struct ChecklistBackup: Codable {
    var format = "DeskFlowChecklist"
    var version = 1
    var kind: ChecklistBackupKind
    var tasks: [TodoItem]?
    var reminderItems: [ReminderItem]?
}

enum ChecklistBackupReader {
    enum BackupError: LocalizedError {
        case invalidFormat
        var errorDescription: String? { "文件不是支持的桌面清单 JSON 备份，或备份版本不受支持。" }
    }

    static func read(_ data: Data) throws -> (tasks: [TodoItem], reminders: [ReminderItem]) {
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any] else { throw BackupError.invalidFormat }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if root["format"] != nil {
            guard root["format"] as? String == "DeskFlowChecklist", root["version"] as? Int == 1 else { throw BackupError.invalidFormat }
            let backup = try decoder.decode(ChecklistBackup.self, from: data)
            switch backup.kind {
            case .tasks:
                guard let tasks = backup.tasks, backup.reminderItems == nil else { throw BackupError.invalidFormat }
                return (tasks, [])
            case .reminders:
                guard let reminders = backup.reminderItems, backup.tasks == nil else { throw BackupError.invalidFormat }
                return ([], reminders)
            }
        }
        guard root["tasks"] is [Any] || root["reminderItems"] is [Any],
              (root["schemaVersion"] == nil || (root["schemaVersion"] as? Int).map({ (1...2).contains($0) }) == true) else { throw BackupError.invalidFormat }
        let backup = try decoder.decode(PersistedData.self, from: data)
        return (backup.tasks, backup.reminderItems)
    }
}

struct PersistedData: Codable {
    var schemaVersion: Int = 2
    var tasks: [TodoItem] = []
    var calendarSchedules: [CalendarSchedule] = []
    var reminderItems: [ReminderItem] = []
    var focusRecords: [FocusRecord] = []
    var timer: TimerSnapshot?
    var pendingCalendarDeletions: [PendingCalendarDeletion] = []
    var pendingReminderDeletions: [PendingReminderDeletion] = []
    var pendingGoogleTaskDeletions: [UUID] = []
    var didMigrateLegacyRecords = false

    init(tasks: [TodoItem] = [], calendarSchedules: [CalendarSchedule] = [], reminderItems: [ReminderItem] = [],
         focusRecords: [FocusRecord] = [], timer: TimerSnapshot? = nil,
         pendingCalendarDeletions: [PendingCalendarDeletion] = [],
         pendingReminderDeletions: [PendingReminderDeletion] = [],
         pendingGoogleTaskDeletions: [UUID] = []) {
        self.schemaVersion = 2
        self.tasks = tasks
        self.calendarSchedules = calendarSchedules
        self.reminderItems = reminderItems
        self.focusRecords = focusRecords
        self.timer = timer
        self.pendingCalendarDeletions = pendingCalendarDeletions
        self.pendingReminderDeletions = pendingReminderDeletions
        self.pendingGoogleTaskDeletions = pendingGoogleTaskDeletions
        self.didMigrateLegacyRecords = false
    }

    private enum CodingKeys: String, CodingKey {
        case schemaVersion, tasks, calendarSchedules, reminderItems, focusRecords, timer
        case pendingCalendarDeletions, pendingReminderDeletions, pendingGoogleTaskDeletions
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let version = try values.decodeIfPresent(Int.self, forKey: .schemaVersion) ?? 1
        let oldTasks = try values.decodeIfPresent([LegacyTodoItem].self, forKey: .tasks) ?? []
        calendarSchedules = try values.decodeIfPresent([CalendarSchedule].self, forKey: .calendarSchedules) ?? []
        reminderItems = try values.decodeIfPresent([ReminderItem].self, forKey: .reminderItems) ?? []
        if version < 2 {
            tasks = []
            for oldTask in oldTasks {
                if oldTask.hasCalendarIdentity {
                    calendarSchedules.append(CalendarSchedule(legacy: oldTask))
                }
                if oldTask.hasReminderIdentity {
                    reminderItems.append(ReminderItem(legacy: oldTask))
                }
                if !oldTask.hasCalendarIdentity && !oldTask.hasReminderIdentity {
                    tasks.append(oldTask.localTask())
                }
            }
            didMigrateLegacyRecords = true
        } else {
            // Version 2 stores local tasks separately from imported calendar schedules
            // and reminders. Decode TodoItem directly so its optional calendar link
            // survives round trips without migrating it into either other data set.
            tasks = try values.decodeIfPresent([TodoItem].self, forKey: .tasks) ?? []
            didMigrateLegacyRecords = false
        }
        schemaVersion = 2
        focusRecords = try values.decodeIfPresent([FocusRecord].self, forKey: .focusRecords) ?? []
        timer = try values.decodeIfPresent(TimerSnapshot.self, forKey: .timer)
        pendingCalendarDeletions = try values.decodeIfPresent([PendingCalendarDeletion].self, forKey: .pendingCalendarDeletions) ?? []
        pendingReminderDeletions = try values.decodeIfPresent([PendingReminderDeletion].self, forKey: .pendingReminderDeletions) ?? []
        pendingGoogleTaskDeletions = try values.decodeIfPresent([UUID].self, forKey: .pendingGoogleTaskDeletions) ?? []
    }

    func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(schemaVersion, forKey: .schemaVersion)
        try values.encode(tasks, forKey: .tasks)
        try values.encode(calendarSchedules, forKey: .calendarSchedules)
        try values.encode(reminderItems, forKey: .reminderItems)
        try values.encode(focusRecords, forKey: .focusRecords)
        try values.encodeIfPresent(timer, forKey: .timer)
        try values.encode(pendingCalendarDeletions, forKey: .pendingCalendarDeletions)
        try values.encode(pendingReminderDeletions, forKey: .pendingReminderDeletions)
        if !pendingGoogleTaskDeletions.isEmpty {
            try values.encode(pendingGoogleTaskDeletions, forKey: .pendingGoogleTaskDeletions)
        }
    }
}

enum AppTab: String, CaseIterable, Identifiable {
    case tasks = "今日"
    case month = "月历"
    case stats = "统计"

    var id: String { rawValue }
}

enum TodaySection: Hashable {
    case tasks, reminders
}

enum DailyRollover {
    static func periodStart(at date: Date, calendar: Calendar = .current) -> Date {
        let day = calendar.startOfDay(for: date)
        let cutoff = calendar.date(bySettingHour: 1, minute: 0, second: 0, of: day) ?? day
        guard date < cutoff else { return cutoff }
        let previous = calendar.date(byAdding: .day, value: -1, to: day) ?? day
        return calendar.date(bySettingHour: 1, minute: 0, second: 0, of: previous) ?? previous
    }

    static func nextCutoff(after date: Date, calendar: Calendar = .current) -> Date {
        calendar.nextDate(after: date, matching: DateComponents(hour: 1, minute: 0, second: 0), matchingPolicy: .nextTime) ?? date.addingTimeInterval(86400)
    }
}

extension Calendar {
    func isDate(_ lhs: Date, inSameDayAs rhs: Date) -> Bool {
        isDate(lhs, equalTo: rhs, toGranularity: .day)
    }
}

extension Date {
    var startOfDay: Date { Calendar.current.startOfDay(for: self) }
}

enum TaskScheduleDefaults {
    static let durationSeconds: TimeInterval = 2 * 60 * 60

    static func outsideLunch(_ date: Date, calendar: Calendar = .current) -> Date {
        let day = calendar.startOfDay(for: date)
        guard let noon = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: day),
              let afternoon = calendar.date(bySettingHour: 14, minute: 0, second: 0, of: day) else { return date }
        return date >= noon && date < afternoon ? afternoon : date
    }

    static func normalizeUpcomingTasks(_ tasks: inout [TodoItem], now: Date = Date(), calendar: Calendar = .current) -> Bool {
        var changed = false
        let today = calendar.startOfDay(for: now)
        for index in tasks.indices where !tasks[index].isCompleted && tasks[index].hasSpecificTime == true && tasks[index].dueDate >= today {
            let start = outsideLunch(tasks[index].dueDate, calendar: calendar)
            if start != tasks[index].dueDate {
                tasks[index].dueDate = start
                tasks[index].localUpdatedAt = now
                changed = true
            }
        }
        return changed
    }

    static func endDate(start: Date, duration: TimeInterval, calendar: Calendar = .current) -> Date {
        var cursor = start
        var remaining = max(0, duration)
        while remaining > 0 {
            let day = calendar.startOfDay(for: cursor)
            guard let noon = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: day),
                  let afternoon = calendar.date(bySettingHour: 14, minute: 0, second: 0, of: day) else {
                return cursor.addingTimeInterval(remaining)
            }
            if cursor >= noon && cursor < afternoon {
                cursor = afternoon
                continue
            }
            let nextNoon: Date
            if cursor < noon {
                nextNoon = noon
            } else {
                guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: day),
                      let next = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: tomorrow) else {
                    return cursor.addingTimeInterval(remaining)
                }
                nextNoon = next
            }
            let beforeBreak = nextNoon.timeIntervalSince(cursor)
            if remaining <= beforeBreak { return cursor.addingTimeInterval(remaining) }
            remaining -= beforeBreak
            cursor = nextNoon
        }
        return cursor
    }

    static func nextStart(after end: Date, calendar: Calendar = .current) -> Date {
        let day = calendar.startOfDay(for: end)
        guard let cutoff = calendar.date(bySettingHour: 18, minute: 0, second: 0, of: day) else { return end }
        if end > cutoff,
           let tomorrow = calendar.date(byAdding: .day, value: 1, to: day),
           let morning = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: tomorrow) { return morning }
        return outsideLunch(end, calendar: calendar)
    }

    static func startDate(on date: Date, now: Date = Date(), calendar: Calendar = .current) -> Date {
        let minute = calendar.component(.minute, from: now)
        let minutesToAdd = minute == 0 || minute == 30 ? 0 : (minute < 30 ? 30 - minute : 60 - minute)
        let alignedNow = calendar.date(byAdding: .minute, value: minutesToAdd, to: now) ?? now
        let time = calendar.dateComponents([.hour, .minute], from: alignedNow)
        var day = calendar.dateComponents([.year, .month, .day], from: date)
        day.hour = time.hour
        day.minute = time.minute
        day.second = 0
        return calendar.date(from: day) ?? date
    }

    static func startDate(
        on date: Date,
        after previousTaskEnd: Date?,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> Date {
        if let previousTaskEnd { return nextStart(after: previousTaskEnd, calendar: calendar) }
        let start = startDate(on: date, now: now, calendar: calendar)
        return outsideLunch(start, calendar: calendar)
    }
}

enum AllDayDateRange {
    static func exclusiveEnd(start: Date, spanDays: Int, calendar: Calendar = .current) -> Date? {
        calendar.date(
            byAdding: .day,
            value: max(1, spanDays),
            to: calendar.startOfDay(for: start)
        )
    }

    static func spanDays(start: Date, end: Date, calendar: Calendar = .current) -> Int {
        let startDay = calendar.startOfDay(for: start)
        let endDay = calendar.startOfDay(for: end)
        let endParts = calendar.dateComponents([.hour, .minute, .second, .nanosecond], from: end)
        let endIsExclusiveBoundary = endParts.hour == 0 && endParts.minute == 0 &&
            endParts.second == 0 && (endParts.nanosecond ?? 0) == 0
        let exclusiveEnd = endIsExclusiveBoundary
            ? endDay
            : (calendar.date(byAdding: .day, value: 1, to: endDay) ?? endDay)
        let dayCount = calendar.dateComponents([.day], from: startDay, to: exclusiveEnd).day ?? 0
        return max(1, dayCount)
    }
}

enum CalendarEventVisibility {
    private static let holidayCalendarTerms = ["节日", "假日", "节假日", "holiday", "holidays"]
    private static let solarTermNames = [
        "立春", "雨水", "惊蛰", "春分", "清明", "谷雨", "立夏", "小满", "芒种", "夏至", "小暑", "大暑",
        "立秋", "处暑", "白露", "秋分", "寒露", "霜降", "立冬", "小雪", "大雪", "冬至", "小寒", "大寒"
    ]

    static func isHolidayCalendar(named title: String) -> Bool {
        let normalizedTitle = title.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
        return holidayCalendarTerms.contains { normalizedTitle.localizedCaseInsensitiveContains($0) }
    }

    static func isSolarTerm(named title: String) -> Bool {
        solarTermNames.contains { title.localizedCaseInsensitiveContains($0) }
    }

    static func isSolarTermCalendar(named title: String) -> Bool {
        title.localizedCaseInsensitiveContains("节气") || title.localizedCaseInsensitiveContains("solar term")
    }

    static func shouldShow(isHoliday: Bool, isSolarTerm: Bool = false, showsCalendarEvents: Bool) -> Bool {
        isHoliday || isSolarTerm || showsCalendarEvents
    }
}

enum TaskPlanner {
    static func earlier(_ a: TodoItem, _ b: TodoItem) -> Bool {
        if a.dueDate != b.dueDate { return a.dueDate < b.dueDate }
        // Backups store whole seconds. Stable sorting preserves insertion order on ties.
        return floor(a.createdAt.timeIntervalSince1970) < floor(b.createdAt.timeIntervalSince1970)
    }

    private static let prefix = try! NSRegularExpression(pattern: #"^(?:[①-⑳㉑-㉟㊱-㊿]|（[0-9]+）|[0-9]+[.．、](?![0-9]))\s*"#)

    static func titleWithoutNumber(_ title: String) -> String {
        prefix.stringByReplacingMatches(in: title, range: NSRange(title.startIndex..., in: title), withTemplate: "")
    }

    static func renumber(_ tasks: inout [TodoItem]) {
        let groups = Dictionary(grouping: tasks.indices) { tasks[$0].dueDate.startOfDay }
        for indices in groups.values {
            let ordered = indices.sorted { earlier(tasks[$0], tasks[$1]) }
            for (offset, index) in ordered.enumerated() {
                let n = offset + 1
                let base = tasks[index].title
                let text = titleWithoutNumber(base)
                let scalar: Int
                switch n {
                case 1...20: scalar = 0x2460 + n - 1
                case 21...35: scalar = 0x3251 + n - 21
                case 36...50: scalar = 0x32B1 + n - 36
                default: scalar = 0
                }
                let badge = scalar == 0 ? "（\(n)）" : String(UnicodeScalar(scalar)!)
                let title = "\(badge) \(text)"
                if title != base {
                    tasks[index].title = title
                    tasks[index].localUpdatedAt = Date()
                }
            }
        }
    }

    static func end(_ task: TodoItem) -> Date {
        TaskScheduleDefaults.endDate(start: task.dueDate, duration: task.calendarDurationSeconds ?? TaskScheduleDefaults.durationSeconds)
    }

    static func tooLate(_ start: Date, duration: TimeInterval) -> Bool {
        let hour = Calendar.current.date(bySettingHour: 18, minute: duration > 7200 ? 0 : 30, second: 0, of: start)!
        return start > hour
    }

    private static func timedIndices(_ tasks: [TodoItem], on date: Date) -> [Int] {
        tasks.indices.filter { tasks[$0].hasSpecificTime != false && tasks[$0].dueDate.startOfDay == date.startOfDay }
            .sorted { earlier(tasks[$0], tasks[$1]) }
    }

    private static func setStart(_ task: inout TodoItem, _ date: Date) {
        guard task.dueDate != date || task.hasSpecificTime != true else { return }
        task.dueDate = date
        task.hasSpecificTime = true
        task.localUpdatedAt = Date()
    }

    // Place a block at nine. Preserve gaps and only push overlapping pending work.
    // A completed appointment (or work extending from yesterday) reserves its time.
    enum Placement { case lateAddition, carryOver }

    static func place(_ block: [TodoItem], on day: Date, into tasks: inout [TodoItem], for reason: Placement) -> Bool {
        let nine = Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: day)!
        let indices = timedIndices(tasks, on: day)
        let carryEnd = tasks.filter { $0.hasSpecificTime != false && $0.dueDate < day.startOfDay }.map(end).max() ?? nine
        var cursor = max(nine, carryEnd)
        var shift = indices
        if reason == .lateAddition && indices.contains(where: { tasks[$0].dueDate <= nine && end(tasks[$0]) > nine }) {
            cursor = max(cursor, indices.map { end(tasks[$0]) }.max() ?? nine)
            shift = []
        }
        var placed = block
        var proposed = tasks
        // If the block or the displaced queue reaches completed work, retry after it.
        repeat {
            var next = cursor
            var conflict: Date?
            for i in placed.indices {
                let start = TaskScheduleDefaults.outsideLunch(next)
                if start.startOfDay != day.startOfDay || (reason == .lateAddition && tooLate(start, duration: placed[i].calendarDurationSeconds ?? 7200)) { return false }
                setStart(&placed[i], start)
                next = end(placed[i])
            }
            proposed = tasks
            for i in shift where end(tasks[i]) > cursor {
                if tasks[i].isCompleted {
                    if tasks[i].dueDate < next {
                        conflict = end(tasks[i])
                        break
                    }
                    next = end(tasks[i])
                    continue
                }
                let start = max(tasks[i].dueDate, TaskScheduleDefaults.outsideLunch(next))
                if start.startOfDay != day.startOfDay { return false }
                if start > tasks[i].dueDate { setStart(&proposed[i], start) }
                next = end(proposed[i])
            }
            if let conflict { cursor = conflict } else {
                if reason == .carryOver, let midnight = Calendar.current.date(byAdding: .day, value: 1, to: day.startOfDay), next > midnight { return false }
                break
            }
        } while true
        tasks = proposed + placed
        return true
    }

    static func add(_ task: TodoItem, explicit: Bool, to tasks: inout [TodoItem], now: Date) {
        let day = task.dueDate.startOfDay
        let duration = task.calendarDurationSeconds ?? 7200
        let previousEnd = timedIndices(tasks, on: day).map { end(tasks[$0]) }.max()
        let preferred = explicit ? task.dueDate : previousEnd ?? TaskScheduleDefaults.startDate(on: day, now: now)
        let start = TaskScheduleDefaults.outsideLunch(preferred)
        let lateToday = day == now.startOfDay && tooLate(now, duration: duration)
        if !lateToday && start.startOfDay == day && !tooLate(start, duration: duration) {
            var item = task
            setStart(&item, start)
            tasks.append(item)
            return
        }
        var candidate = Calendar.current.date(byAdding: .day, value: 1, to: day)!
        while !place([task], on: candidate, into: &tasks, for: .lateAddition) {
            candidate = Calendar.current.date(byAdding: .day, value: 1, to: candidate)!
        }
    }

    static func placeInRemainingDay(_ item: TodoItem, on day: Date, now: Date, into tasks: inout [TodoItem]) -> Bool {
        let calendar = Calendar.current
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: day.startOfDay)!
        let cutoff = calendar.date(bySettingHour: 18, minute: 30, second: 0, of: day)!
        let rounded = startRounded(now)
        var cursor = TaskScheduleDefaults.outsideLunch(max(rounded, day.startOfDay))
        let occupied = tasks.filter { $0.hasSpecificTime != false && $0.dueDate < tomorrow && end($0) > cursor }.sorted(by: earlier)
        for existing in occupied {
            let finish = TaskScheduleDefaults.endDate(start: cursor, duration: item.calendarDurationSeconds ?? 7200)
            if finish <= existing.dueDate { break }
            cursor = TaskScheduleDefaults.outsideLunch(max(cursor, end(existing)))
        }
        let finish = TaskScheduleDefaults.endDate(start: cursor, duration: item.calendarDurationSeconds ?? 7200)
        guard cursor.startOfDay == day.startOfDay, finish <= cutoff,
              !tooLate(cursor, duration: item.calendarDurationSeconds ?? 7200) else { return false }
        var placed = item
        setStart(&placed, cursor)
        tasks.append(placed)
        return true
    }

    private static func startRounded(_ now: Date) -> Date {
        let dayStart = Calendar.current.startOfDay(for: now)
        let seconds = now.timeIntervalSince(dayStart)
        return dayStart.addingTimeInterval(ceil(seconds / 1800) * 1800)
    }

    static func reorderCompletion(_ tasks: inout [TodoItem], on day: Date) {
        let slots = timedIndices(tasks, on: day)
        let order = slots.filter { tasks[$0].isCompleted } + slots.filter { !tasks[$0].isCompleted }
        guard slots != order, let first = slots.indices.first(where: { slots[$0] != order[$0] }) else { return }
        let last = slots.indices.last(where: { slots[$0] != order[$0] })!
        let times = slots.map { tasks[$0].dueDate }
        var cursor = times[first]
        var updates: [(index: Int, start: Date)] = []
        for position in first..<order.count {
            let index = order[position]
            let start = TaskScheduleDefaults.outsideLunch(position <= last ? cursor : max(times[position], cursor))
            // Keep reordered tasks on the same day instead of silently spilling past midnight.
            guard start.startOfDay == day.startOfDay else { return }
            updates.append((index, start))
            cursor = TaskScheduleDefaults.endDate(start: start, duration: tasks[index].calendarDurationSeconds ?? TaskScheduleDefaults.durationSeconds)
        }
        for update in updates {
            setStart(&tasks[update.index], update.start)
        }
    }
}
