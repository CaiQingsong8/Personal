import AppKit
import Foundation

struct GoogleTaskSyncItem: Codable, Equatable {
    let id: String
    let title: String
    let notes: String
    let dueDay: String
    let timeText: String
    let isCompleted: Bool
    let completedAt: String?
}

struct GoogleTaskSyncPayload: Codable, Equatable {
    let secret: String
    let action: String
    let taskListName: String
    let items: [GoogleTaskSyncItem]
    let deletedIDs: [String]
}

private struct GoogleTaskWebhookResponse: Decodable {
    let ok: Bool
    let error: String?
    let created: Int?
    let updated: Int?
    let deleted: Int?
    let listTitle: String?
}

@MainActor
final class GoogleTasksWebhookService: ObservableObject {
    static let shared = GoogleTasksWebhookService()

    @Published var webhookURLString: String {
        didSet {
            UserDefaults.standard.set(webhookURLString, forKey: Self.webhookURLKey)
        }
    }
    @Published var webhookSecret: String {
        didSet {
            UserDefaults.standard.set(webhookSecret, forKey: Self.webhookSecretKey)
        }
    }
    @Published var taskListName: String {
        didSet {
            UserDefaults.standard.set(taskListName, forKey: Self.taskListNameKey)
        }
    }
    @Published var syncWithReminders: Bool {
        didSet {
            UserDefaults.standard.set(syncWithReminders, forKey: Self.syncWithRemindersKey)
        }
    }

    @Published private(set) var isSyncing = false
    @Published private(set) var statusMessage = ""

    private static let webhookURLKey = "DeskFlowGoogleTasksWebhookURL"
    private static let webhookSecretKey = "DeskFlowGoogleTasksWebhookSecret"
    private static let taskListNameKey = "DeskFlowGoogleTasksListName"
    private static let syncWithRemindersKey = "DeskFlowGoogleTasksSyncWithReminders"

    private static let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    private static let isoFormatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()

    private init() {
        webhookURLString = UserDefaults.standard.string(forKey: Self.webhookURLKey) ?? ""
        webhookSecret = UserDefaults.standard.string(forKey: Self.webhookSecretKey) ?? ""
        taskListName = UserDefaults.standard.string(forKey: Self.taskListNameKey) ?? ""
        if UserDefaults.standard.object(forKey: Self.syncWithRemindersKey) == nil {
            syncWithReminders = true
        } else {
            syncWithReminders = UserDefaults.standard.bool(forKey: Self.syncWithRemindersKey)
        }
    }

    var validWebhookURL: URL? {
        let trimmed = webhookURLString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let url = URL(string: trimmed),
              let scheme = url.scheme?.lowercased(),
              let host = url.host, !host.isEmpty else {
            return nil
        }
        if scheme == "https" { return url }
        if scheme == "http" && (host == "localhost" || host == "127.0.0.1") { return url }
        return nil
    }

    var isConfigured: Bool { validWebhookURL != nil }

    static func makeSyncPayload(
        items: [ReminderItem],
        deletedIDs: [UUID],
        secret: String,
        taskListName: String,
        itemIDs: Set<UUID>? = nil,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> GoogleTaskSyncPayload {
        let start = calendar.date(byAdding: .year, value: -1, to: calendar.startOfDay(for: now)) ?? calendar.startOfDay(for: now)
        let end = calendar.date(byAdding: .year, value: 2, to: calendar.startOfDay(for: now))
            ?? now.addingTimeInterval(730 * 86_400)

        let scopedItems = items.filter { item in
            item.dueDate >= start && item.dueDate < end && (itemIDs == nil || itemIDs!.contains(item.id))
        }
        let encodedItems = scopedItems.map { item in
            GoogleTaskSyncItem(
                id: item.id.uuidString,
                title: item.title,
                notes: item.notes,
                dueDay: dayFormatter.string(from: item.dueDate),
                timeText: (item.hasSpecificTime ?? false) ? timeFormatter.string(from: item.dueDate) : "",
                isCompleted: item.isCompleted,
                completedAt: item.isCompleted ? isoFormatter.string(from: item.completedAt ?? now) : nil
            )
        }
        let scopedDeletions = itemIDs == nil ? deletedIDs : []
        return GoogleTaskSyncPayload(
            secret: secret.trimmingCharacters(in: .whitespacesAndNewlines),
            action: "sync",
            taskListName: taskListName.trimmingCharacters(in: .whitespacesAndNewlines),
            items: encodedItems,
            deletedIDs: scopedDeletions.map(\.uuidString)
        )
    }

    func testConnection() async {
        guard !isSyncing else { return }
        guard let url = validWebhookURL else {
            statusMessage = "请先填写有效的 https:// Webhook 地址"
            return
        }

        isSyncing = true
        defer { isSyncing = false }
        statusMessage = "正在测试 Google Tasks 连接…"

        let payload = GoogleTaskSyncPayload(
            secret: webhookSecret.trimmingCharacters(in: .whitespacesAndNewlines),
            action: "ping",
            taskListName: taskListName.trimmingCharacters(in: .whitespacesAndNewlines),
            items: [],
            deletedIDs: []
        )

        do {
            let response = try await send(payload, to: url)
            let target = response.listTitle ?? "我的任务"
            statusMessage = "连接成功：目标列表“\(target)”"
        } catch {
            statusMessage = "连接失败：\(error.localizedDescription)"
        }
    }

    @discardableResult
    func syncReminders(from appStore: AppStore, itemIDs: Set<UUID>? = nil) async -> Bool {
        guard !isSyncing else {
            statusMessage = "Google Tasks 同步正在进行，请稍后重试"
            return false
        }
        guard let url = validWebhookURL else {
            statusMessage = "请先在右上角 … 填写 Google Tasks 脚本地址"
            return false
        }

        isSyncing = true
        defer { isSyncing = false }
        statusMessage = "正在同步事项到 Google Tasks…"

        let now = Date()
        let payload = Self.makeSyncPayload(
            items: appStore.reminderItems,
            deletedIDs: appStore.pendingGoogleTaskDeletions,
            secret: webhookSecret,
            taskListName: taskListName,
            itemIDs: itemIDs,
            now: now
        )
        let syncedIDs = Set(payload.items.compactMap { UUID(uuidString: $0.id) })
        let deletedIDs = Set(payload.deletedIDs.compactMap(UUID.init(uuidString:)))

        do {
            let response = try await send(payload, to: url)
            appStore.markReminderGoogleTasksSynced(ids: syncedIDs, deletedIDs: deletedIDs, at: now)
            let listLabel = response.listTitle ?? "Google Tasks"
            statusMessage = "已同步至“\(listLabel)”：新增 \(response.created ?? 0)，更新 \(response.updated ?? 0)，删除 \(response.deleted ?? 0)"
            return true
        } catch {
            statusMessage = "Google Tasks 同步失败：\(error.localizedDescription)"
            return false
        }
    }

    func copyAppsScriptToPasteboard() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(Self.appsScriptTemplate, forType: .string)
        statusMessage = "已复制 Google Apps Script 脚本到剪贴板"
    }

    private func send(_ payload: GoogleTaskSyncPayload, to url: URL) async throws -> GoogleTaskWebhookResponse {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 25
        request.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(payload)

        let (data, response) = try await URLSession.shared.data(for: request)
        if let httpResponse = response as? HTTPURLResponse,
           !(200...299).contains(httpResponse.statusCode) {
            throw NSError(
                domain: "DeskFlow.GoogleTasks",
                code: httpResponse.statusCode,
                userInfo: [NSLocalizedDescriptionKey: "HTTP \(httpResponse.statusCode)"]
            )
        }

        do {
            let decoded = try JSONDecoder().decode(GoogleTaskWebhookResponse.self, from: data)
            if !decoded.ok {
                throw NSError(
                    domain: "DeskFlow.GoogleTasks",
                    code: 2,
                    userInfo: [NSLocalizedDescriptionKey: decoded.error ?? "云端脚本返回失败"]
                )
            }
            return decoded
        } catch let decodingError where (decodingError as NSError).domain != "DeskFlow.GoogleTasks" {
            let text = String(data: data, encoding: .utf8) ?? ""
            let hint = text.localizedCaseInsensitiveContains("<html")
                ? "请将 Apps Script Web App 的访问权限设为“任何人”并使用 /exec 链接"
                : "返回内容不是有效 JSON"
            throw NSError(
                domain: "DeskFlow.GoogleTasks",
                code: 3,
                userInfo: [NSLocalizedDescriptionKey: hint]
            )
        }
    }

    static let appsScriptTemplate = #"""
// 桌面清单（DeskFlow）事项 → Google Tasks 云端同步脚本
// 使用前请先在左侧「服务 +」添加：Google Tasks API
// 建议修改下方口令（与桌面清单里的口令保持一致；两边都留空则不校验）
const SCRIPT_SECRET = '';

function doPost(e) {
  try {
    const raw = e && e.postData && e.postData.contents ? e.postData.contents : '{}';
    const payload = JSON.parse(raw);
    if (SCRIPT_SECRET && payload.secret !== SCRIPT_SECRET) {
      return jsonOut_({ ok: false, error: '口令不匹配' });
    }

    const list = resolveTaskList_(payload.taskListName || '');
    if (payload.action === 'ping') {
      return jsonOut_({ ok: true, listTitle: list.title });
    }

    const lock = LockService.getScriptLock();
    if (!lock.tryLock(15000)) {
      return jsonOut_({ ok: false, error: '云端同步繁忙，请重试' });
    }

    try {
      const existingById = loadTasksByDeskFlowId_(list.id);
      let created = 0;
      let updated = 0;
      let deleted = 0;

      (payload.items || []).forEach(item => {
        const notesParts = [];
        if (item.timeText) notesParts.push('时间：' + item.timeText);
        if (item.notes && String(item.notes).trim()) notesParts.push(String(item.notes).trim());
        notesParts.push('[DeskFlowID:' + item.id + ']');
        const targetNotes = notesParts.join('\n');
        const targetDue = item.dueDay + 'T00:00:00.000Z';
        const targetStatus = item.isCompleted ? 'completed' : 'needsAction';
        const existing = existingById.get(item.id);

        if (!existing) {
          const resource = {
            title: item.title,
            notes: targetNotes,
            due: targetDue,
            status: targetStatus
          };
          if (item.isCompleted && item.completedAt) resource.completed = item.completedAt;
          Tasks.Tasks.insert(resource, list.id);
          created += 1;
        } else {
          const existingDueDay = (existing.due || '').slice(0, 10);
          const changed = existing.title !== item.title ||
            existingDueDay !== item.dueDay ||
            (existing.notes || '') !== targetNotes ||
            existing.status !== targetStatus;
          if (changed) {
            const patch = {
              title: item.title,
              notes: targetNotes,
              due: targetDue,
              status: targetStatus,
              completed: item.isCompleted ? (item.completedAt || existing.completed || new Date().toISOString()) : null
            };
            Tasks.Tasks.patch(patch, list.id, existing.id);
            updated += 1;
          }
        }
      });

      (payload.deletedIDs || []).forEach(id => {
        const existing = existingById.get(id);
        if (existing) {
          Tasks.Tasks.remove(list.id, existing.id);
          deleted += 1;
        }
      });

      return jsonOut_({ ok: true, created, updated, deleted, listTitle: list.title });
    } finally {
      lock.releaseLock();
    }
  } catch (err) {
    return jsonOut_({ ok: false, error: err && err.message ? err.message : String(err) });
  }
}

function resolveTaskList_(name) {
  const lists = Tasks.Tasklists.list({ maxResults: 100 }).items || [];
  if (!name) {
    return lists[0] || { id: '@default', title: '我的任务' };
  }
  const hit = lists.find(l => l.title === name);
  if (hit) return hit;
  return Tasks.Tasklists.insert({ title: name });
}

function loadTasksByDeskFlowId_(taskListId) {
  const map = new Map();
  let pageToken = null;
  do {
    const resp = Tasks.Tasks.list(taskListId, {
      showCompleted: true,
      showHidden: true,
      maxResults: 100,
      pageToken: pageToken || undefined
    });
    (resp.items || []).forEach(t => {
      const m = (t.notes || '').match(/\[DeskFlowID:([^\]]+)\]/);
      if (m) map.set(m[1], t);
    });
    pageToken = resp.nextPageToken;
  } while (pageToken);
  return map;
}

function jsonOut_(obj) {
  return ContentService
    .createTextOutput(JSON.stringify(obj))
    .setMimeType(ContentService.MimeType.JSON);
}
"""#
}
