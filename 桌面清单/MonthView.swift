import EventKit
import SwiftUI

struct MonthView: View {
    @Environment(\.scenePhase) private var scenePhase
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var calendarSync: CalendarSyncService
    @EnvironmentObject private var reminderSync: ReminderSyncService
    @AppStorage("DeskFlowShowMonthTasks") private var showsTasks = true
    @AppStorage("DeskFlowShowMonthCalendarEvents") private var showsCalendarEvents = false
    @AppStorage("DeskFlowShowMonthFocus") private var showsFocus = true
    @AppStorage("DeskFlowShowMonthReminders") private var showsReminders = true
    private let weekdays = ["一", "二", "三", "四", "五", "六", "日"]

    var body: some View {
        VStack(spacing: 8) {
            monthHeader

            HStack(spacing: 4) {
                ForEach(weekdays, id: \.self) { day in
                    Text(day)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 12)

            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 5) {
                    ForEach(Array(monthGrid.enumerated()), id: \.offset) { _, date in
                        if let date {
                            DayCell(
                                date: date,
                                isCurrentMonth: isCurrentMonth(date),
                                showsTasks: showsTasks,
                                showsCalendarEvents: showsCalendarEvents,
                                showsFocus: showsFocus,
                                showsReminders: showsReminders
                            )
                        } else {
                            Color.clear.frame(minHeight: 54)
                        }
                    }
                }
                .padding(.horizontal, 10)
            }
            .scrollIndicators(.hidden)

            HStack(spacing: 7) {
                layerButton("任务", icon: "circle.fill", color: .accentColor, isOn: showsTasks || showsCalendarEvents) {
                    let shouldShow = !(showsTasks || showsCalendarEvents)
                    showsTasks = shouldShow
                    showsCalendarEvents = shouldShow
                }
                .help("显示或隐藏清单任务及普通 Mac 日历日程；节日与节气始终显示")
                layerButton("事项", icon: "checklist", color: .purple, isOn: showsReminders) {
                    showsReminders.toggle()
                }
                .help("显示或隐藏本地事项及所选 Mac 提醒事项")
                layerButton("专注", icon: "leaf.fill", color: .green, isOn: showsFocus) {
                    showsFocus.toggle()
                }
            }
            .padding(.horizontal, 12)

        }
        .padding(.top, 10)
        .padding(.bottom, 8)
        .onAppear {
            calendarSync.refreshCalendars()
            calendarSync.loadMonthEvents(containing: store.displayedMonth, appStore: store)
            reminderSync.refreshLists()
            reminderSync.loadMonthReminders(containing: store.displayedMonth, appStore: store)
        }
        .onChange(of: store.displayedMonth) { month in
            calendarSync.loadMonthEvents(containing: month, appStore: store)
            reminderSync.loadMonthReminders(containing: month, appStore: store)
        }
        .onChange(of: store.calendarSchedules) { _ in
            calendarSync.loadMonthEvents(containing: store.displayedMonth, appStore: store)
        }
        .onChange(of: store.reminderItems) { _ in
            reminderSync.loadMonthReminders(containing: store.displayedMonth, appStore: store)
        }
        .onChange(of: store.pendingCalendarDeletions) { _ in
            calendarSync.loadMonthEvents(containing: store.displayedMonth, appStore: store)
        }
        .onChange(of: scenePhase) { phase in
            guard phase == .active else { return }
            calendarSync.refreshAuthorizationStatus()
            reminderSync.refreshAuthorizationStatus()
            calendarSync.loadMonthEvents(containing: store.displayedMonth, appStore: store)
            reminderSync.loadMonthReminders(containing: store.displayedMonth, appStore: store)
        }
        .onChange(of: store.pendingReminderDeletions) { _ in
            reminderSync.loadMonthReminders(containing: store.displayedMonth, appStore: store)
        }
        .onChange(of: reminderSync.selectedListID) { _ in
            reminderSync.loadMonthReminders(containing: store.displayedMonth, appStore: store)
        }
        .onReceive(NotificationCenter.default.publisher(for: .EKEventStoreChanged)) { _ in
            calendarSync.refreshCalendars()
            reminderSync.refreshLists()
            calendarSync.loadMonthEvents(containing: store.displayedMonth, appStore: store)
            reminderSync.loadMonthReminders(containing: store.displayedMonth, appStore: store)
        }
    }

    private func layerButton(
        _ title: String,
        icon: String,
        color: Color,
        isOn: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.caption2.weight(.medium))
                .foregroundStyle(isOn ? color : Color.secondary)
                .frame(maxWidth: .infinity, minHeight: 30)
                .background(isOn ? color.opacity(0.11) : Color.primary.opacity(0.035))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(isOn ? color.opacity(0.25) : Color.primary.opacity(0.06), lineWidth: 1)
                }
        }
        .buttonStyle(.plain)
        .accessibilityValue(isOn ? "显示" : "隐藏")
    }

    private var monthHeader: some View {
        HStack {
            Button {
                store.displayedMonth = Calendar.current.date(byAdding: .month, value: -1, to: store.displayedMonth) ?? store.displayedMonth
            } label: { Image(systemName: "chevron.left") }
                .buttonStyle(.plain)

            Spacer()
            Button {
                store.displayedMonth = Date().startOfDay
            } label: {
                Text(Self.monthFormatter.string(from: store.displayedMonth))
                    .font(.system(size: 19, weight: .semibold, design: .rounded))
            }
            .buttonStyle(.plain)
            Spacer()

            Button {
                store.displayedMonth = Calendar.current.date(byAdding: .month, value: 1, to: store.displayedMonth) ?? store.displayedMonth
            } label: { Image(systemName: "chevron.right") }
                .buttonStyle(.plain)
        }
        .padding(.horizontal, 18)
    }

    private var monthGrid: [Date?] {
        var calendar = Calendar.current
        calendar.firstWeekday = 2
        guard let interval = calendar.dateInterval(of: .month, for: store.displayedMonth),
              let days = calendar.range(of: .day, in: .month, for: store.displayedMonth) else { return [] }
        let first = interval.start
        let weekday = calendar.component(.weekday, from: first)
        let leading = (weekday + 5) % 7
        var result = Array<Date?>(repeating: nil, count: leading)
        for day in days {
            result.append(calendar.date(byAdding: .day, value: day - 1, to: first))
        }
        while result.count % 7 != 0 { result.append(nil) }
        return result
    }

    private func isCurrentMonth(_ date: Date) -> Bool {
        Calendar.current.isDate(date, equalTo: store.displayedMonth, toGranularity: .month)
    }

    private static let monthFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy年 M月"
        return formatter
    }()
}

struct CalendarSyncPanel: View {
    @Environment(\.scenePhase) private var scenePhase
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var calendarSync: CalendarSyncService
    @State private var showScheduleManager = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                Button { showScheduleManager = true } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "calendar.badge.arrowtriangle.2.circlepath")
                            .foregroundStyle(Color.accentColor)
                        Text("Mac 日历日程同步" + (store.calendarSchedules.isEmpty ? "" : " · 日程 \(store.calendarSchedules.count)"))
                            .font(.caption.weight(.semibold))
                    }
                }
                .buttonStyle(.plain)
                .help("点击管理已导入的 Mac 日程；修改后同步可回写")
                Spacer(minLength: 4)
                Text(calendarSync.connectionStatus)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(calendarSync.connectionStatus.hasPrefix("已连接") ? Color.green : Color.secondary)
            }

            if calendarSync.isAuthorized {
                HStack(spacing: 6) {
                    if calendarSync.calendars.isEmpty {
                        Text("没有找到可访问的日历")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        Picker("互传日历", selection: $calendarSync.selectedCalendarID) {
                            ForEach(calendarSync.calendars) { calendar in
                                Text(calendar.displayName).tag(calendar.id)
                            }
                        }
                        .labelsHidden()
                        .frame(maxWidth: .infinity)
                        .accessibilityLabel("选择互传日历")
                    }

                    Button {
                        calendarSync.createOrUseScheduleCalendar()
                    } label: {
                        Image(systemName: "calendar.badge.plus")
                            .frame(width: 25, height: 25)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .help("创建或选择“\(calendarSync.scheduleCalendarName)”")
                    .accessibilityLabel("创建或使用专用日历")
                    .disabled(calendarSync.isWorking)
                }

                HStack(spacing: 6) {
                    Button {
                        Task { await calendarSync.importFromCalendar(into: store) }
                    } label: {
                        Label("导入行程", systemImage: "arrow.down.to.line")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .disabled(calendarSync.isWorking || !calendarSync.hasSelectedCalendar)

                    Button {
                        Task { await calendarSync.exportToCalendar(from: store) }
                    } label: {
                        Label("回写日程", systemImage: "arrow.triangle.2.circlepath")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                    .disabled(calendarSync.isWorking || !calendarSync.canWriteToSelectedCalendar)
                }
            } else {
                HStack(spacing: 8) {
                    Text(calendarSync.authorizationDescription)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                    Spacer(minLength: 0)
                    if calendarSync.authorizationStatus == .denied || calendarSync.authorizationStatus == .restricted {
                        Button("打开权限设置") { calendarSync.openPrivacySettings() }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                    } else {
                        Button("允许访问") {
                            Task {
                                await calendarSync.requestAccess()
                                if calendarSync.isAuthorized {
                                    calendarSync.loadMonthEvents(containing: store.displayedMonth, appStore: store)
                                }
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                        .disabled(calendarSync.isWorking)
                    }
                }
            }

            HStack(spacing: 5) {
                if calendarSync.isWorking && !calendarSync.isTaskSyncing {
                    ProgressView().controlSize(.mini)
                }
                Text(calendarSync.statusMessage)
                    .font(.system(size: 9))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text("删除项会随本次同步从日历移除")
                    .font(.system(size: 9))
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 7)
        .background(Color.primary.opacity(0.035))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .sheet(isPresented: $showScheduleManager) {
            CalendarScheduleManagementView()
                .environmentObject(store)
                .environmentObject(calendarSync)
        }
        .onAppear {
            calendarSync.refreshCalendars()
            calendarSync.loadMonthEvents(containing: store.displayedMonth, appStore: store)
        }
        .onChange(of: scenePhase) { phase in
            guard phase == .active else { return }
            calendarSync.refreshAuthorizationStatus()
            calendarSync.loadMonthEvents(containing: store.displayedMonth, appStore: store)
        }
        .onReceive(NotificationCenter.default.publisher(for: .EKEventStoreChanged)) { _ in
            calendarSync.refreshCalendars()
            calendarSync.loadMonthEvents(containing: store.displayedMonth, appStore: store)
        }
    }
}

struct ReminderSyncPanel: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var reminderSync: ReminderSyncService
    @EnvironmentObject private var googleTasksSync: GoogleTasksWebhookService

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                Image(systemName: "checklist")
                    .foregroundStyle(Color.purple)
                Text("Mac 事项同步")
                    .font(.caption.weight(.semibold))
                Spacer(minLength: 4)
                Text(reminderSync.connectionStatus)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(reminderSync.connectionStatus.hasPrefix("已连接") ? Color.green : Color.secondary)
            }

            if reminderSync.isAuthorized {
                HStack(spacing: 6) {
                    if reminderSync.lists.isEmpty {
                        Text("没有找到可访问的事项列表")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        Picker("互传事项", selection: $reminderSync.selectedListID) {
                            ForEach(reminderSync.lists) { list in
                                HStack(spacing: 7) {
                                    Circle()
                                        .fill(Self.listColor(list.colorHex))
                                        .frame(width: 8, height: 8)
                                    Text(list.displayName)
                                }
                                .tag(list.id)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .frame(maxWidth: .infinity)
                        .accessibilityLabel("选择互传事项列表")
                    }

                    Button {
                        reminderSync.createOrUseReminderList()
                    } label: {
                        Image(systemName: "checklist")
                            .frame(width: 25, height: 25)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .help("创建或选择“\(reminderSync.reminderListName)”")
                    .accessibilityLabel("创建或使用专用事项列表")
                    .disabled(reminderSync.isWorking)
                }

                HStack(spacing: 6) {
                    Button {
                        Task {
                            await reminderSync.importFromReminders(into: store)
                            if googleTasksSync.isConfigured && googleTasksSync.syncWithReminders {
                                await googleTasksSync.pullReminders(into: store, importNewItems: true)
                            }
                        }
                    } label: {
                        Label("导入事项", systemImage: "arrow.down.to.line")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .disabled(reminderSync.isWorking || googleTasksSync.isSyncing || !reminderSync.hasSelectedList)

                    Button {
                        Task {
                            await reminderSync.syncToReminders(from: store)
                            if googleTasksSync.isConfigured && googleTasksSync.syncWithReminders {
                                await googleTasksSync.syncReminders(from: store)
                            }
                        }
                    } label: {
                        Label("同步到事项", systemImage: "arrow.triangle.2.circlepath")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                    .disabled(reminderSync.isWorking || googleTasksSync.isSyncing || !reminderSync.canWriteToSelectedList)
                }
            } else {
                HStack(spacing: 8) {
                    Text(reminderSync.authorizationDescription)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                    Spacer(minLength: 0)
                    if reminderSync.authorizationStatus == .denied || reminderSync.authorizationStatus == .restricted {
                        Button("打开权限设置") { reminderSync.openPrivacySettings() }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                    } else {
                        Button("允许访问") {
                            Task {
                                await reminderSync.requestAccess()
                                if reminderSync.isAuthorized {
                                    reminderSync.loadMonthReminders(containing: store.displayedMonth, appStore: store)
                                }
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                        .disabled(reminderSync.isWorking)
                    }
                    if googleTasksSync.isConfigured {
                        Button("拉取") {
                            Task { await googleTasksSync.pullReminders(into: store, importNewItems: true) }
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .disabled(googleTasksSync.isSyncing)

                        Button("同步 Google") {
                            Task { await googleTasksSync.syncReminders(from: store) }
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .disabled(googleTasksSync.isSyncing)
                    }
                }
            }

            HStack(spacing: 5) {
                if reminderSync.isWorking { ProgressView().controlSize(.mini) }
                if reminderSync.isWorking || reminderSync.isAuthorized ||
                    reminderSync.statusMessage != reminderSync.authorizationDescription {
                    Text(reminderSync.statusMessage)
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    Spacer(minLength: 0)
                }
                Text("删除项会随同步从 Mac 事项移除")
                    .font(.system(size: 9))
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
            }

            if googleTasksSync.isConfigured {
                HStack(spacing: 5) {
                    if googleTasksSync.isSyncing { ProgressView().controlSize(.mini) }
                    Image(systemName: "checkmark.circle.badge.questionmark")
                        .font(.system(size: 9))
                        .foregroundStyle(.blue)
                    Text(googleTasksSync.statusMessage.isEmpty
                         ? "Google Tasks 已启用，点“同步到事项”将联动同步"
                         : googleTasksSync.statusMessage)
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 7)
        .background(Color.primary.opacity(0.035))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private static func listColor(_ hex: UInt32) -> Color {
        Color(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

struct DayCell: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var calendarSync: CalendarSyncService
    @EnvironmentObject private var reminderSync: ReminderSyncService
    let date: Date
    let isCurrentMonth: Bool
    let showsTasks: Bool
    let showsCalendarEvents: Bool
    let showsFocus: Bool
    let showsReminders: Bool

    private var tasks: [TodoItem] { showsTasks ? store.tasks(on: date) : [] }
    private var calendarEvents: [CalendarDayEvent] {
        calendarSync.calendarEvents(on: date).filter {
            CalendarEventVisibility.shouldShow(
                isHoliday: $0.isHoliday,
                isSolarTerm: $0.isSolarTerm,
                showsCalendarEvents: showsCalendarEvents
            )
        }
    }
    private var focusSeconds: Int { showsFocus ? store.focusSeconds(on: date) : 0 }
    private var reminders: [CalendarDayReminder] {
        guard showsReminders else { return [] }

        let allLocalItems = store.reminderItems
        let localItems = store.reminderItems(on: date).map { item in
            CalendarDayReminder(
                id: "deskflow-\(item.id.uuidString)",
                title: item.title,
                dueDate: item.dueDate,
                hasSpecificTime: item.hasSpecificTime ?? false,
                isCompleted: item.isCompleted,
                listTitle: item.reminderListIdentifier == nil ? "DeskFlow 事项" : "Mac 事项",
                deskFlowItemID: item.id,
                externalIdentifier: item.reminderCalendarItemExternalIdentifier
            )
        }
        let localIDs = Set(allLocalItems.map(\.id))
        let localCalendarIDs = Set(allLocalItems.compactMap(\.reminderCalendarItemIdentifier))
        let localExternalIDs = Set(allLocalItems.compactMap(\.reminderCalendarItemExternalIdentifier))
        let macItems = reminderSync.reminders(on: date).filter { item in
            if let id = item.deskFlowItemID, localIDs.contains(id) { return false }
            if localCalendarIDs.contains(item.id) { return false }
            if let externalID = item.externalIdentifier, localExternalIDs.contains(externalID) { return false }
            return true
        }

        return (localItems + macItems).sorted {
            if $0.isCompleted != $1.isCompleted { return !$0.isCompleted }
            if $0.dueDate != $1.dueDate { return $0.dueDate < $1.dueDate }
            return $0.title.localizedStandardCompare($1.title) == .orderedAscending
        }
    }

    var body: some View {
        ZStack {
            Button { store.showDay(date, section: .tasks) } label: {
                Rectangle().fill(Color.primary.opacity(0.001))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("查看\(Calendar.current.component(.day, from: date))日任务")
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 3) {
                    Text("\(Calendar.current.component(.day, from: date))")
                        .font(.caption.weight(isToday ? .bold : .medium))
                        .foregroundStyle(isToday ? Color.white : (isCurrentMonth ? Color.primary : Color.secondary.opacity(0.5)))
                        .frame(width: 22, height: 22)
                        .background(isToday ? Color.accentColor : Color.clear)
                        .clipShape(Circle())
                    Spacer(minLength: 0)
                    if focusSeconds > 0 {
                        Image(systemName: "leaf.fill")
                            .font(.system(size: 8))
                            .foregroundStyle(Color.green)
                    }
                }

                VStack(alignment: .leading, spacing: 3) {
                    ForEach(calendarEvents.prefix(1)) { event in
                        HStack(spacing: 3) {
                            Image(systemName: "calendar")
                                .font(.system(size: 7.5, weight: .semibold))
                                .foregroundStyle(Color.orange)
                            Text(event.displayTitle)
                                .font(.system(size: 8.5, weight: .medium))
                                .lineLimit(1)
                                .foregroundStyle(Color.orange)
                        }
                        .help("\(event.calendarTitle)：\(event.title)")
                    }

                    ForEach(reminders.prefix(1)) { reminder in
                        Button { store.showDay(date, section: .reminders) } label: {
                          HStack(spacing: 3) {
                            Image(systemName: "checklist")
                                .font(.system(size: 7.5, weight: .semibold))
                                .foregroundStyle(Color.purple)
                            Text(reminder.displayTitle)
                                .font(.system(size: 8.5, weight: .medium))
                                .lineLimit(1)
                                .foregroundStyle(reminder.isCompleted ? Color.secondary : Color.purple)
                          }
                        }
                        .buttonStyle(.plain)
                        .help("\(reminder.listTitle)：\(reminder.title)")
                    }

                    ForEach(tasks.prefix(calendarEvents.isEmpty && reminders.isEmpty ? 2 : 1)) { task in
                        Button { store.showDay(date, section: .tasks) } label: {
                          HStack(spacing: 3) {
                            Circle()
                                .fill(task.isCompleted ? Color.secondary.opacity(0.35) : Color.accentColor)
                                .frame(width: 4, height: 4)
                            Text(task.title)
                                .font(.system(size: 8.5))
                                .lineLimit(1)
                                .foregroundStyle(task.isCompleted ? .secondary : .primary)
                          }
                        }
                        .buttonStyle(.plain)
                    }
                    let hasOtherLayers = !calendarEvents.isEmpty || !reminders.isEmpty
                    let shownCount = (hasOtherLayers ? min(tasks.count, 1) : min(tasks.count, 2))
                        + min(calendarEvents.count, 1) + min(reminders.count, 1)
                    let remainingCount = tasks.count + calendarEvents.count + reminders.count - shownCount
                    if remainingCount > 0 {
                        Text("+\(remainingCount)")
                            .font(.system(size: 8, weight: .semibold))
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(5)
            .frame(
                maxWidth: .infinity,
                minHeight: 54,
                alignment: .topLeading
            )
            .background((isToday ? Color.accentColor.opacity(0.08) : Color.primary.opacity(0.025)).allowsHitTesting(false))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .opacity(isCurrentMonth ? 1 : 0.45)
        }
    }

    private var isToday: Bool { Calendar.current.isDateInToday(date) }
}
