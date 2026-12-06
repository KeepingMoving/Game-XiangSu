# 04 · 模块索引

| 状态 | 所有者与位置 | 输入、输出和维护入口 |
|---|---|---|
| Implemented | [工程配置](../像素/project.godot) | 引擎读取项目名、图标、窗口、物理和渲染设置。[数据分册](05_DATA_SCHEMA.md) |
| Implemented | [牧场入口](../像素/pawn/main.gd) · [界面](../像素/pawn/ui/pawn_hud.gd) | 入口组织柜台、出柜、暂停、改造和结算。界面提交玩家意图并展示响应。[场景测试](../tools/test_pawn_scene.gd) |
| Implemented | [牧场](../像素/pawn/world/island.gd) · [玩家](../像素/pawn/actors/player.gd) · [石羊](../像素/pawn/actors/ram.gd) | 牧场拥有地标与可搬地形。玩家负责视角、移动和工具射线，石羊负责追踪、预警与冲锋。 |
| Implemented | [单局规则](../像素/pawn/rules/run_state.gd) · [本地账本](../像素/pawn/rules/pawn_profile.gd) | 规则接收拾取、还契、登船和倒下请求，账本保存首通与交割金额。[规则测试](../tools/test_pawn_run.gd) |
| Implemented | [典当行图标](../像素/pawn/ui/pawn_seal.svg)与[导入设置](../像素/pawn/ui/pawn_seal.svg.import) | 两项可编辑输入重建导入纹理。[视听分册](07_ART_AUDIO_VFX_SPEC.md) |
| Implemented | [Zaohua Platform](../像素/addons/zaohua_platform/plugin.cfg) 与 [Windows Web 构建脚本](../像素/build-web.cmd) | Godot 插件 0.1.0 来自 `@zaohua/game-builder@1.1.155`。编辑器注册 Web 导出钩子，游戏进程加载 `/root/Zaohua`。[生命周期](03_ARCHITECTURE.md) · [MIT 许可证](licenses/zaohua-game-builder-MIT.txt) |
| Implemented | [验证驱动](../tools/check_project.ps1)、[资源探针](../tools/check_resources.gd)、[回归夹具](../tools/test_project_check.ps1) | 接收指定工程和引擎，返回导入与启动状态。[模块接口](modules/PROJECT_VALIDATION.md) |
| Implemented | [仓库检查](../tools/check_repository.ps1)、[链接回归](../tools/test_repository_check.ps1)与[CI](../.github/workflows/validate.yml) | 读取 Git 索引、文档和固定工具版本，传播问题及退出状态。[测试分册](08_TESTING_SPEC.md) |

增加条目时写清入口、状态所有者、公开接口及验收证据。游戏模块在设计获批或代码落地后单独建档。
