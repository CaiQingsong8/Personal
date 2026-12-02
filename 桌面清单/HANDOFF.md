# 桌面清单项目交接

> 最后更新：2026-12-02 09:43 CST
> 交接状态：ready

## 仓库定位

- 代码仓库：`CaiQingsong8/Personal`
- 代码分支：`codex/deskflow-calendar-sync`（与 `origin/main` 一致）
- 基线版本：`1.6.15`（build `33`），最低 macOS 13.0，Universal 2
- 项目目录：`桌面清单`（本地路径 `/Users/apple/Aohua/DeskFlow-dev/桌面清单`）
- HANDOFF 路径：`桌面清单/HANDOFF.md`

## 协作记忆

- 记忆仓库：`CaiQingsong8/obsidian`（当前工作区沙盒未挂载本地 Obsidian 仓库，仅代码仓库完成同步核对）
- 记忆分支：`main`
- 说明：继续开发前如需读取历史项目笔记，请在有 Obsidian 仓库访问权限的环境中同步检查。

## 已完成

- [x] `1.6.13`（build `31`）核心功能与隔离测试已核对通过，完成交接基线文档对齐与 3 项安全加固（`data.json` 解码失败横幅与可读错误、`TaskPlanner.reorderCompletion` 跨午夜保护、`TaskEditorView` 标题去空白）。
- [x] 本机 `/Applications/桌面清单.app` 已确认运行版本为 `1.6.13`（build `31`）；最新构建产物 `桌面清单/build/桌面清单.app` 已通过 Universal 2 构建与 `codesign` 校验。
- [x] 对齐顶层 `HANDOFF.md`、`桌面清单/README.md` 与菜单过时文案。

## 未完成

- [ ] 等待用户明确下一阶段新需求后进入开发实现（当前工作区已提交并推送至 `codex/deskflow-calendar-sync` 与 `origin/main`）。
- [ ] `v1.6.8`–`v1.6.13` GitHub Release 页面与安装包附件发布状态尚未在本机核验（如需对外发版可补建）。

## 阻塞

- 无代码编译阻断；真实 EventKit / iCloud 联调与 macOS 13 实机测试受限于当前无图形交互/旧系统实机环境，需用户协助实测。

## 验证状态

- 静态与构建检查：`./build.sh` Universal 2（`x86_64 arm64`，macOS 13.0+）构建、`codesign --verify --deep --strict` 与 `lipo -archs` 校验通过（`iconutil` 沿用已有 `AppIcon-fallback.icns`）。
- 单元与回归检查：`SelfTest.swift`、`tests/CalendarSemanticsTests.swift`、`tests/TaskLunchMigrationTests.swift` 在 `RootView.swift` 最终修改后于隔离临时目录实测全部通过（`SELF_TEST_OK`、`CALENDAR_SEMANTICS_TESTS_OK`、`TASK_LUNCH_MIGRATION_OK`）。
- 真实环境实测：EventKit 权限与同步、系统通知、凌晨 `01:00` 跨夜切换、macOS 13 实机均尚未实测。

## 外部状态

- 用户真实数据目录：`~/Library/Application Support/DeskFlow/data.json`（禁止在开发/测试中删改）。
- 安装包目录：`桌面清单/build/`（含 `v1.6.3`–`v1.6.13` 构建 ZIP，已由 `.gitignore` 忽略）。

## 历史版本记录

## 2026-12-02：1.6.15 Google Tasks 双向状态同步

- 支持从 Google Tasks 拉回“已完成 / 取消完成”、标题、备注与日期变更，以及直接导入手机端新建的 Google Tasks 事项；基于 `googleTaskRemoteUpdatedAt` 精确版本号与 `localUpdatedAt` 防覆盖与防时钟偏差，合并日期时保留本地具体提醒时刻（如 `14:30`）。
- 同步改为“先拉后推”，并在应用启动及切回前台（45 秒节流）时自动静默拉取 Google Tasks 完成状态；`validWebhookURL` 同时兼容自动补全直接粘贴的 `AKfycb...` 部署 ID。
- `SelfTest.swift` 新增 `applyGoogleTaskUpdates` 双向合并、时刻保留与版本号跳过断言。

## 2026-12-02：1.6.14 事项同步联动 Google Tasks

- 新增 `GoogleTasksWebhookService.swift`：支持配置个人 Google Apps Script Web App URL、可选口令及目标列表名，并内置一键复制完整 Apps Script 脚本与连接测试功能。
- 在「今日 → 事项」点击「同步到事项」（及历史事项转日期后选择同步）时，若已配置且开启联动，自动将事项（标题、备注、日期、具体时刻、完成状态）与独立待删除队列 `pendingGoogleTaskDeletions` 同步至 Google Tasks；未授权 Mac 提醒事项时也可独立点击「同步 Google Tasks」。
- 隔离自测补充覆盖 payload 构造、`dueDay`/`timeText` 格式、`pendingGoogleTaskDeletions` 入队与清理；`build.sh` Universal 2（`1.6.14` build `32`）构建、`codesign`、`SelfTest`、`CalendarSemanticsTests` 与 `TaskLunchMigrationTests` 全部通过。真实 Google Apps Script 云端端到端请求待用户部署脚本后在界面点「测试连接」验证。

## 2026-11-26：1.6.13 任务编辑隐藏序号

- 编辑任务时名称字段只显示任务内容，保存后仍按时间生成动态序号。任务名称自身开头的数字保留。
- 隔离自测覆盖旧序号、数字开头名称和保存后的动态序号，日期语义回归通过。Universal 2 构建和签名验证通过，安装版窗口已核对编辑框内容。
- 已安装 1.6.13 build 31，安装前数据备份为 `~/Library/Application Support/DeskFlow/data-before-1.6.13.json`。安装包 SHA-256 `a66466bf17590f874716d2a27dc0e2aa6d8c3de1e840519749f29efc5fb8b65b`。

## 2026-11-26：1.6.12 历史任务与事项转日期

- 今天及过去七天的日期提供未完成任务转移入口。历史任务优先排入今天剩余空档，无法在 18:30 前完成的任务转到明天，保留任务 ID，完成后可选择仅同步原日期、今天和明天的任务到 Mac 日历。
- 相同范围的历史事项可选择目标日期，已过的定时提醒改为接下来的半点。完成后可选择仅同步所转事项到 Mac 提醒事项。
- 隔离数据测试、日期及午休回归、Universal 2 签名验证通过。已安装 1.6.12 build 30，历史任务确认界面和事项入口已检查。安装前备份为 `~/Library/Application Support/DeskFlow/data-before-1.6.12.json`。Mac 日历及提醒事项显示未连接，实际同步与旧系统实机未验证。
- 安装包 SHA-256 `84a6fa3491da7e5de166ac6bd5543cb7b91406f1a0f4e94ddb052de4fd10a89e`。

## 2026-11-26：1.6.11 任务动态排期

- 新增按开始时间动态编号，完成较后任务时将其移至未完成任务之前并重排时间。添加、修改、删除、导入与启动时更新编号，任务 ID 保持不变。
- 支持将今天未完成任务经确认转到次日，按 09:00 开始避开已完成时段，冲突的未完成任务顺延，按日期重新编号。转移后可选择仅同步涉及的两天任务到所选 Mac 日历。
- 新建任务开始超过 18:30，或工作时长大于两小时且开始超过 18:00，排到次日。优先利用 09:00 的空档，必要时顺延未完成任务。
- 隔离数据自测、午休迁移及日期语义测试通过。Universal 2 签名验证通过，已安装 1.6.11 build 29 并核对本机记录 ID 与数量，安装前备份为 `~/Library/Application Support/DeskFlow/data-before-1.6.11.json`。应用界面显示日历未连接，真实日历写入、iCloud 及 macOS 13 实机未验证。
- 安装包 SHA-256 `fe8196fcfcb4787a343d08020c966b2e12506815cf76f79d86cf2567e6515214`。

## 2026-11-12：1.6.10 每日切换与月历跳转

- 应用启动进入今日任务；运行中每日当地时间 01:00 切回当天，睡眠错过后在唤醒或重新激活时补切换，每个周期只执行一次。
- 月历任务与事项文字分别跳到对应日期的任务或事项页面，日期空白区进入该日任务；已在实际窗口确认两类跳转及启动显示当天。
- 隔离数据自测覆盖 01:00 边界、重复激活与导航状态；Universal 2 构建与签名检查通过。真实跨夜、睡眠唤醒、macOS 13 实机尚待验证。
- 已安装 1.6.10 build 28，安装前备份 `~/Library/Application Support/DeskFlow/data-before-1.6.10.json`。安装包 SHA-256 `b326183ae61c487afdd7bd45e8e57757f578c01e3960ededd1af4a801b49eea7`。

## 2026-11-12：1.6.9 新建任务自动编号

- 新建任务按实际排期日期自动添加“1. ”起的编号；当日已有任务计数，按现有最大编号继续；输入已含编号则保留。删除任务不重排旧标题，跨日排期在目标日期计算；旧任务和事项不迁移改名。
- 临时数据自测覆盖按日编号、手动编号、删除后接续、跨日排期及事项隔离；Universal 2 构建、签名验证通过。已安装 1.6.9 build 27，安装前备份 `~/Library/Application Support/DeskFlow/data-before-1.6.9.json`。
- 包 `build/DeskFlow-1.6.9-macOS13-Universal.zip` SHA-256 `ffede7041ac9d97c04e474cc04c0205ceb8b95dd554ab39d4110e4c2784bd3a1`；实际 Mac 日历同步及旧版系统未实机验证。

## 2026-11-03：1.6.8 备份整理与创建时选时间

- 右上角本地数据分为导出、导入两行，各含全部、任务、事项；导入仍仅合并所选清单类别，按 ID 去重，不自动操作 EventKit。完整备份中的日程、专注记录和计时状态仍不通过导入入口恢复。
- 新建任务可选择开始时间和工作时长，未选择时保留原智能排期和午休规则；新建事项可选具体时间，本地定时事项由系统通知提醒，同步时为空闹钟的 Mac 定时事项添加到时提醒，已有闹钟保留。
- 自测覆盖分类筛选、定时事项、手动开始时间及原排期；日期语义及午休迁移回归通过。Universal 2（macOS 13+）构建和签名检查通过；真实系统通知、EventKit 同步及低版本 Mac 尚待实机验证。
- 已安装 1.6.8 build 26，安装前备份 `~/Library/Application Support/DeskFlow/data-before-1.6.8.json`；安装包 SHA-256 `14c83a83e651c96f4ace27db7d4ec1fbd3377d8d6588838700deb01dbc191b30`。

## 2026-11-03：1.6.7 任务与事项 JSON 备份转移

- GitHub Release `v1.6.7` 已发布，标签指向 `a548fc6`；重新下载的安装包 SHA-256 与本地一致。发布页：`https://github.com/CaiQingsong8/Personal/releases/tag/v1.6.7`。
- 右上角数据菜单及“数据”菜单支持分别导出任务 JSON、事项 JSON，导入分类文件或旧完整备份中的任务和事项。导入只写清单本地数据，不调用 EventKit；按 ID 合并，已存在或待删除的记录跳过。
- 导入先校验格式并将合并结果原子写盘，写盘成功才更新内存；旧完整备份中的 Mac 日程、专注记录与计时状态不通过该入口导入。原有 ID 和 Mac 关联保留，换设备后的实际系统同步仍需实测。
- 分类导入、重复导入、删除队列保护、旧完整备份、无效 JSON 及排期回归通过；Universal 2 构建、ZIP 解压和签名检查通过。1.6.7 build 25 已安装并启动；安装前数据备份为 `~/Library/Application Support/DeskFlow/data-before-1.6.7-import.json`，启动前后任务和事项的数量与 ID 一致。
- 安装包 `build/DeskFlow-1.6.7-macOS13-Universal.zip` SHA-256：`2c3afd40769f9572423300266851ee20f0431b4e30d8d3f33c34470650bc3b68`。未实测 GUI 文件选择、新 Mac 导入和 iCloud 同步。

## 2026-11-03：1.6.6 任务午休开始时间

- GitHub Release `v1.6.6` 已发布，标签指向功能提交 `35bc49e`；GitHub 附件校验值与本机一致。发布页：`https://github.com/CaiQingsong8/Personal/releases/tag/v1.6.6`。
- 任务新建与编辑均将 12:00–14:00 内的开始时间调整至 14:00；午休前开始且跨午休的任务保留原开始时间。升级后仅对当天及未来尚未完成、指定时间的本地任务修正午休内开始时间，过去、已完成和全天任务以及提醒事项不变。
- 用户真实数据已在安装前备份至 `~/Library/Application Support/DeskFlow/data-before-1.6.6-lunch-fix.json`；启动后核对任务 ID 与数量一致，恰有一条开始时间由当日 12:00 调整为 14:00，时长保持 6 小时，提醒事项数量未变。
- `CalendarSemanticsTests`、临时目录自测与 `TaskLunchMigrationTests` 通过；macOS 13 Universal 2 构建及安装包签名验证通过。当前 Mac 已安装并启动 1.6.6 build 24；真实 Mac 日历同步及 macOS 13 实机待验证。
- 安装包 SHA-256：`2a70b1c612f643a687ec3d39ed145e9d34f879095c77042453dff3bd3562a73b`。

## 2026-11-02：1.6.5 任务午休与次日排期

- 已安装并启动 `/Applications/桌面清单.app` 1.6.5 build 23；GitHub Release `v1.6.5` 已发布，标签指向功能提交 `4c4db65`，附件校验值与本机一致。发布页：`https://github.com/CaiQingsong8/Personal/releases/tag/v1.6.5`。
- 新建任务与同步日历共用任务结束时间计算，12:00–14:00 不计入任务时长；前项结束超过 18:00 时，下一项默认在次日 9:00，次日已有任务则顺延。跨日新建后列表切换至任务日期。
- 任务列表显示开始、结束及工作时长；同步既有清单任务时，其关联日历事件结束时间可能按新午休规则更新；独立 Mac 日历日程不受影响。
- `CalendarSemanticsTests.swift` 与临时数据目录的 `SelfTest.swift` 通过，覆盖午休、18:00 边界、跨日及次日已有任务；macOS 13 Universal 2 构建、签名与 ZIP 解压验证通过。
- 安装包 `build/DeskFlow-1.6.5-macOS13-Universal.zip`：SHA-256 `cbfe0bc8f870363becbc98ebebe6972317b70a068ccb07dd25c1b21c28c813ac`。真实 iCloud 同步与 macOS 13 实机尚未验证。

## 2026-10-27：1.6.4 事项批量删除与重复显示修复

- 2026-10-29：GitHub Release `v1.6.4` 已发布，标签指向代码提交 `63d2bf1`；安装包 `DeskFlow-1.6.4-macOS13-Universal.zip` 已上传，GitHub 返回的 SHA-256 与本地一致：`52cd3d45322db5b04aa8603cfa11b8f943e0e16d25253177166f9656d40725c5`。发布页：`https://github.com/CaiQingsong8/Personal/releases/tag/v1.6.4`。
- “今日 → 事项”增加最近 30 天（含今天）的分日多选、全选及确认删除；已关联 Mac 事项写入独立待删除队列，在下次事项同步时按标识删除。任务和日历删除队列不受影响。
- 月历不再显示待删除的 Mac 事项，同一 DeskFlow UUID 的 Mac 副本只显示一次；EventKit 获取失败或删除匹配不唯一、未找到时保留待删除记录供重试。
- 同名同日但具有不同本地及 EventKit 标识的历史事项不能安全自动合并，需由用户辨认；未自动删除用户数据。
- 构建 macOS 13 目标 Universal 2 成功，签名及 plist 检查通过；独立临时数据的批量删除与持久化自测通过。已安装 `/Applications/桌面清单.app` 1.6.4 build 22 并确认进程启动。
- 尚未在真实 EventKit 账户执行事项删除和同步，也未验证 GUI 点击或 macOS 13 实机；待用户实测。没有匹配的待删除记录会持续显示为待重试。

> 最后更新：2026-10-26 17:10 CST
> 交接状态：1.6.3（build 21）已构建、安装至 `/Applications/桌面清单.app` 并启动；自测与静态检查通过。GitHub 的 `main` 与功能分支均已推送至 `e59b5a9`，`v1.6.3` 标签已验证指向该提交；GitHub Release 页面及 ZIP 附件仍未创建。

## 仓库定位

- 代码仓库：`CaiQingsong8/Personal`
- 代码分支：`codex/deskflow-calendar-sync`
- 当前基线提交：`7a4b536`（`docs: update DeskFlow 1.6.2 handoff`）
- 本轮功能提交：`6361ccb`（`fix: show local reminders and move calendar sync`）、`c3e51ac`（`fix: distinguish calendar schedule and task sync`）
- 本轮交接提交：本文件所在提交（以 `git log -1` 为准）；`v1.6.3` 发布标签指向 `e59b5a9`，该提交含 build 21 代码和交接记录。
- 当前版本：1.6.3（build 21），最低 macOS 13.0，Universal 2
- 当前版本包：`build/DeskFlow-1.6.3-macOS13-Universal.zip`
- SHA-256：`a16cc680ad17235daaefe9db2f102031a222b482f5533eb9e7a02fd93732c3f3`

## 1.6.3 修正

- [x] 月历“事项”图层合并本地事项与已授权后所选 Mac 提醒事项；本地事项即使没有 EventKit 权限也会显示。
- [x] 按 DeskFlow 事项 UUID、EventKit 事项标识和外部标识去重，同一条已同步事项优先显示本地 DeskFlow 记录。
- [x] 月历页移除日历同步面板；日程导入/回写和任务到日历同步集中在“今日 → 任务”，共享所选日历但仍是独立操作。
- [x] 提醒事项授权请求前激活应用；授权未返回时提供系统设置检查指引；未连接状态不再重复显示相同权限提示。
- [x] 保留 macOS 13 的 `requestAccess(to: .reminder)` 兼容分支；macOS 14+ 继续使用完整访问 API，并由 `#available` 守卫。
- [x] 明确两个日历操作的方向和对象：日程面板负责导入/回写 Mac 日程；任务面板负责把 DeskFlow 清单任务写入 Mac 日历。分别显示进行中和同步结果，避免任务状态覆盖日程状态。
- [x] 日程按钮命名为“回写日程”，任务面板命名为“Mac 日历清单任务同步”，按钮命名为“同步清单任务到日历”。

## 1.6.2 本轮变更

- [x] “今日”页显示“今日内容”标题，并按截图将内容切换为“任务 / 事项”。
- [x] “今日 → 任务”加入 Mac 日历同步：用户选择可编辑日历后手动同步；按任务 UUID、EventKit 事件 ID 和外部 ID 更新原事件，避免重复新增；删除任务会进入独立任务删除队列，下次任务同步时从日历删除。
- [x] 任务使用独立事件标记，日历日程导入时排除这些任务事件，月历也不重复显示任务副本；从 Mac 导入的日程仍保存在 `calendarSchedules`，由原日程面板管理并回写。
- [x] 任务删除和日程删除在同一队列中用 `kind` 分开处理；旧版缺少 `kind` 的记录继续按日程删除处理。
- [x] Mac 提醒事项同步面板只保留在“今日 → 事项”，从月历底部移除重复面板。事项只与所选 Mac 提醒事项列表互传，不同步到 Mac 日历。
- [x] 提醒事项列表动态读取 EventKit 中的真实列表，显示列表颜色；按日历 ID 保持选择，重新授权、切换列表或系统列表变化后刷新。
- [x] 月历与统计视图保持原状；节日和节气继续常显，任务、事项和专注仍可独立显示/隐藏。
- [x] 更新 macOS 日历权限说明、README 和使用说明，明确任务到日历、事项到提醒事项、日程导入回写三条独立路径。

## 验证状态

- [x] `SelfTest.swift` 在全新 `/private/tmp/DeskFlow-SelfTest-data-1.6.3-final` 数据目录通过（`SELF_TEST_OK tasks=2 reminders=1 focusRecords=1`）。
- [x] `./build.sh` 成功构建 macOS 13.0 目标的 x86_64 与 arm64 Universal 应用；`plutil -lint`、代码签名和架构检查通过。
- [x] 包内版本为 1.6.3 / build 21；Universal ZIP 完整性检查通过，SHA-256 已记录。
- [x] `iconutil` 报 `Invalid Iconset`，构建脚本回退使用已有图标并完成本地签名。
- [x] 旧版 `build/DeskFlow-1.6.2-macOS13-Universal.zip` 已删除；当前构建目录仅保留 1.6.3 ZIP。Git 历史和旧标签保留。
- [x] `/Applications/桌面清单.app` 已替换为 1.6.3 / build 21 并启动；安装后 `lsof` 确认可执行文件来自 `/Applications/桌面清单.app/Contents/MacOS/DeskFlow`。
- [ ] 未在用户 iCloud/EventKit 账户上实测授权弹窗、事项互传、日程回写及删除传播。
- [ ] 未在配偶的 macOS 13 电脑上实机安装验证；当前只完成 macOS 13 deployment target 编译。

## Git 与发行

- [x] 1.6.2 功能与交接已在 `ba29855`、`7a4b536` 提交；分支、远端 `main`、`v1.6.2` 标签已核验推送。
- [x] 1.6.3 已推送至 `codex/deskflow-calendar-sync` 与远端 `main`；两者均核验指向 `e59b5a9`。
- [x] 已创建并推送 `v1.6.3`，标签对象指向 `e59b5a9`。
- [ ] GitHub Release 页面和 Universal ZIP 附件尚未创建；需通过有写权限的 GitHub Releases UI/API 完成。
- [x] `v1.6.2` 标签已推送；截至本轮开始尚无 GitHub Release，保留其 Git 时间线。
- [x] 保留 `v1.6.0`、`v1.6.1` 标签和对应 Git 时间线；不删除历史源码或提交。
- [x] 1.6.1 既有交付记录：标签 `v1.6.1` 已推送，旧 ZIP 当时 SHA-256 为 `f1ecd1f9f723aebabf810aa134388a6ff4b3ff73ce8cc2915b9f893827a48f42`；GitHub Release 与附件当时尚未完成。该版本记录保留在 Git 历史，旧 ZIP 已从本地构建目录清理。
- [x] 1.6.1 功能提交历史保留：`47f546a`（`feat: clarify task and calendar controls`）、`a638d2f`（`docs: record DeskFlow 1.6.1 handoff`）；后续远端核验提交曾为 `99c3d17`。本轮不覆盖这些提交或标签。

## 注意事项

- 真实数据仅位于 `~/Library/Application Support/DeskFlow`；升级、重装和清理构建产物均不得删除该目录。
- 三类内容保持明确边界：Mac 日历日程导入后修改并回写；本地任务由用户主动推送到 Mac 日历；事项与 Mac 提醒事项列表双向同步。任务与事项不得互传，也不得复制成彼此的事件。
- 提醒事项授权：macOS 13 使用 `requestAccess(to: .reminder)`；macOS 14+ 使用完整访问 API，必须保持 `#available(macOS 14.0, *)` 守卫。真实授权仍须在目标 Mac 的系统弹窗/隐私设置验证。
