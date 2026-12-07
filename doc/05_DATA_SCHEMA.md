# 05 · 工程数据与配置

| 所有者 | 字段 | 初始值及用途 |
|---|---|---|
| [project.godot](../像素/project.godot) | `config_version` | 5，Godot 项目文件格式版本。引擎的精确构建另由工具版本文件固定。 |
| application | `config/name`、`config/icon` | “文明典当行”和 `res://remnant/icon.svg`。图标须能载入为有效纹理。 |
| application | `config/features` | 原文件声明 4.7 与 GL Compatibility。默认入口 `run/main_scene` 为 `res://remnant/main.tscn`。 |
| autoload、editor_plugins | `Zaohua`、`enabled` | 分别注册造化运行时节点和编辑器插件。插件提供的六项 `zaohua/capabilities/*` 开关默认关闭。[模块索引](04_MODULE_INDEX.md) |
| display | `window/stretch/mode`、`window/stretch/aspect` | `canvas_items` 与 `expand`。 |
| physics | `3d/physics_engine` | `Jolt Physics`。单位为米。场地、玩家和敌人分别使用层 1、2、4。 |
| rendering | `renderer/rendering_method` 及其 mobile 覆盖 | 均为 `gl_compatibility`。Windows 的 `rendering_device/driver.windows` 单独配置为 `d3d12`。Windows 图形编辑器实测使用 OpenGL Compatibility，设备和日志见[审计记录](audits/INITIAL_ARCHITECTURE_AUDIT.md)。 |
| 导入器 | [icon.svg.import](../像素/remnant/icon.svg.import) | 保存纹理 UID、源文件和转换参数。生成的 .ctex 放入忽略的 .godot/。 |

正式档案保存在 `user://civilization_pawnshop_v11.json`。两个轮替 JSON 快照使用递增序号，恢复最新完整的一份。上一版的 `remnant_profile_v1.json` 留在独立命名空间；旧版的乾坤匣、旧悬赏与新版寿命交易无法逐项对应。[存储实现](../像素/remnant/rules/profile_store.gd) · [兼容与回滚](adr/001-civilization-first-station.md)

- 裂隙记录固定实例、种子、已用次数、期限、核心关闭、锁死和倒灌。账册、库存、首次收录条目及已结算行动 ID 独立存储。
- 正式开局同时写入次数及待结算快照。中断后恢复原行动。战斗进度、玩家位置与状态取最近一次已保存的现场快照。
- 归器用整数微单位保存，每个百分点 300 单位，日增量 800 单位。结算按透支、死亡、封印和收藏、证据、日终的顺序提交。UI 显示值不参与判定。
- 行囊物品有实例 ID、条目 ID、格子位置、宽高与重量。电池与门证独立于行囊。[规则回归](../像素/remnant/rules/test_rules.gd)
