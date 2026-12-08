# 05 · 工程数据与配置

## 吴家村本地档案

[档案实现](../像素/wu_village/profile/village_profile.gd)在 `user://wu_village_profile.json` 保存版本 1 JSON。字段包括主音量、音效音量、静音、灵敏度、震动、全屏、移动画质，以及已阅村规、已见事故和结局 ID。新字段缺失时使用默认值。保存采用临时文件与上一份有效备份，当前文件无效时尝试读取备份。角色、现金、欠款、任务和时钟每局重新创建。0.7.0 沿用 0.6.0 的格式版本、字段和读档位置。

| 所有者 | 字段 | 初始值及用途 |
|---|---|---|
| [project.godot](../像素/project.godot) | `config_version` | 5，Godot 项目文件格式版本。引擎的精确构建另由工具版本文件固定。 |
| application | `config/name`、`config/icon` | “吴家村生存指南”和 `res://icon.svg`。图标须能载入为有效纹理。 |
| application | `config/features`、`run/main_scene` | 4.7、GL Compatibility。项目管理器、编辑器和普通 Windows/Android 运行[正式村庄](../像素/wu_village/world/village.tscn)。单独的 `street_review` 特性选择[已认可的街口样板](../像素/wu_village/art_review/street.tscn)。 |
| autoload、editor_plugins | `Zaohua`、`enabled` | 分别注册造化运行时节点和编辑器插件。插件提供的六项 `zaohua/capabilities/*` 开关默认关闭。[模块索引](04_MODULE_INDEX.md) |
| display | `window/stretch/mode`、`window/stretch/aspect` | `canvas_items` 与 `expand`。 |
| physics | `3d/physics_engine` | `Jolt Physics`。玩家、NPC 和环境分层，单位为米。[碰撞与依赖](03_ARCHITECTURE.md) |
| rendering | `renderer/rendering_method` 及其 mobile 覆盖 | 均为 `gl_compatibility`。Windows 的 `rendering_device/driver.windows` 单独配置为 `d3d12`。Windows 图形编辑器实测使用 OpenGL Compatibility，设备和日志见[审计记录](audits/INITIAL_ARCHITECTURE_AUDIT.md)。 |
| 导入器 | [icon.svg.import](../像素/icon.svg.import) | 保存纹理 UID、源文件和转换参数。生成的 .ctex 放入忽略的 .godot/。 |

[单局规则](../像素/wu_village/session/village_run.gd)拥有现金、带事件 ID 的欠款、时钟、关注、任务、车票、在手甘蔗和事故记录。[参数资源](../像素/wu_village/session/first_playable.tres)保存移动、交互和追捕 Inspector 初值。重开重新构造状态对象。持久化数据在后续里程碑确定版本、旧数据读取、写入中断与恢复用例。

账目以 `e01` 甘蔗和 `e02` 矿泉水分别去重。义务劳动保存接单时的 ID 快照，完工逐项清偿仍存在的账目。商品资料见[店铺目录](../像素/wu_village/market/shop_catalog.gd)，限时饮料以有效局内秒数推进。火腿肠、善举、任务和增益随开新局重置。
