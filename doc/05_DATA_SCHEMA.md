# 05 · 工程数据与配置

| 所有者 | 字段 | 初始值及用途 |
|---|---|---|
| [project.godot](../像素/project.godot) | `config_version` | 5，Godot 项目文件格式版本。引擎的精确构建另由工具版本文件固定。 |
| application | `config/name`、`config/icon` | “像素”和 `res://icon.svg`。图标须能载入为有效纹理。 |
| application | `config/features` | 原文件声明 4.7 与 GL Compatibility。默认入口将由首个场景变更写入 `run/main_scene`。 |
| autoload、editor_plugins | `Zaohua`、`enabled` | 分别注册造化运行时节点和编辑器插件。插件提供的六项 `zaohua/capabilities/*` 开关默认关闭。[模块索引](04_MODULE_INDEX.md) |
| display | `window/stretch/mode`、`window/stretch/aspect` | `canvas_items` 与 `expand`。 |
| physics | `3d/physics_engine` | `Jolt Physics`。游戏碰撞层、单位和掩码待首个物理交互定义。 |
| rendering | `renderer/rendering_method` 及其 mobile 覆盖 | 均为 `gl_compatibility`。Windows 的 `rendering_device/driver.windows` 单独配置为 `d3d12`。Windows 图形编辑器实测使用 OpenGL Compatibility，设备和日志见[审计记录](audits/INITIAL_ARCHITECTURE_AUDIT.md)。 |
| 导入器 | [icon.svg.import](../像素/icon.svg.import) | 保存纹理 UID、源文件和转换参数。生成的 .ctex 放入忽略的 .godot/。 |

当前没有存档格式、网络协议或玩法参数表。新增可调参数时随功能定义类型、单位、取值边界和 Inspector 默认值。引入持久化数据的变更要同时说明版本、旧数据读取、写入中断与恢复用例。
