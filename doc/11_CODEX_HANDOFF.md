# 11 · 开发交接

## 2026-12-13 · 天上那桌

分支 `feat/wu-village-v24`。主功能 `8cd01ceebb387086fb267d77e3da5eac034776fd`，屋檐浮签修正 `8ed4345797ad534cfb4806a396ad1ff081eb9ed6`。从 [play-wu-village-v5](../openspec/changes/play-wu-village-v5/proposal.md) 进入[设计](../openspec/changes/play-wu-village-v5/design.md)、[任务](../openspec/changes/play-wu-village-v5/tasks.md)及[原件与覆盖](design/wu-village-v5/README.md)。保留其他分支工作。用 Godot 4.7.2 打开 [工程](../像素/project.godot) 按 F5，第一张票上菜，第三张票读旧档。Windows 预设导出同一入口。WASD 走，右键拖转，左键抛，空格接，C 观察，M 查乡亲位置。

[工程与游戏实测](08_TESTING_SPEC.md)和[性能](09_PERFORMANCE_SPEC.md)已记录。只做三桌试玩，点位由原图决定，不采用参考图的单院布局。六人首测 0/6。先观察能否通过环境认人、第二手失误后愿不愿重试，再决定赶路和提示强度。通过真人验收后再同步归档。回退依次反向撤销浮签修正和主功能，无存档迁移。交接提交用 git log -1 -- doc/11_CODEX_HANDOFF.md 查询。

## 2026-12-13 · 乡村票据版

`feat/wu-village-v24` 功能提交 `a322ab2e8c9ca88bc4b4f55432109ff8a635f5c8`，OpenSpec [restyle-wu-village-v24-ui](../openspec/changes/restyle-wu-village-v24-ui/proposal.md)。用 Godot 4.7.2 导入 像素/project.godot，F5 选走进村子或选择进度。街上 Tab 看账，谈话 Tab 换说法。已测 11 场景、83 资源、16 组回归及 Windows 导出包重进、交差与另开新档。详见[验收与限制](audits/WU_VILLAGE_V24_PRINT_UI.md)。存档沿用原格式。待新玩家核对选项层级、物资图标和窄屏阅读，再同步归档。回退功能提交可恢复上版界面。

## 2026-12-13 · 老槐庄到访

在 `feat/wu-village-v24` 检出 `61e37516cd2f00edbdc2d01459731ae7ff83b563` 或后续交接提交。`enhance-wu-village-v24-arrival` 的[提案](../openspec/changes/enhance-wu-village-v24-arrival/proposal.md)、[任务](../openspec/changes/enhance-wu-village-v24-arrival/tasks.md)和[验收](audits/WU_VILLAGE_V24_ARRIVAL.md)互引。Godot 4.7.2 打开 `像素/project.godot` 按 F5，或运行 Windows 的吴家村.exe。先走进村子，有档先选位置。已测 11 场景、74 资源、12 组回归、两档重启及交差。先约玩家观察下车、手摇、找路，视觉和手感确认后再归档。下一步优先让第一栋室内有可验证的进出与发现。回退功能提交可恢复旧入口，无需迁移存档。

## 2026-12-12 · 吴家村 v2.4 「第七只猫」Windows 首切

- 分支 `feat/wu-village-v24` 从通用 `main@5b8e2b301d9e5d6cdf51d3033d0ae62e707776c3` 建立。保留其他分支和原工作区。在此分支干净检出后打开 [Godot 工程](../像素/project.godot)，不要把源码复制到其他游戏分支。
- 用户已选 A，活动变更 [add-wu-village-v24-morning](../openspec/changes/add-wu-village-v24-morning/proposal.md)。[设计](../openspec/changes/add-wu-village-v24-morning/design.md) · [任务](../openspec/changes/add-wu-village-v24-morning/tasks.md) · [全作去向](design/wu-village-v2.4/coverage.md) · [实测与限制](audits/WU_VILLAGE_V24_MORNING.md)。只完成村口晨练。三份原件齐全，未含排演与 JSON 源包，五节点按全稿重建，态度映射暂定。收到源表先做键和兼容性比对。
- 提交 `607835a` 原件，`191f8b5` 提案，`73ef176` 规则和存档，`c85defdbbdb3152727f759c75aea7f06e0d3040e` 默认入口及闭环，[Ubuntu CI 通过](https://github.com/KeepingMoving/Game-XiangSu/actions/runs/48971822183)。交付代码 `075c4c21393d305bcfd929e0edc1b9c5d3ed4af9` 追加相机净距修复与回归。最新文档提交用 `git log -1 --format=%H -- doc/11_CODEX_HANDOFF.md` 定位。远端通过 `git ls-remote origin refs/heads/feat/wu-village-v24` 核对。手动触发 validate.yml 后按 head SHA 查运行结果。
- Godot 4.7.2.stable.official.ed1daf0bf。根目录 PowerShell 7 运行 `& $env:GODOT_BIN --path ./像素`，或编辑器 F5。Windows 包解压后双击「吴家村.exe」。WASD 走，鼠标转头，E 开口，V 看目标，数字选句，空格继续，滚轮换目标，G 搭手，Esc 选进度。两位置自动保存，返工回退不用删除 `user://wu_village_v24/morning/`。
- [本地验证](08_TESTING_SPEC.md)通过严格启动 9 场景 60 资源、十组游戏回归、工程夹具 16 项、仓库夹具 8 项及单项和全量严格规范检查。EXE 经窗口消息实走，含中断重启和第二档。声音演示与[性能](09_PERFORMANCE_SPEC.md)使用开发快照。交付物在本任务 outputs，工作盘绝对路径只随交付给出。
- 下一步优先观察五名新玩家下车后的第一步、卡点和对旧话的反应，目前 0/5。再测低配与最长帧。手摇以外的搬法、三签施放和后续档位进 M2。真人验收后再同步归档。若回退，用独立反向提交按交付记录、相机、入口与 CI、规则顺序撤销，保留原件、旧工作区和玩家进度。破坏存档、公共接口或升级引擎先走 D 类。

## 2026-12-02 · 通用工程基线记录

以下保留基线建成时的结论。工作从[协作规则](../AGENTS.md)进入。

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
