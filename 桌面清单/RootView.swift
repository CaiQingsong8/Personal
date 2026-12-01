import AppKit
import SwiftUI

struct RootView: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var windowManager: WindowManager
    @EnvironmentObject private var calendarSync: CalendarSyncService
    @State private var showDataMenu = false

    var body: some View {
        VStack(spacing: 0) {
            header
            if let loadError = store.dataLoadError {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                    Text(loadError)
                        .font(.caption)
                        .lineLimit(2)
                    Spacer(minLength: 4)
                    Button("打开目录") {
                        try? FileManager.default.createDirectory(at: store.dataDirectory, withIntermediateDirectories: true)
                        NSWorkspace.shared.open(store.dataDirectory)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(Color.orange.opacity(0.12))
            }
            Divider().opacity(0.55)
            Group {
                switch store.selectedTab {
                case .tasks: TaskListView()
                case .month: MonthView()
                case .stats: StatsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.primary.opacity(0.08), lineWidth: 1)
        }
        .padding(7)
    }

    private var header: some View {
        VStack(spacing: 11) {
            ZStack {
                WindowDragHandle()
                    .frame(height: 38)

                HStack(spacing: 10) {
                    HStack(spacing: 10) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 9)
                                .fill(Color.accentColor.gradient)
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(.white)
                        }
                        .frame(width: 34, height: 34)

                        VStack(alignment: .leading, spacing: 1) {
                            Text(calendarSync.scheduleCalendarName)
                                .font(.system(size: 17, weight: .semibold, design: .rounded))
                            Text(windowManager.isFloating ? "普通窗口" : "固定在桌面")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .allowsHitTesting(false)

                    Spacer()

                    Button {
                        windowManager.isFloating.toggle()
                    } label: {
                        Image(systemName: windowManager.isFloating ? "pin.slash" : "pin.fill")
                    }
                    .buttonStyle(HeaderButtonStyle(active: !windowManager.isFloating))
                    .help(windowManager.isFloating ? "固定到桌面" : "切换为普通窗口")

                    Button {
                        showDataMenu.toggle()
                    } label: {
                        Image(systemName: "ellipsis")
                    }
                    .buttonStyle(HeaderButtonStyle())
                    .popover(isPresented: $showDataMenu, arrowEdge: .top) {
                        DataMenuView()
                    }
                }
            }

            Picker("", selection: $store.selectedTab) {
                ForEach(AppTab.allCases) { tab in
                    Text(tab.rawValue).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 12)
    }
}

struct WindowDragHandle: NSViewRepresentable {
    final class DragView: NSView {
        override var mouseDownCanMoveWindow: Bool { true }
    }

    func makeNSView(context: Context) -> DragView {
        let view = DragView()
        view.wantsLayer = true
        view.layer?.backgroundColor = NSColor.clear.cgColor
        return view
    }

    func updateNSView(_ nsView: DragView, context: Context) {}
}

struct HeaderButtonStyle: ButtonStyle {
    var active = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .semibold))
            .frame(width: 30, height: 30)
            .background(active ? Color.accentColor.opacity(0.16) : Color.primary.opacity(configuration.isPressed ? 0.12 : 0.06))
            .foregroundStyle(active ? Color.accentColor : Color.primary.opacity(0.72))
            .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

struct DataMenuView: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var calendarSync: CalendarSyncService

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("清单名称")
                .font(.headline)

            TextField("名字", text: $calendarSync.scheduleOwnerName)
                .textFieldStyle(.roundedBorder)

            Text("当前显示：\(calendarSync.scheduleCalendarName)")
                .font(.caption)
                .foregroundStyle(.secondary)

            Divider()

            Text("本地数据")
                .font(.headline)
            Text("所有内容只保存在这台 Mac 上。建议偶尔导出 JSON 备份。")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("导出").frame(width: 36, alignment: .leading)
                    Button("全部") { store.exportJSON() }
                    Button("任务") { store.exportChecklistJSON(.tasks) }
                    Button("事项") { store.exportChecklistJSON(.reminders) }
                }
                HStack {
                    Text("导入").frame(width: 36, alignment: .leading)
                    Button("全部") { store.importChecklistJSON() }
                    Button("任务") { store.importChecklistJSON(.tasks) }
                    Button("事项") { store.importChecklistJSON(.reminders) }
                }
            }
            .buttonStyle(.bordered)
            .font(.callout)
            Text("JSON 备份仅导入任务和事项，不会自动同步到 Mac。")
                .font(.caption2).foregroundStyle(.secondary)
            Button("导出任务表（CSV）") { store.exportCSV() }
                .buttonStyle(.link)
            Button("打开数据目录") {
                try? FileManager.default.createDirectory(at: store.dataDirectory, withIntermediateDirectories: true)
                NSWorkspace.shared.open(store.dataDirectory)
            }
            .buttonStyle(.plain)
            .foregroundStyle(Color.accentColor)

            Text(store.dataFile.path)
                .font(.system(size: 9, design: .monospaced))
                .foregroundStyle(.tertiary)
                .textSelection(.enabled)
                .frame(maxWidth: 270, alignment: .leading)

            Divider()
            Label("Mac 日历显示与同步", systemImage: "calendar.badge.arrowtriangle.2.circlepath")
                .font(.subheadline.weight(.medium))
            Text("请在“今日 → 任务”下方选择日历并执行日程导入/回写或清单任务同步；本地任务、日程与提醒事项保持独立。")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(width: 350)
        .onAppear { calendarSync.refreshCalendars() }
    }
}
