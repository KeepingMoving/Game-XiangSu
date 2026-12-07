# 03 · 架构与依赖

[工程配置](../像素/project.godot)选择默认场景，[主控](../像素/remnant/main.gd)持有岁余旧物铺与单次下潜会话。现场组装、活动快照和交互在[车站会话](../像素/remnant/station_session.gd)中维护。`res://` 的相对路径由 `像素/` 起算。工程检查工具位于资源根外，玩法测试靠近受测模块。

```mermaid
flowchart LR
    CI[GitHub Actions 或开发机] --> PS[PowerShell 检查入口]
    PS --> E[Godot 编辑器与运行时]
    PS --> Probe[工程资源探针]
    Probe --> E
    E --> Config[project.godot]
    Config --> Main[remnant/main.tscn]
    Main --> Rules[行动规则与档案]
    Main --> Session[独立的车站会话]\n    Session --> World[车站与角色]\n    Session --> Rules\n    Rules --> Campaign[日终与持久档案]
    Main --> UI[旧物铺与现场界面]
    Config --> Icon[remnant/icon.svg]
    Config --> Addon[Zaohua Platform 编辑器插件]
    Config --> Bridge[Zaohua 自动加载节点]
    Addon --> Web[Godot Web 导出钩子]
    Icon --> Import[纹理导入器]
    Meta[icon.svg.import] --> Import
    Import --> Cache[本机 .godot 缓存]
```

**状态和生命周期。** 引擎负责导入和缓存。工程探针在独立检查进程中运行，以退出码报告结果。地图坐标以米计，Y 向上，默认向 -Z 进入站台；物理层 1 为场地、2 为玩家、4 为敌人。[验证模块](modules/PROJECT_VALIDATION.md)

造化编辑器插件在启用时注册 Web 导出钩子，钩子负责向导出的 HTML 注入平台 SDK。Godot 将 `Zaohua` 自动加载为跨场景的平台入口，Web 运行时由这个节点连接 JavaScript 桥。六项可选平台能力默认关闭，玩法按需接入。[编辑器插件](../像素/addons/zaohua_platform/plugin.gd) · [运行时入口](../像素/addons/zaohua_platform/runtime/zaohua.gd)

**模块边界。** 行动规则以 RefCounted 独立测试；双快照存储只负责完整档案读写。入口负责创建和释放对象，输入将意图传给规则，表现层消费结果。可以单独验证的规则只依赖数据。Inspector 只暴露所属组件可调整的参数。后续有真实跨模块需求才引入服务接口、共享 Resource 或全局生命周期。任何打破依赖方向的决定写明使用方、替代方案和回滚边界。

存档与镜头决策见[ADR 001](adr/001-civilization-first-station.md)。
