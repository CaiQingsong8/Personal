# 桌面清单项目交接

> 最后更新：2026-12-01 08:53 CST
> 交接状态：ready（已完成 1.6.13 基线核对与文档对齐，待继续开发新功能）

## 仓库定位

- 代码仓库：`CaiQingsong8/Personal`
- 当前分支：`codex/deskflow-calendar-sync`（与 `origin/main` 同指 `141dfda`）
- 基线提交：`141dfda`（`DeskFlow 1.6.13 编辑任务隐藏序号`）
- 标签：`v1.6.13`（已推送；历史标签 `v1.6.0`–`v1.6.12` 保留）
- 项目目录：`桌面清单`（在 `/Users/apple/Aohua/DeskFlow-dev/桌面清单`）
- 版本：`1.6.13`（build `31`），最低 macOS 13.0，Universal 2
- 详细交接：[`桌面清单/HANDOFF.md`](桌面清单/HANDOFF.md)

## 当前状态与已验证基线

- 本机安装版本 `/Applications/桌面清单.app` 已核对为 `1.6.13`（build `31`）；最新工作区已完成安全加固构建（`data.json` 解码失败锁定提示、`reorderCompletion` 跨午夜保护、`TaskEditorView` 标题去空白及菜单文案修正），待需要时可更新安装到 `/Applications/桌面清单.app`。
- 隔离测试 `SelfTest.swift`、`tests/CalendarSemanticsTests.swift`、`tests/TaskLunchMigrationTests.swift` 已在临时数据目录通过，未触碰真实用户数据。
- 详细功能清单与近期迭代记录见 [`桌面清单/HANDOFF.md`](桌面清单/HANDOFF.md) 与 [`桌面清单/桌面清单-使用说明.md`](桌面清单/桌面清单-使用说明.md)。

## 外部依赖与未验证项

- 真实 iCloud / EventKit 授权弹窗、Mac 日历互传、Mac 提醒事项双向同步与删除传播。
- 本地定时事项与番茄钟真实系统通知、凌晨 `01:00` 自动切回今日及睡眠唤醒补切。
- 配偶 macOS 13 实机安装与旧版提醒事项授权链路实测。

## 重要约束

- 保留既有 Git 时间线与历史标签，不覆盖远端历史。
- 真实数据位于 `~/Library/Application Support/DeskFlow`，升级或测试时不得删除；自动化测试必须通过 `DESKFLOW_DATA_DIR` 指向临时目录。
- Mac 日历日程、本地清单任务（单向同步日历）与提醒事项（双向同步提醒列表）保持独立模型、同步服务、标识与删除队列。
