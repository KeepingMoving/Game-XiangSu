# 04 · 模块索引

| 状态 | 所有者与位置 | 输入、输出和维护入口 |
|---|---|---|
| Implemented | [工程配置](../像素/project.godot) | 引擎读取项目名、图标、窗口、物理和渲染设置。[数据分册](05_DATA_SCHEMA.md) |
| Implemented | [岁余旧物铺与行动入口](../像素/remnant/main.gd)、[主场景](../像素/remnant/main.tscn) | 组装店面与行动会话，管理弹窗、暂停、正式及演练入口。 |
| Implemented | [车站](../像素/remnant/world/station.gd)、[店面](../像素/remnant/world/shop.gd) | 搭建立体空间、光照及交互位置；场地碰撞与演员独立。 |
| Implemented | [玩家](../像素/remnant/actors/walker.gd)、[敌人](../像素/remnant/actors/sentinel.gd) | 移动、斜俯视指向、武器、光照与声音察觉，由信号通知入口。 |
| Implemented | [行动规则](../像素/remnant/rules/run.gd)、[物品定义](../像素/remnant/rules/field_items.gd)、[存储](../像素/remnant/rules/profile_store.gd) | 独立持有行动条件、实体库存、功绩、交易及中断恢复。 |
| Implemented | [会话](../像素/remnant/station_session.gd)与[交互选择](../像素/remnant/world_interaction.gd) | 组装出场演员，校验可达目标，维护长按交互、局内快照和设备防守范围。 |
| Implemented | [战役](../像素/remnant/rules/campaign.gd)、[店铺柜台](../像素/remnant/rules/shop_counter.gd)、[应激候选](../像素/remnant/rules/station_visits.gd) | 分别处理有序结算、库存交易、下次应激配置与批注词表。 |
| Implemented | [地图变体](../像素/remnant/world/station_profile.gd)、[战斗配置](../像素/remnant/actors/station_combat.tres)、[摄像机](../像素/remnant/actors/tactical_camera.gd) | 三次进场的地形开关与出场表、武器和敌人调参、镜头与指针瞄准。 |
| Implemented | [店铺界面](../像素/remnant/ui/desk_view.gd)、[现场界面](../像素/remnant/ui/field_ui.gd)、[项目图标](../像素/remnant/icon.svg) | 显示操作意图及规则结果。[视听分册](07_ART_AUDIO_VFX_SPEC.md) |
| Implemented | [战术仪表](../像素/remnant/ui/tactical_hud.gd)、[屏幕方向盘](../像素/remnant/ui/direction_pad.gd)、[手电](../像素/remnant/actors/inspection_lamp.gd) | 现场界面根据角色与规则状态绘制，点击意图送给场景入口。真实镜片的视线查询同时供人偶和物品反光使用。 |
| Implemented | [Zaohua Platform](../像素/addons/zaohua_platform/plugin.cfg) 与 [Windows Web 构建脚本](../像素/build-web.cmd) | Godot 插件 0.1.0 来自 `@zaohua/game-builder@1.1.155`。编辑器注册 Web 导出钩子，游戏进程加载 `/root/Zaohua`。[生命周期](03_ARCHITECTURE.md) · [MIT 许可证](licenses/zaohua-game-builder-MIT.txt) |
| Implemented | [验证驱动](../tools/check_project.ps1)、[资源探针](../tools/check_resources.gd)、[回归夹具](../tools/test_project_check.ps1) | 接收指定工程和引擎，返回导入与启动状态。[模块接口](modules/PROJECT_VALIDATION.md) |
| Implemented | [仓库检查](../tools/check_repository.ps1)、[链接回归](../tools/test_repository_check.ps1)与[CI](../.github/workflows/validate.yml) | 读取 Git 索引、文档和固定工具版本，传播问题及退出状态。[测试分册](08_TESTING_SPEC.md) |

增加条目时写清入口、状态所有者、公开接口及验收证据。行为测试与运行方式见[测试分册](08_TESTING_SPEC.md)。
