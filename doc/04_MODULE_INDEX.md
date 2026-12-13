# 04 · 模块索引

| 状态 | 所有者与位置 | 输入、输出和维护入口 |
|---|---|---|
| Implemented | [天上那桌](../像素/wu_village/banquet/banquet.tscn) · [路单](../像素/wu_village/banquet/route.gd) · [镜头](../像素/wu_village/banquet/orbit.gd) | 维护本场生命周期、原村落脚点和可切换镜头。 |
| Implemented | [Supper](../像素/wu_village/banquet/rules/supper.gd) · [参数](../像素/wu_village/banquet/rules/throw_settings.gd) | 预判、飞行和结算。通过水面回调读取原地形。 |
| Implemented | [人物](../像素/wu_village/banquet/cast/cast.gd) · [投影](../像素/wu_village/banquet/sight.gd) · [菜单](../像素/wu_village/banquet/menu.gd) | 读规则和镜头，呈现动作和工分，菜单提交意图。 |
| Implemented | [工程配置](../像素/project.godot) | 引擎读取项目名、图标、窗口、物理和渲染设置。[数据分册](05_DATA_SCHEMA.md) |
| Implemented | [项目图标](../像素/icon.svg)与[导入设置](../像素/icon.svg.import) | 两项可编辑输入重建导入纹理。[视听分册](07_ART_AUDIO_VFX_SPEC.md) |
| Implemented | [Zaohua Platform](../像素/addons/zaohua_platform/plugin.cfg) 与 [Windows Web 构建脚本](../像素/build-web.cmd) | Godot 插件 0.1.0 来自 `@zaohua/game-builder@1.1.155`。编辑器注册 Web 导出钩子，游戏进程加载 `/root/Zaohua`。[生命周期](03_ARCHITECTURE.md) · [MIT 许可证](licenses/zaohua-game-builder-MIT.txt) |
| Implemented | [验证驱动](../tools/check_project.ps1)、[资源探针](../tools/check_resources.gd)、[回归夹具](../tools/test_project_check.ps1) | 接收指定工程和引擎，返回导入与启动状态。[模块接口](modules/PROJECT_VALIDATION.md) |
| Implemented | [仓库检查](../tools/check_repository.ps1)、[链接回归](../tools/test_repository_check.ps1)与[CI](../.github/workflows/validate.yml) | 读取 Git 索引、文档和固定工具版本，传播问题及退出状态。[测试分册](08_TESTING_SPEC.md) |

增加条目时写清入口、状态所有者、公开接口及验收证据。游戏模块在设计获批或代码落地后单独建档。

## 吴家村 M1

| 状态 | 模块与入口 | 责任与边界 |
|---|---|---|
| Implemented | [WorldRoot](../像素/wu_village/world/world_root.gd) · [街段](../像素/wu_village/world/street.tscn) | 进村后的场景、输入路由与生命周期，场景几何、街边碰撞和班车。 |
| Implemented | [Player](../像素/wu_village/player/player.tscn) · [Movement](../像素/wu_village/player/movement.tres) | 肩后镜头和速度参数、碰撞、按键清理及安全点。 |
| Implemented | [Session](../像素/wu_village/morning/session.gd) · [数据说明](05_DATA_SCHEMA.md) | 纯规则、存档提交与只读视图。 |
| Implemented | [Coil](../像素/wu_village/morning/coil.tscn) · [参数](../像素/wu_village/morning/coil_settings.tres) | 三档运动、圈内停稳与复位。门和槐树在同目录。 |
| Implemented | [HUD](../像素/wu_village/ui/hud.tscn) · [角色](../像素/wu_village/actors/grandpa.gd) · [声音](../像素/wu_village/audio/soundscape.gd) | 意图与表现，读取已提交结果。 |
| Implemented | [游戏回归](../tools/test_morning.ps1) · [Windows 预设](../像素/export_presets.cfg) | 二十组场景、数据与规则测试，正式导出不包含测试脚本。 |

## 老槐庄到访

- [首页与加载](../像素/wu_village/arrival/arrival.gd)持有标题页输入，`transition_seconds` 决定过场最短时间。
- [街道组装](../像素/wu_village/world/landscape/hamlet.gd)按[台账摘录](../像素/wu_village/world/old_hamlet.json)放置门牌和碰撞。[村郊](../像素/wu_village/world/landscape/countryside.gd)负责田地、码头与树丛。

## 乡村票据

[Paper](../像素/wu_village/ui/paper.gd)组织票据控件、焦点和字号。[色板](../像素/wu_village/ui/press_inks.gd)、[票底](../像素/wu_village/ui/ticket_stock.gd)和[像素图章](../像素/wu_village/ui/village_marks.gd)只绘制。HUD 物品条与[双页账本](../像素/wu_village/ui/ledger.gd)共用 items 和[图标](../像素/wu_village/ui/item_icon.gd)。
