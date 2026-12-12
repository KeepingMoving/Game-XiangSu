# 04 · 模块索引

| 状态 | 所有者与位置 | 输入、输出和维护入口 |
|---|---|---|
| Implemented | [工程配置](../像素/project.godot) | 引擎读取项目名、图标、窗口、物理和渲染设置。[数据分册](05_DATA_SCHEMA.md) |
| Implemented | [项目图标](../像素/icon.svg)与[导入设置](../像素/icon.svg.import) | 两项可编辑输入重建导入纹理。[视听分册](07_ART_AUDIO_VFX_SPEC.md) |
| Implemented | [Zaohua Platform](../像素/addons/zaohua_platform/plugin.cfg) 与 [Windows Web 构建脚本](../像素/build-web.cmd) | Godot 插件 0.1.0 来自 `@zaohua/game-builder@1.1.155`。编辑器注册 Web 导出钩子，游戏进程加载 `/root/Zaohua`。[生命周期](03_ARCHITECTURE.md) · [MIT 许可证](licenses/zaohua-game-builder-MIT.txt) |
| Implemented | [验证驱动](../tools/check_project.ps1)、[资源探针](../tools/check_resources.gd)、[回归夹具](../tools/test_project_check.ps1) | 接收指定工程和引擎，返回导入与启动状态。[模块接口](modules/PROJECT_VALIDATION.md) |
| Implemented | [仓库检查](../tools/check_repository.ps1)、[链接回归](../tools/test_repository_check.ps1)与[CI](../.github/workflows/validate.yml) | 读取 Git 索引、文档和固定工具版本，传播问题及退出状态。[测试分册](08_TESTING_SPEC.md) |

## 晨练 · add-wu-village-morning

| 状态 | 所有者 | 公开约定 |
|---|---|---|
| Implemented | [入口](../像素/village/morning.gd) | 持有单局和输入意图，组装、暂停、结算、重开。 |
| Implemented | [规则与表](../像素/village/rules) | load_checked 校验，submit 检查阶段并结算，snapshot 返回独立副本。 |
| Implemented | [村道与广场](../像素/village/world)、[人物与道具](../像素/village/actors) | Axis 转换地图坐标并创建环境，角色按动作播放，结果决定可见物品。 |
| Implemented | [步行与准星](../像素/village/player)、[现场](../像素/village/morning)、[巡看](../像素/village/square) | 每步核对目标、碰撞与间距，完成时提交真实目击结果。 |
| Implemented | [界面](../像素/village/ui) | 读取快照显示目标、物品与结算。按钮发 selected 信号。 |
| Implemented | [晨练回归](../tools/test_morning.ps1)、[外部路线驱动](../tools/test_morning_route.gd) | CI 执行八组无窗口检查。另在临时副本用真实窗口验默认入口和发布包。[复测方法](08_TESTING_SPEC.md) |
