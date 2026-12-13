# 05 · 工程数据与配置

[天上那桌参数](../像素/wu_village/banquet/rules/throw_settings.gd)使用米和秒，由 Banquet.settings 传入。Supper 维护三桌、轨迹、工分、竹圈和锅数，留座由场景持有。无新磁盘字段。离开后原晨练的两个自动存档仍按下文读取。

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

## 吴家村 M1 · 晨练数据

变更 `add-wu-village-v24-morning` 使用[五节点内容表](../像素/wu_village/morning/data/q01.json)。来源为[v2.4 设计全稿](design/wu-village-v2.4/吴家村_AI协作设计全稿_v2.4.md)的对白 01–05、游戏第 06、08、11 节和委托 q01。未收到配套源表。选项使用原解释中的事实名作 ID。暂定首次非暂缓回答中的数猫为捧哏，问重量为震惊，伸手接为普通，明确接活时才记人情。重新收到同版源表后先核对 ID、语气、奖励和存档兼容。

- [校验器](../像素/wu_village/morning/morning_content.gd)核对五个节点、16 项应答、候选引用和数值，拒绝越权指令、缺少应邀去向或不等权的首签。JSON 以 UTF-8 读取，导出必须包含 `wu_village/morning/data/q01.json`。
- [规则](../像素/wu_village/morning/quest.gd)按档生成唯一的晨练实例，`run_id` 同时区分存档和委托实例。`transactions` 以实例、`q01_grandpa_coil` 和动作去重。`serial` 持久化自增序号，外部事件另按 `processed` 去重。`position` 是最后确认的三维落脚坐标数组，单位米。`notch` 仅保存已停稳档位 0–3。世界在插楔前重新测量在圈内的连续停稳时长。
- [会话](../像素/wu_village/morning/session.gd)只在存储成功后替换状态、发出信号。背包、口碑、好感、首签种子、旗标、对话节点、选中措辞、待显示答复与收据在同一提交中写入。仅切换措辞不记账。读取回复时不重新执行动作。
- [进度存储](../像素/wu_village/morning/progress_store.gd)使用 `user://wu_village_v24/morning/slot0.sav` 与 `slot1.sav`。首行 `WU_MORNING/1`，次行 SHA-256，随后是 Godot 内置值编码的快照，禁用对象反序列化。先写同目录 `.pending`，回读校验，再保留上一份可读快照 `.bak`，最后重命名。中断后不直接采用临时文件。主档损坏时回退至有效备份并告知玩家；无法恢复或版本未知时保留文件并拒绝覆盖。试作版本无旧档迁移，后续破坏性变更须先评估 D 类兼容及回退。
- 从仓库根用 `& $env:GODOT_BIN --headless --path ./像素 --script res://wu_village/morning/tests/test_store.gd` 测试两进度位、退出恢复、写入及替换故障。相同入口的 [test_content](../像素/wu_village/morning/tests/test_content.gd) 覆盖数据拒绝路径，[test_quest](../像素/wu_village/morning/tests/test_quest.gd) 覆盖六种顺序、全部原句与改写、奖励、回访和错误事件。

老槐庄沿用上述格式，地面位置上限按 [P1 边界](../像素/wu_village/world/landscape/p1_bounds.gd)取 112 米。若旧落点在新增建筑内或超出范围，安全落地到广场。导出显式包含 `wu_village/world/old_hamlet.json`。
