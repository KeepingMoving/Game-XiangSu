# 吴家村 M1 村口晨练 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 玩家从班车驶离的广场出发，亲手解决门口的小事，归还晨练卷，在吴大爷的回答里听见自己留下的影响，并能退出重进或另开一局。

**Architecture:** WorldRoot 组装场景、纯规则和存储。场景只报告已核实的动作，UI 只提交意图，规则生成待提交结果，持久化后才播放回话、奖励与反馈。

**Tech Stack:** Godot 4.7.2.stable.official.ed1daf0bf、强类型 GDScript、Jolt、Compatibility、PowerShell 7、OpenSpec 2.2.0。

**Spec:** [首切审阅稿](../specs/2026-12-12-add-wu-village-v24-morning-design.md) · [技术设计](../../../openspec/changes/add-wu-village-v24-morning/design.md) · [A01–15](../../../openspec/changes/add-wu-village-v24-morning/specs/village-morning/spec.md) · [变更任务](../../../openspec/changes/add-wu-village-v24-morning/tasks.md)

## Global Constraints

- `add-wu-village-v24-morning`，`feat/wu-village-v24`。用户已选 A，按同一 Change ID 实施。以下保留原计划步骤，勾选状态只在 OpenSpec 维护。建议同一会话连续开发，关键路径独立复核。完成状态以 OpenSpec 任务为准。
- 只动本分支。先查 git 状态、入口、局部指令、附件版本和是否新到开发包。保留 SDK 与现有测试。运行产物按仓库约定置于指定工作盘的 work 和 outputs，不提交导出包、用户档、缓存、凭据或个人路径。
- 范围为 Windows 离线键鼠。原件不改。仅晨练五节点。M1 领取三选一首签且不施放。无游戏旧档迁移。引擎、公共接口或存档破坏性变更先停该部分并做 D 类 ADR。
- 下文短路径从 `像素/wu_village/` 起算，工程设置在 `像素/project.godot`。功能目录各有 `tests/`。不新增测试框架。下列文件与命令均为拟建、拟测。每组先见针对性失败，再写最少实现，复测邻近行为。先审 diff，按路径提交，记录命令、退出码和复现步骤。遇缺陷先补能重现的失败用例。

## Review Focus

1. 两处交互重叠、对话键穿透、失焦后卡走，对应 3.1/3.2。
2. 未接先搬、双记忆回访、拒绝再来丢事实，对应 1.2/3.2。
3. 摇错方向、重复按住、不足一秒和插楔时人挡轨道，对应 4.1。
4. 开袋或交差写失败、回复尚未读完就退出，对应 2.1/4.2。
5. 载入旧事件、连续两局共用状态、导出遗漏中文或数据文件，对应 1.2/4.2/5.1。

---

## 文件和测试入口

| 路径 | 职责及拟用接口 |
|---|---|
| `morning/data/q01.json`、`morning/morning_content.gd` | 选项、指令白名单、首签池、奖项，`load_checked(path: String) -> Error`。错误包含源文件与字段路径 |
| `morning/dialogue.gd`、`morning/quest.gd` | `choices(node_id: StringName, alternate: bool) -> Array[Dictionary]` 只读。`propose(state: Dictionary, intent: Dictionary) -> Dictionary` 返回候选快照、事件或拒绝原因，不改入参。首签流随状态 |
| `morning/progress_store.gd`、`morning/session.gd` | `commit(slot: int, snapshot: Dictionary) -> Error`、`restore(slot: int) -> Dictionary`。会话 `submit(intent: Dictionary) -> Error` 统一锁入、落盘和派发，不持场景节点 |
| `world/world_root.tscn` 与同名脚本、`world/street.tscn`、`player/player.tscn` 与同名脚本、`player/interaction.gd` | 生命周期、实物地标、移动镜头、焦点与目标选择。`player/movement.tres` 暴露运动和镜头默认值 |
| `morning/door.tscn`、`morning/tree.tscn`、`morning/coil.tscn` 与各自脚本、`morning/coil_rules.gd`、`morning/coil_settings.tres` | 实物、挂点、碰撞和局部音画。`can_wedge(inside: bool, still_seconds: float) -> bool` 只判停稳门槛，实际动作另核目标和操作者 |
| `ui/hud.tscn`、`ui/dialogue_panel.tscn`、`ui/progress_menu.tscn` 与同名脚本 | 动词、便签、选句、预览、收据、继续与重开。只读已提交快照，演出不发奖励 |

在每个任务目录使用对应的 SceneTree 测试入口。仓库根示例，后续将脚本路径换成各任务所列文件。测试异常、断言失败和资源缺失必须使进程非零退出。实机输入另测。

```powershell
& $env:GODOT_BIN --headless --path ./像素 --script res://wu_village/morning/tests/test_content.gd
if ($LASTEXITCODE -ne 0) { throw '内容回归失败' }
```

## 1.1 首单数据

- [ ] 写 `morning/tests/test_content.gd`，含未知跳转、重复选项、同义改写、缺引用、非法数字、负权重用例，先确认缺数据时失败。
- [ ] 从原件取 01–05 节点正文和 q01 委托，建立内容表与类型校验，标明暂拟键和态度来源。新增本地表和未来源包只保留一个运行时读入口。
- [ ] 校验 5 节点 / 16 选择 / 2 回访条件，覆盖所有答复和错误路径。更新 `doc/05_DATA_SCHEMA.md` 并提交。

## 1.2 选择、记忆和账本

- [ ] 写 `morning/tests/test_quest.gd`。先断言改写三次、双击、拒绝后重接、问猫后再问重量、同一流水重放和旧档事件不会误接、重奖或覆盖回答。先观察失败。
- [ ] 实现纯对白和委托规则。固定种子覆盖三种签，遍历应邀、领取、插楔六种排列。只有应允且两个 FACT 成立才可交。对白态度独立，负好感补偿不混入基础奖励。
- [ ] 验证 T01–03 的规则部分、A04–07、A11–12。检查取消后重试、最高最低好感、错误目标、重复冰棍。更新 `doc/02_CORE_GAMEPLAY.md` 并提交。

## 2.1 存读

- [ ] 写 `morning/tests/test_store.gd`，用独立测试路径及可失败存储适配器，覆盖写临时文件失败、替换失败、损坏、未知版本、两槽独立。确认失败时无成功事件。
- [ ] 实现版本、校验、备份和原子替换。保存首签流、领取流水、已知事实、待读回复、会话标识、任务进度、已停档位、位置和收据。首签先落盘后展示。重试不推进随机流。
- [ ] 重建新会话读取每个快照，核对 A06、A13–15 与 T12。更新数据分册的恢复边界并提交。

## 3.1 第一幅可走动的画面

- [ ] 先确认严格 `./tools/check_project.ps1` 报缺入口。写 `world/tests/test_street.gd`，验证七点坐标、视线遮挡、2.5 米内外、走跑松键、失焦、镜头避障和安全复位。
- [ ] 建 WorldRoot、Street 和 Player，按技术设计设置层、输入及 Inspector 参数，加入体素体块、灯光、红带、红砖、蓝棚、磅秤和门猫剪影。接默认场景并在 `.github/workflows/validate.yml` 移除空工程参数，保留空工程夹具。
- [ ] 跑严格启动、场景回归、F5 真键鼠。核对 A01–02。运行时截图检查左肩、前景遮挡、手和猫；同步 `doc/03_ARCHITECTURE.md`、`doc/04_MODULE_INDEX.md`、`doc/06_UI_UX_SPEC.md` 并提交。

## 3.2 门槛和红袋

- [ ] 写 `morning/tests/test_encounter.gd`，模拟按键、鼠标、切出、菜单、选择中断和连续点击。先复现缺少门槛动作、目标误选和跨模式泄漏。
- [ ] 接门、吴大爷、猫与槐树的表现，串选项、改写、回复、红纸条、领签和再来。走问猫 → 门槛选项 Esc → 问重量，确认没有凭空完成门槛动作。G 在沟边请大爷扶正。按 Q 或数字不替代劳动。
- [ ] 录下 A03–05 和 A06 开袋的近景和声音，A06 完整重启取证放到 4.2，对照 0.4 秒停手、0.5 秒音差、2.2 秒便签和对话暂停。实查 1280×720、1920×1080 与宽窗。更新 UI、`doc/07_ART_AUDIO_VFX_SPEC.md`、资源出处与可重建方法并提交。

## 4.1 一次只摇一档

- [ ] 写 `morning/tests/test_coil.gd`。先测左、右、左、左，长按、挡道、失焦、0.99/1.00 秒、出圈重入、移速超限、错误卷、拉绳复位、半途退出。
- [ ] 实现固定步轨道、左右把手、水管提示、楔点和猫提示。每次受理后锁到停档，按实体位置和速度取样。按键、动画结束、送货卷、按 Q 都不能直接写入归位。
- [ ] 实走 A07 先搬后接到可交差，再复跑 A08–10，核实不会夹住角色、插楔时只提交一次，失误后仍可手摇。更新玩法、参数和声音分册并提交。

## 4.2 收据与再玩

- [ ] 写 `world/tests/test_morning_loop.gd`，先验应邀前不发奖、取消预览、双击、回话时强退、读后继续、新局再回原档。
- [ ] 接预览、豆腐脑回复、独立收据与继续菜单，串起 A06–07、A11–15。分别从正常入口实走先领、先搬、先接，关闭整个进程后重开，核对两份档位、旧事件、先前对话和奖励。
- [ ] 更新 `doc/08_TESTING_SPEC.md` 的实际回归入口与覆盖范围并提交。核对所有前序测试仍通过。

## 5.1 验收入口

- [ ] 通跑上列七个测试脚本、下列检查和独立审查。每步核退出码和错误日志，缺陷先留复现、加失败用例，修复后重跑。

```powershell
./tools/check_project.ps1
./tools/check_repository.ps1
./tools/test_project_check.ps1
./tools/test_repository_check.ps1
openspec validate add-wu-village-v24-morning --strict
openspec validate --all --strict
git diff --check
git diff --cached --check
```

- [ ] 增加普通 Windows Desktop 导出预设，核实匹配模板、JSON、中文字体及许可。输出到任务 outputs，换目录离线启动，走首次输入 → 回话 → 搬运 → 交差 → 重启 → 再玩。逐场景区分规则测试、故障注入和真实按键。若日后另交 Web，另从 Godot Web 导出、HTTP 和 Edge 检查焦点、按住、松开、点击及切窗。

## 5.2 人能读懂并交接

- [ ] 同设备同构建 1080p 预热 30 秒，沿同一路线采样 3 次各 90 秒，含门口转身、摇轮和 UI。列明 CPU/GPU 与帧间隔中位数、P95/P99、最长帧、物理步、绘制调用、峰值内存、加载时间和最慢帧原因；采不到的项写明。先以 60 FPS、帧间隔 P95 ≤16.67 毫秒为候选预算，不用平均数替代。
- [ ] 交付短操作卡、启动文件、实机截图与音画记录。按审阅稿记录五人首次行动和回忆。未招齐或未测明确保留，不代填。玩法证据按 A01–15 关联，M2 才测试第二解。
- [ ] 更新性能、路线、交接、CHANGELOG 和验收记录。仅已验证项记 Implemented，记录独立提交、推送后的完整 SHA 和 CI。验收后依流程同步、归档并复查链接与全量规范。
