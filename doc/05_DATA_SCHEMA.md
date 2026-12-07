# 05 · 工程数据与配置

| 所有者 | 字段 | 初始值及用途 |
|---|---|---|
| [project.godot](../像素/project.godot) | `config_version` | 5，Godot 项目文件格式版本。引擎的精确构建另由工具版本文件固定。 |
| application | `config/name`、`config/icon` | “尘渊行者”和 `res://remnant/icon.svg`。图标须能载入为有效纹理。 |
| application | `config/features` | 原文件声明 4.7 与 GL Compatibility。默认入口 `run/main_scene` 为 `res://remnant/main.tscn`。 |
| autoload、editor_plugins | `Zaohua`、`enabled` | 分别注册造化运行时节点和编辑器插件。插件提供的六项 `zaohua/capabilities/*` 开关默认关闭。[模块索引](04_MODULE_INDEX.md) |
| display | `window/stretch/mode`、`window/stretch/aspect` | `canvas_items` 与 `expand`。 |
| physics | `3d/physics_engine` | `Jolt Physics`。单位为米。场地、玩家和敌人分别使用层 1、2、4。 |
| rendering | `renderer/rendering_method` 及其 mobile 覆盖 | 均为 `gl_compatibility`。Windows 的 `rendering_device/driver.windows` 单独配置为 `d3d12`。Windows 图形编辑器实测使用 OpenGL Compatibility，设备和日志见[审计记录](audits/INITIAL_ARCHITECTURE_AUDIT.md)。 |
| 导入器 | [icon.svg.import](../像素/remnant/icon.svg.import) | 保存纹理 UID、源文件和转换参数。生成的 .ctex 放入忽略的 .godot/。 |

局外存档版本为 1。两个轮替 JSON 快照带有单调递增版本号，载入其中最新的有效快照。行动开始登记待结算记录；封印和背包保护状态及时写入。意外退出后回收允许保护的物品，按失联结算一次。正式档案记录店款、危机、关闭状态、功绩、仓库、展柜和预购补给。测试可注入隔离存档路径。[存储实现](../像素/remnant/rules/profile_store.gd) · [规则测试](../像素/remnant/rules/test_rules.gd)
