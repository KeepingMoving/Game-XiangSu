# 吴家村 0.4 引路计划

[OpenSpec 需求](../../../openspec/changes/add-wu-village-navigation/specs/wu-village-navigation/spec.md) · [任务状态](../../../openspec/changes/add-wu-village-navigation/tasks.md)

1. 从主场景启动 `tests/test_navigation_route.gd`，先断言当前 HUD 有实际世界地图和北向投影，再检查地标、目标变化以及地图与按钮的隔离。首次运行应因 0.3.0 缺功能而失败。
2. 建立 `ui/village_minimap.gd`。由 `world/village_map.gd` 提供道路、建筑和地点。以场景边界明确圆半径和投影比例。
3. 在 `session/village_guidance.gd` 根据既有状态选择目标。主场景组装地形与 HUD，不改任何已有选择或结算规则。
4. 重跑独立路径和触控模拟，Windows 图形实跑保存代表镜头。对照 GDD VIS-05、VIS-06、VIS-13 检查不遮挡和移动。
5. 用固定 Godot 导出两端。新目录解压原生包并进村，更新交接与变更记录，再提交主题分支。
