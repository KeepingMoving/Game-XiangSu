# 11 · 开发交接

## 2026-12-08 · 吴家村美术管线审阅

分支 `feat/wu-village-art-pipeline` 从试玩提交 `d57b285` 建立，Change ID 为 `establish-wu-village-art-pipeline`。本轮重新核实原件、基线实机和三项生产工具。[工具审计与实机图](audits/WU_VILLAGE_ART_PIPELINE_AUDIT.md) · [范围与取舍](../openspec/changes/establish-wu-village-art-pipeline/design.md) · [实施计划](superpowers/plans/2026-12-08-establish-wu-village-art-pipeline.md)

仍可用 F5 启动原试玩。基线严格启动、65 项规则、90 项入口、10 项触控模拟、98 项窗口路线均已通过。首个美术关卡等待实施确认；随后在独立关卡制作六项资产并提交截图。全村推广另待用户认可，Android 真机待测。交接时应检查生活玩法分支的新提交和本地改动，再处理接口衔接。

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
