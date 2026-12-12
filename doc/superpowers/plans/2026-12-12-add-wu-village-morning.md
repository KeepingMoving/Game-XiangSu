# 吴大爷的晨练 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**目标**　把 `add-wu-village-morning` 的推荐方案 B 做成可独立启动、能复玩并可比较称呼变化的 Windows 试玩。

**架构**　入口组装局内对象，纯规则只收意图与已采样事实，UI 与视听读取同一份结算。局内组件随重开释放，外部服务由入口按需传入。

**技术栈**　Godot 4.7.2.stable.official.ed1daf0bf、静态类型 GDScript、Jolt、GL Compatibility、PowerShell 7、OpenSpec 2.2.0。

**依据**　[审阅稿](../specs/2026-12-12-add-wu-village-morning-design.md) · [技术设计](../../../openspec/changes/archive/2026-12-12-add-wu-village-morning/design.md) · [正式验收规范](../../../openspec/specs/wu-village-morning/spec.md) · [任务状态](../../../openspec/changes/archive/2026-12-12-add-wu-village-morning/tasks.md)

## Global Constraints

- 2026-12-12 用户已确认方案 B，按上述同一编号执行，工作步骤与 OpenSpec 任务号对应，变更进度只在 tasks.md 维护。下列新增路径与命令均为计划。
- 从仓库根运行。以下 `res://` 对应 `像素/`，相对游戏路径以 `像素/village/` 起算。功能测试就近放入各自 tests。资源源件、UID、导入和共享预设入库。缓存、临时数据与原生包放指定工作盘的任务 work 和 outputs，导出前将 `$out` 设为其 outputs 绝对路径。
- 1 单位 1 m，图北 +Z 映射引擎 -Z，物理步判定，视觉帧表现。玩法参数、文本和奖励源于 `res://data/*.json`，场景资源选数据源与相机参数。无引擎升级、SDK 改动或新增外部框架。
- 每组先有失败证据，再补最小实现，绿灯后检查相邻功能、文档和暂存差异，按列明路径提交。发现 Bug 先复现定位和补回归。以下测试命令成功须同时满足返回码 0、用例数非零、无引擎错误及指定断言通过，缺文件或跳过用例不算通过。

## Review Focus

1. 树下先按 E、重复按回答或交差，不能领双份，见 1.1。
2. 背朝牌坊、墙后瞄准、切出窗口，不能镜像导航、穿墙操作或粘键，见 2.1。
3. 放错位置、UI 连点、身上没有冰棍，不能丢卷、串键或卡在送礼，见 3.1。
4. 最后一帧转身、松手或掉焦，必须按当帧姿态且取消优先，见 4.1。
5. 结算时残留补间、鼠标捕获及信号，不得污染下一局，见 5.1。

---

## 1.1 数据和规则 · B1–D1

新增 `rules/tests/test_morning.gd`（独立 SceneTree 入口）、`rules/morning_data.gd`、`rules/morning_data.tres`、`rules/morning_run.gd`。新增 `res://data/` 下 `quests.json`、`npcs.json`、`items.json`、`abilities.json`、`morning.json`。本组不创建游戏场景。

- [ ] 先写 `test_three_replies_and_turn_in_once`。对 1/2/3 分别断言 `assert(run.snapshot().affinity == [12,15,11][i])`（i 为从零起的用例索引），三路逐步交差后为 32/35/31，重复交差仍 30 口碑。另测首次缺引用、选项非三、重复 ID、先领物、吃后再送和 39/40 改口。
- [ ] 运行 `& $env:GODOT_BIN --headless --path ./像素 --script res://village/rules/tests/test_morning.gd`，记录尚无合法数据和规则时失败的位置。
- [ ] 定义 MorningData 资源的 `load_checked() -> Dictionary`，成功含已校验记录，失败含文件、ID 和原因。按 §6 规范名建立最小记录，校验每个奖励可解析。MorningRun 用 `_init(data: Dictionary) -> void`、`submit(action: StringName, facts: Dictionary) -> Dictionary`、`snapshot() -> Dictionary`，结果含 `ok/reason/events/state`，快照不暴露可变引用。只接受阶段允许的 `reply/draw/pack/place/turn_in/eat/gift`。无效意图零副作用。
- [ ] 重跑同一命令，核对 `PASS morning_rules` 和无 UI 独立运行。更新 `doc/02_CORE_GAMEPLAY.md`、`doc/05_DATA_SCHEMA.md`，提交 `feat(village): 定义晨练数据与一次性结算`。

## 2.1 入口与中轴 · A1–A2

新增 `morning.tscn`、`morning.gd`、`world/axis.tscn`、`world/axis.gd`、`player/walker.tscn`、`player/walker.gd`、`player/focus.gd` 和 `world/tests/test_axis.gd`。修改 `像素/project.godot` 与 `.github/workflows/validate.yml`。

- [ ] 先写 `test_gate_axis_and_ray`，断言 `assert(to_world(Vector3(0,0,-210)) == Vector3(0,0,210))`，回读保留图坐标，朝北时 D 向东，挡墙阻断 E/Q，走速 5.5、冲刺 8.5、停 1.5 秒回满，切窗清意图。
- [ ] 用 `& $env:GODOT_BIN --headless --path ./像素 --script res://village/world/tests/test_axis.gd` 确认缺场景时失败。
- [ ] 入口读 1.1 的资源并持有一局。实现 `to_world(p: Vector3) -> Vector3`、`to_map(p: Vector3) -> Vector3` 和 `sample_target(max_m: float) -> Dictionary`，输出 ID、距离及通视。按设计搭中轴、沟、垫、桶位、施工边与地标剪影，穿沟可回，垫子无软锁。接 WASD/Shift/Space、鼠标、E/Q/G/Tab/Esc 和三项选择。配置主场景，同提交去掉 CI 的 `-AllowEmptyProject`，保留夹具对空工程的覆盖。
- [ ] 重跑至 `PASS axis`，运行 `./tools/check_project.ps1` 严格通过，F5 验相机、首按 W、转向、遮挡和失焦。同步 `doc/03_ARCHITECTURE.md`、`doc/04_MODULE_INDEX.md`、`doc/06_UI_UX_SPEC.md`，提交 `feat(village): 接通南牌坊到老槐树的默认入口`。

## 3.1 交差与改口 · B1–D1、G1

新增 `morning/errand.tscn`、`morning/errand.gd`、`morning/tests/test_errand.gd`、`ui/morning_hud.tscn`、`ui/morning_hud.gd`、`morning/feedback.gd`，由 `morning.gd` 接入。

- [ ] 先写 `test_errand_in_scene`，验证键鼠等价、Esc 取消、Q 超 4 m 无效、垫外不丢袋、垫内只放一次、E 交差才加口碑。原地送礼断言 `assert(state.affinity == 47 and state.reputation == 30)`，无冰棍时不显示选择。
- [ ] 运行 `& $env:GODOT_BIN --headless --path ./像素 --script res://village/morning/tests/test_errand.gd`，确认尚无场景交差入口的失败。
- [ ] HUD 发出 `intent_submitted(action: StringName, facts: Dictionary)`，入口复核目标和垫子范围后调用 1.1。HUD 的 `present(state: Dictionary) -> void` 与表现的 `play_events(events: Array) -> void` 分别渲染快照与一次性事件。接三色袋、垫子、钢卷、金问号、派活条和落地声。继续时先解决手中冰棍的去留，之后才启动散步。
- [ ] 同命令至 `PASS errand`，720p/1080p 从正常入口实看中文、双重提示、垫旁停留与鼠标捕获。登记 `doc/07_ART_AUDIO_VFX_SPEC.md` 源件、许可及替换约束，提交 `feat(village): 让玩家亲手装袋送卷并交差`。

## 4.1 目击和翻桶 · E1–E3

新增 `square/witness.gd`、`square/rummage.gd`、`square/patrol.gd`、`square/tests/test_bin.gd`、`res://data/trash_bins.json`。修改 `morning.gd`、`rules/morning_run.gd`、`ui/morning_hud.gd` 和 `world/axis.tscn`。

- [ ] 先写 `test_witness_at_completion`，断言 `assert(sees(12.0, 0.35, true))`、`assert(not sees(3.5, 1.0, false))`，覆盖 3.5 m 背身、12.01 m、点积 0.349、1.19 秒打断、完成帧朝向翻转、最末帧松手及持键重复。实景对照同一站位的墙与无遮挡。
- [ ] 运行 `& $env:GODOT_BIN --headless --path ./像素 --script res://village/square/tests/test_bin.gd`，确认目击结果缺失的失败。
- [ ] 实现 `sees(distance_m: float, facing_dot: float, clear: bool) -> bool` 和 `advance_hold(delta: float, eligible: bool) -> bool`。固定步先清无效输入，蓄满时以实时射线和姿态提交 `rummage`，一次性落物与记账。接入巡看、蓄力环和对话暂停，赠钢块复用 gift。
- [ ] 重跑至 `PASS bin`。从 47/30 验背向仍 47/30，正面 32/25，送钢块回 47/25。更新 `doc/02_CORE_GAMEPLAY.md`，提交 `feat(village): 让转身和视线决定翻桶反馈`。

## 5.1 收尾和重试 · F1–F2

新增 `ui/summary.tscn`、`ui/summary.gd`、`tests/test_replay.gd`，修改 `morning.gd`、`ui/morning_hud.gd`、`rules/morning_run.gd`。

- [ ] 写 `test_three_restarts`，三条路线依次从奖状或 Tab 收尾，重开断言 `assert(state.reputation == 0 and state.affinity == 10 and state.items.is_empty())`，查钢卷、目标、桶、事件次数和释放后节点数。
- [ ] 用 `& $env:GODOT_BIN --headless --path ./像素 --script res://village/tests/test_replay.gd` 确认缺少重开时失败。
- [ ] 使用 `finish_run() -> void` 从已完成快照出结算，入口 `restart_run() -> void` 释放整局后重建。屏蔽连点，不写存档。
- [ ] 重跑至 `PASS replay`，F5 实测退出重进。将五个入口及预期写入 `doc/08_TESTING_SPEC.md`，提交 `feat(village): 结算本次晨练并重开`。

## 6.1–6.2 正常入口交付 · A1–G1

- [ ] 先查未配置 Windows 预设时缺失的导出条件。增加 `像素/export_presets.cfg` 中 `Windows Desktop`，纳入 `data/*.json`，不提交个人路径或证书。执行 `& $env:GODOT_BIN --headless --path ./像素 --export-release "Windows Desktop" "$out/WuVillage.exe"`，核验退出码和文件，检查打包后入口、数据和中文字体。
- [ ] 移至独立成品目录启动，按 A1–G1 操作并与 F5 对照，保存牌坊、沟边、转身和奖状的实际画面与版本说明。按设计采样帧时，记录 `doc/09_PERFORMANCE_SPEC.md` 和新增 `doc/audits/WU_VILLAGE_MORNING.md`。交付可直接启动文件、操作卡、三项观察问题和已知限制。
- [ ] 运行 `./tools/check_project.ps1`、`./tools/check_repository.ps1`、`./tools/test_project_check.ps1`、`./tools/test_repository_check.ps1`和上述五组回归，逐项无失败。执行 `openspec validate add-wu-village-morning --strict`、`openspec validate --all --strict`，对照场景证据并独立审查。
- [ ] 同步相关分册、CHANGELOG、交接与任务勾选，验 `git diff --check`、`git diff --cached --check` 及实际差异，分开提交交付与审查修复。推送核对远端完整 SHA 和匹配事件的 CI。真人体验待验须单列。按变更工作流另行处理验收后的同步与归档。
