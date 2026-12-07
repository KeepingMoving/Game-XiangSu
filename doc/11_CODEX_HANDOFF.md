# 11 · 开发交接

截至 2026-12-07，当前主场景为《尘渊行者》拾遗阁。使用 [Godot 工程](../像素/project.godot)和固定版本 4.7.2，编辑器按 F5 即可从店面出勤。浏览器使用 [Web 预设](../像素/export_presets.cfg)与本地 HTTP 服务加载导出目录。

| 接手事项 | 入口和边界 |
|---|---|
| 产品和设计 | [最新版 GDD](尘渊行者_GDD_v0.3_3D.md)、[首关运行顺序](02_CORE_GAMEPLAY.md)、[键鼠操作](06_UI_UX_SPEC.md)。 |
| 实现和规范 | [模块索引](04_MODULE_INDEX.md)；变更 ID 为 `add-remnant-walker-3d`，[正式首关规范](../openspec/specs/remnant-station/spec.md)与[工程验证规范](../openspec/specs/project-validation/spec.md)各有独立职责。 |
| 回归 | [测试命令和覆盖范围](08_TESTING_SPEC.md)。本地验证包括实际 Godot 主场景双路线和 Edge 入站交互；连续走图、光照与声音舒适度、设备性能和长期经济仍需人工试玩。 |
| 数据 | 本地存档包括正式行动、仓库和危机状态。Web 进度绑定浏览器站点数据，稳定访问同一来源可继续同一份进度。封印后用演练重玩。 |
| 后续 | 先记录首次行动能否独立找到一号车厢和维修井，以及普通撤离和深入封印的选择，再调整引导、战斗节奏与关卡布置。 |

Git 工程基线为 `5b8e2b3`，保留造化 SDK；周三尚缺主场景的检查属于[初始工程审计](audits/INITIAL_ARCHITECTURE_AUDIT.md)所述历史阶段。当前运行入口与新旧设计边界以本页和[变更记录](../CHANGELOG.md)为准。
