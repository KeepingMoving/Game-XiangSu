# 04 · 模块索引

| 状态 | 所有者与位置 | 输入、输出和维护入口 |
|---|---|---|
| Implemented | [工程配置](../像素/project.godot) | 引擎读取项目名、图标、窗口、物理和渲染设置。[数据分册](05_DATA_SCHEMA.md) |
| Implemented | [拾遗阁与行动入口](../像素/remnant/main.gd)、[主场景](../像素/remnant/main.tscn) | 组装角色和车站，拥有输入、交互视线、视图生命周期及结算导航。 |
| Implemented | [车站](../像素/remnant/world/station.gd)、[店面](../像素/remnant/world/shop.gd) | 搭建立体空间、光照及交互位置；场地碰撞与演员独立。 |
| Implemented | [玩家](../像素/remnant/actors/walker.gd)、[敌人](../像素/remnant/actors/sentinel.gd) | 移动、双相机、战斗、光照与噪声反应，由信号通知入口。 |
| Implemented | [行动规则](../像素/remnant/rules/run.gd)、[物品定义](../像素/remnant/rules/field_items.gd)、[存储](../像素/remnant/rules/profile_store.gd) | 独立持有行动条件、实体库存、功绩、交易及中断恢复。 |
| Implemented | [界面](../像素/remnant/ui/field_ui.gd)、[项目图标](../像素/remnant/icon.svg) | 显示操作意图及规则结果。[视听分册](07_ART_AUDIO_VFX_SPEC.md) |
| Implemented | [Zaohua Platform](../像素/addons/zaohua_platform/plugin.cfg) 与 [Windows Web 构建脚本](../像素/build-web.cmd) | Godot 插件 0.1.0 来自 `@zaohua/game-builder@1.1.155`。编辑器注册 Web 导出钩子，游戏进程加载 `/root/Zaohua`。[生命周期](03_ARCHITECTURE.md) · [MIT 许可证](licenses/zaohua-game-builder-MIT.txt) |
| Implemented | [验证驱动](../tools/check_project.ps1)、[资源探针](../tools/check_resources.gd)、[回归夹具](../tools/test_project_check.ps1) | 接收指定工程和引擎，返回导入与启动状态。[模块接口](modules/PROJECT_VALIDATION.md) |
| Implemented | [仓库检查](../tools/check_repository.ps1)、[链接回归](../tools/test_repository_check.ps1)与[CI](../.github/workflows/validate.yml) | 读取 Git 索引、文档和固定工具版本，传播问题及退出状态。[测试分册](08_TESTING_SPEC.md) |

增加条目时写清入口、状态所有者、公开接口及验收证据。行为测试与运行方式见[测试分册](08_TESTING_SPEC.md)。
