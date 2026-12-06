# 03 · 架构与依赖

Godot 从项目配置中的默认场景创建入口。入口持有柜台、岛屿、玩家、石羊和当次账本的生命周期。`res://` 相对于 `像素/`，测试驱动位于资源根之外。[工程配置](../像素/project.godot) · [主场景](../像素/pawn/main.tscn)

```mermaid
flowchart LR
    CI[GitHub Actions 或开发机] --> PS[PowerShell 检查入口]
    PS --> E[Godot 编辑器与运行时]
    PS --> Probe[工程资源探针]
    Probe --> E
    E --> Config[project.godot]
    Config --> Main[牧场主入口]
    Main --> World[岛屿及方块碰撞]
    Main --> Actors[玩家和石羊]
    Main --> Run[本轮规则]
    Run --> Profile[本地账本]
    Main --> UI[柜台及 HUD]
    Config --> Icon[pawn_seal.svg]
    Config --> Addon[Zaohua Platform 编辑器插件]
    Config --> Bridge[Zaohua 自动加载节点]
    Addon --> Web[Godot Web 导出钩子]
    Icon --> Import[纹理导入器]
    Meta[pawn_seal.svg.import] --> Import
    Import --> Cache[本机 .godot 缓存]
```

**状态和生命周期。** 引擎负责导入和缓存。工程探针在独立检查进程中运行，以退出码报告结果。[验证模块](modules/PROJECT_VALIDATION.md)

造化编辑器插件在启用时注册 Web 导出钩子，钩子负责向导出的 HTML 注入平台 SDK。Godot 将 `Zaohua` 自动加载为跨场景的平台入口，Web 运行时由这个节点连接 JavaScript 桥。六项可选平台能力默认关闭，玩法按需接入。[编辑器插件](../像素/addons/zaohua_platform/plugin.gd) · [运行时入口](../像素/addons/zaohua_platform/runtime/zaohua.gd)

**玩法职责。** 玩家节点处理移动和视角，入口分派交互与工具输入，岛屿负责方块状态。入口将地标交互转换为规则请求，成功后移除物件或更新 HUD。`RefCounted` 规则对象判定能否还契、撤离与入库，账本封装本地文件提交。窗口失焦会暂停玩家、守卫和危险计时，回柜后释放当轮实例。[模块索引](04_MODULE_INDEX.md)
