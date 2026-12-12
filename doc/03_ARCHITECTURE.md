# 03 · 架构与依赖

[工程配置](../像素/project.godot)指定主入口 [Morning](../像素/village/morning.tscn)。不同于仓库根，`res://` 的相对路径由 `像素/` 起算。导入器从 SVG 和导入设置重建纹理，通用探针与外部路线驱动位于资源根之外，领域回归就近维护。

```mermaid
flowchart LR
    CI[GitHub Actions 或开发机] --> PS[PowerShell 检查入口]
    PS --> E[Godot 编辑器与运行时]
    PS --> Probe[工程资源探针]
    Probe --> E
    E --> Config[project.godot]
    Config --> Main[Morning]
    Main --> World[Axis / Walker / Errand]
    Main --> Rules[MorningRun]
    Rules --> Data[MorningData / JSON]
    Main --> View[HUD / Panels / Feedback]
    Config --> Icon[icon.svg]
    Config --> Addon[Zaohua Platform 编辑器插件]
    Config --> Bridge[Zaohua 自动加载节点]
    Addon --> Web[Godot Web 导出钩子]
    Icon --> Import[纹理导入器]
    Meta[icon.svg.import] --> Import
    Import --> Cache[本机 .godot 缓存]
```

**状态和生命周期。** 引擎负责导入和缓存。工程探针在独立检查进程中运行，以退出码报告结果。[验证模块](modules/PROJECT_VALIDATION.md)

造化编辑器插件在启用时注册 Web 导出钩子，钩子负责向导出的 HTML 注入平台 SDK。Godot 将 `Zaohua` 自动加载为跨场景的平台入口，Web 运行时由这个节点连接 JavaScript 桥。六项可选平台能力默认关闭，玩法按需接入。[编辑器插件](../像素/addons/zaohua_platform/plugin.gd) · [运行时入口](../像素/addons/zaohua_platform/runtime/zaohua.gd)

## 晨练的单局边界

[入口脚本](../像素/village/morning.gd)从 Inspector 指定的目录资源校验数据，创建一局，持有玩家、场景、巡看、翻找、面板与反馈。输入只产生意图。物理步先推进移动和村民朝向，再采样实际瞄准、站位与通视。无效输入先取消计时，满 1.2 秒才交给规则结算。UI 只发选项序号，入口将其解释为当前页的动作。规则返回独立快照和一次性事件，消费结果后才改变背包外观和声音。重开由 SceneTree 延迟重载主场景，游戏状态不进 Autoload。

1 单位 = 1 米，地图东 +X、北 +Z、上 +Y，经 Axis 转为运行时北 -Z。地面、院墙和围栏在第 1 层，玩家为 3，村民为 4，交互实体为 6。2、5、7、8 留给可挖区域、访客、软边和异能。玩家胶囊遮挡与第三人称相机分开处理，准星对照目标投影，从肩后相机与角色两处验证遮挡，过滤目标自身。大爷的目击射线独立从眼高到玩家躯干。[参数](05_DATA_SCHEMA.md) · [模型与碰撞](07_ART_AUDIO_VFX_SPEC.md)

**扩展原则。**入口负责创建和释放对象，输入将意图传给规则，表现层消费结果。可以单独验证的规则只依赖数据。Inspector 只暴露所属组件可调整的参数。后续有真实跨模块需求才引入服务接口、共享 Resource 或全局生命周期。任何打破依赖方向的决定写明使用方、替代方案和回滚边界。
