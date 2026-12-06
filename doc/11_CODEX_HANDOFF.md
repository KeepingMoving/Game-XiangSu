# 11 · 开发交接

截至 2026-12-06，《像素》工程的首个可玩切片为《诸神典当行》「独目牧场」。本轮变更编号为 `build-pawnshop-pasture`。按[协作规则](../AGENTS.md)和[模块索引](04_MODULE_INDEX.md)定位实现。

| 接手问题 | 当前答案 |
|---|---|
| 从哪里打开 | 用固定版本的 Godot 导入 [像素/project.godot](../像素/project.godot)。 |
| 造化 SDK 装到哪一步 | 工程已启用 Zaohua Platform 0.1.0。Godot 4.7.2 已通过编辑器导入和运行时单例检查。牧场现有主场景与 Web 导出预设，按对应提交的导出记录复核具体构建。[模块与版本](04_MODULE_INDEX.md) |
| 网页上实际走通什么 | Windows Edge 在独立档实际用键鼠完成空手撤离、0310 当票封铃入库 3 两、0137 当票未开渡还契。网页刷新后，余额和牧人来信均按预期保留。V 切第三人称和 F 举灯均有画面记录。 |
| 本地测试覆盖什么 | Godot 无窗口运行的[规则测试](../tools/test_pawn_run.gd)与[场景测试](../tools/test_pawn_scene.gd)均通过。普通带货撤离、还契后倒下、拿印后先还契时的回程引路、失焦暂停以及重复事件、失败重试各有对应断言。历史工程与仓库验证另见[测试分册](08_TESTING_SPEC.md)。 |
| 哪些有待验收 | 网页版还需实测受伤直至倒下、键盘搬石、引路切换、声音和目标设备帧时间。另收集新玩家对神器代价和深入动机的实际反馈。切换浏览器标签时暂停并恢复移动已验证。 |
| 哪里记录行为 | [牧场玩法规范](../openspec/specs/pawnshop-expedition/spec.md) · [本轮归档](../openspec/changes/archive/2026-12-06-build-pawnshop-pasture) · [工程检查规范](../openspec/specs/project-validation/spec.md) |
| 如何定位提交 | 起点 `4056564`，原始五文件基线 `5c38c5d`。治理基线 `c9e6f26`，退出码修复 `16837e6`，跨平台验收记录 `8e8e219`，工程属性、原则与决策顺序 `901b919`，双框架协作及首次任务复核 `6ffbe4f`，Godot 验证修复 `9f7b9a8`。[首次工程基线的远端验收](https://github.com/KeepingMoving/Game-XiangSu/actions/runs/46852364170) |
| 下一项决策 | 从现代都市地下遗址三案中选主体验，再从 20 版体素概念图中挑一到两版试做同一遭遇。保留真正位于地表城市下方的地下探索、可观察的遗物认可与撤离/通关分开结算。[世界观三案](01A_都市遗宝三案.md) · [视觉画册](art/urban-relic/lookbook.html) |

根规则及两套开发框架的复核、首次任务五阶段的验收依据和历史流程缺口，都在[初始审计与逐项复核](audits/INITIAL_ARCHITECTURE_AUDIT.md)。后续 C／D 类任务按[项目简报中的协作顺序](00_PROJECT_BRIEF.md)关联设计、提案、计划与测试。[路线图](10_ROADMAP.md)记录阶段验收，[测试分册](08_TESTING_SPEC.md)列出可复制命令。
