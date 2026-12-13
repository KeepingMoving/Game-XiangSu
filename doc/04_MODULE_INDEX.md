# 04 · 模块索引

| 状态 | 所有者与位置 | 输入、输出和维护入口 |
|---|---|---|
| Implemented | [404 室](../像素/room404/main.tscn)、[规则](../像素/room404/rules/game.gd)、[构建工具](../tools/room404) | 独立七夜会话，场景组装实体、视听和输入。按 F6 运行，导出单独暂存。[交接及实测](audits/ROOM404.md) |
| Implemented | [南圩与通行规则](../像素/wu_village/first_day/districts)、[游客](../像素/wu_village/first_day/visitors) | 地图持有碰撞与分区，上午会话处理回村和柜台，档案保存已领奖委托及通票。游客自行走动与会面。 |
| Implemented | [首日上午两段农活](../像素/wu_village/first_day) | 西田拥有红桩、转犁与田痕。北河拥有钓位、漂相、控钩进度和渔获归宿。右侧量表读取当竿状态，上午会话提供时钟、输入和回访。 |
| Implemented | [正式村庄 0.7.0](../像素/wu_village/world/village.tscn)与[功能资产](../像素/wu_village/production) | 组合六处地标、田间和住宅实例、正式导航、站牌与农户动作。普通双端预设与默认入口共用。[资产与实拍](audits/WU_VILLAGE_PRODUCTION.md) |
| Implemented | [街口组装、模型和正式 HUD](../像素/wu_village/art_review) | 使用独立场景和 street_review 导出特性；[可编辑源、脚本与运行资产映射](design/wu-village-v1.3/street-assets.md)。真人视觉验收另见[对照报告](audits/WU_VILLAGE_STREET_REVIEW.md)。 |
| Implemented | [指南封面](../像素/wu_village/ui/field_guide/guide_cover.tscn)与[村务册页](../像素/wu_village/ui/document_panel.gd) | 封面提交进入、查档与退出意图。册页排版现有菜单和结算，映射按钮至原动作 ID。页面生命周期和键盘焦点由村庄 HUD 组装。[界面规范](06_UI_UX_SPEC.md) |
| Implemented | [工程配置](../像素/project.godot) | 引擎读取项目名、图标、窗口、物理和渲染设置。[数据分册](05_DATA_SCHEMA.md) |
| Implemented | [项目图标](../像素/icon.svg)与[导入设置](../像素/icon.svg.import) | 两项可编辑输入重建导入纹理。[视听分册](07_ART_AUDIO_VFX_SPEC.md) |
| Implemented | [Zaohua Platform](../像素/addons/zaohua_platform/plugin.cfg) 与 [Windows Web 构建脚本](../像素/build-web.cmd) | Godot 插件 0.1.0 来自 `@zaohua/game-builder@1.1.155`。编辑器注册 Web 导出钩子，游戏进程加载 `/root/Zaohua`。[生命周期](03_ARCHITECTURE.md) · [MIT 许可证](licenses/zaohua-game-builder-MIT.txt) |
| Implemented | [验证驱动](../tools/check_project.ps1)、[资源探针](../tools/check_resources.gd)、[回归夹具](../tools/test_project_check.ps1) | 接收指定工程和引擎，返回导入与启动状态。[模块接口](modules/PROJECT_VALIDATION.md) |
| Implemented | [仓库检查](../tools/check_repository.ps1)、[链接回归](../tools/test_repository_check.ps1)与[CI](../.github/workflows/validate.yml) | 读取 Git 索引、文档和固定工具版本，传播问题及退出状态。[测试分册](08_TESTING_SPEC.md) |
| In Progress | [吴家村入口](../像素/wu_village/session/village_game.gd)与[单局规则](../像素/wu_village/session/village_run.gd) | 接收委托、违规和乘车意图，拥有状态、时钟和结局。双端验收待真机。 |
| In Progress | [追捕判定](../像素/wu_village/incident/chase_rules.gd)与[吴大爷](../像素/wu_village/incident/cane_farmer.gd) | 处理发现、追赶、丢失、被抓和搜索，输出事件给单局入口。 |
| In Progress | [角色与相机](../像素/wu_village/player/tourist.gd)、[触点状态](../像素/wu_village/player/input_intent.gd)与[HUD](../像素/wu_village/ui/village_hud.gd) | 使用归一化意图与同一第三人称物理。设备差异在输入采集、呈现和生命周期边缘处理。 |
| In Progress | [体素村庄](../像素/wu_village/world/village_map.gd)、[导航网格](../像素/wu_village/world/village_walkable.tres)与[原生导出](../像素/export_presets.cfg) | Windows 与 Android 共用实际可探索的村庄。预览交付看[试玩交接](devhandoff/wu-village-first-playable-preview.md)。 |
| In Progress | [店铺目录](../像素/wu_village/market/shop_catalog.gd)、[村务状态](../像素/wu_village/errands/village_errands.gd)、[村务与店铺面板](../像素/wu_village/ui/local_life_panels.gd) | 共用商品价格与说明，局内规则提交交易、任务和欠款，面板根据实际账目显示反馈。Windows 0.2.0 已验，Android 真机待验。 |
| In Progress | [大黄](../像素/wu_village/world/friendly_dog.gd) | 狗窝是世界交互点。只有收到已提交的喂食结果才播放转身、低头和摇尾。 |
| Implemented | [村规事故规则](../像素/wu_village/incident/rule_events.gd)、[事件世界表现](../像素/wu_village/world/village_event_props.gd) | 按有效时间与实际位置处理凝视、警示和升星，世界用同一位置与半径呈现。 |
| Implemented | [村民档案](../像素/wu_village/profile/village_profile.gd) | 版本化 JSON，保存设置、已阅村规、事故和结局。新的一局由会话创建。 |
| Implemented | [只读引路](../像素/wu_village/session/village_guidance.gd)、[北向地图](../像素/wu_village/ui/village_minimap.gd) | 主场景传入真实锚点、朝向和任务状态，地图绘制道路、地标及有效事务。 |
| Implemented | [村庄声场](../像素/wu_village/world/village_sound.gd)、[广播字幕](../像素/wu_village/ui/broadcast_caption.gd) | 播放已提交的时钟和事件反馈。世界声受局内生命周期控制，字幕有独立时序，静音仍可读。 |
| Implemented | [结算快照](../像素/wu_village/ui/ending_report.gd) | 统一读取已结束的真实运行状态，提供标题、村务印记、统计、事故摘要与详情。 |

增加条目时写清入口、状态所有者、公开接口及验收证据。游戏模块在设计获批或代码落地后单独建档。
