# 11 · 开发交接

## 2026-12-08 · 《吴家村生存指南》0.6.0 结算与 Windows 发布验收

主题分支 `feat/wu-village-release`，基线 `e3bfc57`。Change ID 为 `prepare-wu-village-windows-release`。三个结局使用真实统计和独立事故页，多个画布已检查。Windows 发布 ZIP 已原生启动，包内主线与重开、九组回归和两种画布均通过。交付包括三个实拍片段、四种场景实时数据和已签名 Android ARM64 调试包。[启动、附件和限制](devhandoff/wu-village-release.md)

下一步仍需 Android 真机与独立街口样板评审。主玩法和美术样板继续在各自入口验证。

## 2026-12-08 · 《吴家村生存指南》0.5.0 村广播与声场

主题分支 `feat/wu-village-audio` 从 `a42f8c8` 继续。Change ID 为 `add-wu-village-audio`。主试玩加入原创昼夜环境、空间脚步与事件音效、独立广播字幕。[启动、试听和验收](devhandoff/wu-village-audio.md) · [素材来路及重建](../tools/audio/README.md)

后续继续街口视觉评审、代表事件录制与双端发布。Android 真机验证补音量、通知或切后台的焦点变化、暂停恢复和持续运行。

## 2026-12-08 · 《吴家村生存指南》0.4.0 村路引导

主题分支 `feat/wu-village-navigation`，从 0.3.0 的 `f75c6d8` 开始。Change ID 为 `add-wu-village-navigation`。[启动和验收](devhandoff/wu-village-navigation.md) · [任务](../openspec/changes/add-wu-village-navigation/tasks.md)

普通入口加入六地标北向地图、朝向和即时事务指引。购票、临时追捕、货箱登记、夜间入村和靠近目标都会更新地图或目标提示。测试从普通标题进入，校准六处位置，覆盖 720p、1080p、16:10 与 20:9 桌面触控布局。下一阶段留待街口美术评审，以及有设备后的 Android 真机与双端发布验收。

## 2026-12-08 · 《吴家村生存指南》0.3.0 七条村规

| 接手问题 | 当前答案 |
|---|---|
| 分支与变更 | `feat/wu-village-p0-events` 从 `9e1c3e1` 继续。`add-wu-village-p0-events`。[OpenSpec](../openspec/changes/add-wu-village-p0-events/tasks.md) |
| 可玩内容 | 七条村规、九个 P0 事故入口、四星会面和离村／滞留／入村三种结局。本地档案记录发现与设置。 |
| 启动与回归 | Windows 原生包与实机截图见任务输出目录，命令、路线与验证见 [0.3.0 试玩交接](devhandoff/wu-village-p0-events.md)。 |
| 下一步 | Android 真机验收待设备。M4 按 GDD 打磨美术和玩法手感。独立美术工作树继续其现有评审。 |

## 2026-12-08 · 《吴家村生存指南》0.2.0 村中生活

| 接手问题 | 当前答案 |
|---|---|
| 分支与阶段 | `feat/wu-village-first-playable` 从上一可玩提交 `d57b285` 继续。新 Change ID 为 `add-wu-village-local-life`。[变更待办](../openspec/changes/add-wu-village-local-life/tasks.md) |
| 可玩内容 | 小卖部购物、搬货、给大黄加餐、村务零工、欠款补救与 E02。原送报、甘蔗事故及正常离村保留。 |
| 启动与回归 | 见 [0.2.0 试玩交接](devhandoff/wu-village-local-life.md)。编辑器仍固定 Godot 4.7.2。 |
| 下一步 | Android 真机待验。后续实现大黄凝视、其余异常与终局。 |

## 2026-12-08 · 《吴家村生存指南》Windows 首个试玩

| 接手问题 | 当前答案 |
|---|---|
| 分支与起点 | `feat/wu-village-first-playable` 从已核对的 GitHub `main` 完整提交 `5b8e2b301d9e5d6cdf51d3033d0ae62e707776c3` 建立。 |
| 设计来源 | [GDD v1.3](design/wu-village-v1.3/GDD_v1.3.md)与[首个切片评审稿](design/wu-village-v1.3/first-playable-review.md)。 |
| Change ID | `add-wu-village-first-playable`。开始前读[提案](../openspec/changes/add-wu-village-first-playable/proposal.md)及[待办](../openspec/changes/add-wu-village-first-playable/tasks.md)。 |
| 启动与已测 | 固定 Godot `4.7.2.stable.official.ed1daf0bf`，F5 从[工程配置](../像素/project.godot)启动。Windows 原生包、操作步骤、证据和 APK 位于[试玩交接](devhandoff/wu-village-first-playable-preview.md)。 |
| 状态及下一步 | In Progress。Windows 切片已可试玩。Android ARM64 已签名导出，手机多点触控、安全区、后台恢复及全流程仍待真机。Change 保持活动，收齐设备结果后再同步归档。 |

## 工程基线历史

截至 2026-12-02，维护目标为《像素》3D／2.5D 项目的工程基线。工作从[协作规则](../AGENTS.md)进入；只修改当前任务关联的目录。生产入口、控制方式及首个玩法仍待确认。

| 接手问题 | 当前答案 |
|---|---|
| 从哪里打开 | 用固定版本的 Godot 导入 [像素/project.godot](../像素/project.godot)。 |
| 造化 SDK 装到哪一步 | 工程已启用 Zaohua Platform 0.1.0。Godot 4.7.2 已通过编辑器导入和运行时单例检查。浏览器试玩仍需主场景、Web 导出预设及实际构建验证。[模块与版本](04_MODULE_INDEX.md) |
| 哪些已经跑过 | GitHub 干净检出在 Windows 上完成导入、图标加载和严格缺入口检查。工程验证已扩展至 16 项跨平台 Godot 回归，涵盖平台配置、静音和失败路径，另有 8 项仓库链接回归。图形编辑器已在 OpenGL Compatibility 下正常启动退出。真实游戏默认启动仍受缺主场景阻塞。 |
| 哪些有待验收 | 首个可玩流程、画面、相机、输入、音频及目标硬件性能，等待正式设计和场景。 |
| 哪里记录行为 | [正式工程检查规范](../openspec/specs/project-validation/spec.md)。变更 ID 为 `establish-engineering-baseline`，按 ID 从[归档目录](../openspec/changes/archive)查 proposal、design、tasks 和验收增量。 |
| 如何定位提交 | 起点 `4056564`，原始五文件基线 `5c38c5d`。治理基线 `c9e6f26`，退出码修复 `16837e6`，跨平台验收记录 `8e8e219`，工程属性、原则与决策顺序 `901b919`，双框架协作及首次任务复核 `6ffbe4f`，Godot 验证修复 `9f7b9a8`。[首次工程基线的远端验收](https://github.com/KeepingMoving/Game-XiangSu/actions/runs/46852364170) |
| 下一项决策 | 确定目标设备、3D／2.5D 视角及玩家第一次输入后的可见反馈。给出一个可以从初始状态复现的结束／重试条件，再创建第一项玩法变更。 |

根规则及两套开发框架的复核、首次任务五阶段的验收依据和历史流程缺口，都在[初始审计与逐项复核](audits/INITIAL_ARCHITECTURE_AUDIT.md)。后续 C／D 类任务按[项目简报中的协作顺序](00_PROJECT_BRIEF.md)关联设计、提案、计划与测试。[路线图](10_ROADMAP.md)记录阶段验收，[测试分册](08_TESTING_SPEC.md)列出可复制命令。
