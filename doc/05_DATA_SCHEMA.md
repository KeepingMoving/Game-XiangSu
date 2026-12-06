# 05 · 工程数据与配置

| 所有者 | 字段 | 初始值及用途 |
|---|---|---|
| [project.godot](../像素/project.godot) | `config_version` | 5，Godot 项目文件格式版本。引擎的精确构建另由工具版本文件固定。 |
| application | `config/name`、`config/icon` | “诸神典当行”和 `res://pawn/ui/pawn_seal.svg`。图标须能载入为有效纹理。 |
| application | `config/features` | 原文件声明 4.7 与 GL Compatibility。`run/main_scene` 指向 `res://pawn/main.tscn`。 |
| autoload、editor_plugins | `Zaohua`、`enabled` | 分别注册造化运行时节点和编辑器插件。插件提供的六项 `zaohua/capabilities/*` 开关默认关闭。[模块索引](04_MODULE_INDEX.md) |
| display | `window/stretch/mode`、`window/stretch/aspect` | `canvas_items` 与 `expand`。 |
| physics | `3d/physics_engine` | `Jolt Physics`。牧场 Y 向上，距离按米显示。地形、玩家、石羊的碰撞层值分别为 1、2、4。 |
| rendering | `renderer/rendering_method` 及其 mobile 覆盖 | 均为 `gl_compatibility`。Windows 的 `rendering_device/driver.windows` 单独配置为 `d3d12`。Windows 图形编辑器实测使用 OpenGL Compatibility，设备和日志见[审计记录](audits/INITIAL_ARCHITECTURE_AUDIT.md)。 |
| 导入器 | [pawn_seal.svg.import](../像素/pawn/ui/pawn_seal.svg.import) | 保存纹理 UID、源文件和转换参数。生成的 .ctex 放入忽略的 .godot/。 |

本地账本保存在 `user://pawn_profile.cfg`。`profile` 段保存 `version=1`、非负整数 `wallet` 和布尔值 `cleared`。缺少存档时从零开账，不能识别的版本、损坏字段和读取失败会保留原件。写入先落同目录临时文件，再替换正式存档。写盘失败时还契或撤离保持可重试，本轮货物仍在。

首通在还契时写入，金额在安全登船时追加。票号、体力、灯签、携带物品及方块变化只在本轮有效。Web 环境报告用户文件系统不能持久保存时，柜台会提示「临时账册」。刷新或关闭页面可能丢失进度。在同一站点复核持久化的步骤见[测试分册](08_TESTING_SPEC.md)。[账本实现](../像素/pawn/rules/pawn_profile.gd)
