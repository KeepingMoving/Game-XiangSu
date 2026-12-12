# 05 · 工程数据与配置

| 所有者 | 字段 | 初始值及用途 |
|---|---|---|
| [project.godot](../像素/project.godot) | `config_version` | 5，Godot 项目文件格式版本。引擎的精确构建另由工具版本文件固定。 |
| application | `config/name`、`config/icon` | “欢迎来到吴家村”和 `res://icon.svg`。图标须能载入为有效纹理。 |
| application | `config/features` | 原文件声明 4.7 与 GL Compatibility。默认入口由晨练场景变更写入 `run/main_scene`。 |
| autoload、editor_plugins | `Zaohua`、`enabled` | 分别注册造化运行时节点和编辑器插件。插件提供的六项 `zaohua/capabilities/*` 开关默认关闭。[模块索引](04_MODULE_INDEX.md) |
| display | `window/stretch/mode`、`window/stretch/aspect` | `canvas_items` 与 `expand`。 |
| physics | `3d/physics_engine` | `Jolt Physics`。1 单位为 1 m。图上北向 +Z 对应运行场景 -Z，地形、角色、村民和交互分别使用第 1、3、4、6 层。 |
| rendering | `renderer/rendering_method` 及其 mobile 覆盖 | 均为 `gl_compatibility`。Windows 的 `rendering_device/driver.windows` 单独配置为 `d3d12`。Windows 图形编辑器实测使用 OpenGL Compatibility，设备和日志见[审计记录](audits/INITIAL_ARCHITECTURE_AUDIT.md)。 |
| 导入器 | [icon.svg.import](../像素/icon.svg.import) | 保存纹理 UID、源文件和转换参数。生成的 .ctex 放入忽略的 .godot/。 |

## 晨练 · add-wu-village-morning

策划在 Inspector 打开 [morning_data.tres](../像素/village/rules/morning_data.tres) 可选表目录、晨练委托和桶。调参直接编辑该目录的 UTF-8 JSON，导出预设要保留 `res://data/*.json`。首包选 `q01_grandpa_coil` 和 `square_green`。仅在开局读表，改数值后重开测试。规则与流程分别见 [MorningRun](../像素/village/rules/morning_run.gd) 和[核心玩法](02_CORE_GAMEPLAY.md)。

| 数据源 | 字段、单位与默认行为 |
|---|---|
| [morning.json](../像素/data/morning.json) | `interact_range` 3.2 m、`pack_range` 4 m、`mat_radius` 1.5 m。`walk_speed` 5.5 与 `sprint_speed` 8.5 m/s，冲刺 5 秒，静止 1.5 秒回满。加速度 35 m/s²、起跳 7.2 m/s、重力 20 m/s²。 |
| 同上 · 目击与巡看 | `hold_seconds` 1.2 秒，正背面停留 `patrol_pause` 4 秒且不得短于一次翻找，转身 `patrol_turn` 0.6 秒。最大距离 `witness_range` 12 m，近距 `witness_near` 3.5 m 内免朝向，点积下限 `witness_dot` 0.35。点积阈值在 [-1,1]，其余量须为有限正数。实际视线由场景采样，遮挡始终优先。 |
| [quests.json](../像素/data/quests.json) | 依 1、2、3 的顺序配置三份不同的 `options`。每份含情绪、原话、回复、好感变化和可空的奖励物品 ID。领取 `starter_ability` 和 `starter_item` 不结算，交差时一次性发放 `rewards` 内的好感、口碑和资格。 |
| [npcs.json](../像素/data/npcs.json) | 吴大爷初始好感 10，`liked_at` 为 40，储存为 [-100,100] 的整数。此段只用“外乡小伙”和“小吴”，每次结算重新按当前好感取称呼。 |
| [abilities.json](../像素/data/abilities.json) | 新手异能 `snake_skin_bag` 与场景内 `quest_prop_steel_coil` 对应。入口提交目标、实测距离和无遮挡标记，放回另检查是否站在晨练垫。 |
| [items.json](../像素/data/items.json) | 物品依 ID 计数，数量为零时移除。冰棍可吃回体力或赠送加 12 好感，钢块可赠送加 15，铲子保留。赠送只增加私人好感。 |
| [trash_bins.json](../像素/data/trash_bins.json) | 绿桶本局只结算一次，获得一块 `steel_chunk`。被看见时 `affinity_delta` 为 -15、`reputation_delta` 为 -5。 |

[读表器](../像素/village/rules/morning_data.gd) 检查表内 ID 唯一性、当前记录的引用、数值边界和三句选项。错误返回 `ok=false` 和 `reason`，入口须停止组装并显示来源。合法数据传给新建的一局。`submit(action, facts)` 每次只处理一个动作，先校验再写入，返回 `ok/reason/events/state`。失败不发事件，不修改状态。快照包含独立的背包、赠礼清单、资格和桶结果。参见[晨练规则回归](../像素/village/rules/tests/test_morning.gd)和[翻桶回归](../像素/village/square/tests/test_bin.gd)。

本次没有持久存档和网络协议。后续引入持久化数据时同时说明版本、旧数据读取、写入中断与恢复用例。
