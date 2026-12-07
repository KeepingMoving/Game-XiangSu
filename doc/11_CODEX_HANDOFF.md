# 11 · 开发交接

当前主场景是《文明典当行》的岁余旧物铺。用固定版本 Godot 4.7.2 打开[工程](../像素/project.godot)，按 F5，从城区沙盘进入青铜诡面站。桌面浏览器需通过本地 HTTP 服务打开导出目录，稳定使用同一浏览器和端口才能继续同一站点数据。

| 接手问题 | 当前入口 |
|---|---|
| 哪份设计适用 | [《文明典当行》GDD v1.1](design/文明典当行_GDD_v1.1.md)、[首关 LDD v1.1](design/levels/文明典当行_第一关青铜诡面站_LDD_v1.1.md)。v0.3 留作历史记录。 |
| 玩法和操作 | [现场闭环](02_CORE_GAMEPLAY.md)及[键鼠输入](06_UI_UX_SPEC.md)。 |
| 模块如何组织 | [模块索引](04_MODULE_INDEX.md)、[架构和依赖](03_ARCHITECTURE.md)、[镜头与存档决策](adr/001-civilization-first-station.md)。当前验收条件见[首关正式规范](../openspec/specs/remnant-station/spec.md)，此次变更见[实施归档](../openspec/changes/archive/2026-12-07-implement-civilization-pawnshop/tasks.md)。 |
| 怎样复现 | [测试分册](08_TESTING_SPEC.md)。运行正式或演练前可在沙盘查看三档条件。规则夹具和实场夹具使用临时档，不覆盖玩家档。 |
| 中断后怎么办 | 独立 v1.1 档案保存已扣次数和最近的行动检查点；在店面选择继续未完行动。主动放弃按失联结算。 |
| 下一步验证 | 真实玩家从简报到撤离的耗时与抉择、五到十名新手的理解反馈、目标 PC 的帧时间及长期经济。完整多城区和解咒剧情见[路线图](10_ROADMAP.md)。 |

操作美术变更编号为 `polish-station-controls-and-art`。用户提供的原始设计位于设计目录，当前输入、40° 默认镜头和战术界面以[界面分册](06_UI_UX_SPEC.md)为准。浏览器预览沿用端口 8174 与 v1.1 存档，旧标签页刷新后可从旧物铺接续。
