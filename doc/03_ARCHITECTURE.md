# 03 · 架构与依赖

## 吴家村首切片

[主场景](../像素/wu_village/world/village.tscn)由 [VillageGame](../像素/wu_village/session/village_game.gd) 组装世界、角色、双端输入、HUD 和声音。每局重新实例化玩家与追捕者并重建数据状态。静态村庄和烘焙导航由入口复用，回合中单独恢复可见甘蔗。规则在 RefCounted 对象内提交，UI、导航与音画仅提交意图或消费结果。

坐标单位为米，Y 向上，X 向东，−Z 向北。环境碰撞在第 1 层，玩家第 2 层，NPC 第 3 层。相机与视线仅查询第 1 层。首切片目标通过世界锚点、距离、朝向和射线判断，经实体触发区扩展时预留第 4、5 层。初值见 [Inspector 参数资源](../像素/wu_village/session/first_playable.tres)。[烘焙器](../像素/wu_village/tests/bake_village_navigation.gd)从相同静态碰撞重建共享导航。

[RuleEvents](../像素/wu_village/incident/rule_events.gd)通过有效时间、玩家位置和视线处理事故冷却、预警与升星。入口按同帧的硬截止、四星、捕获、普通异常优先级提交场景结果，攻击圈和灯光消费同一判定或时钟。轻度事件叠到二星沿用吴大爷追捕。[VillageProfile](../像素/wu_village/profile/village_profile.gd)持有本地设置和收集档案，生命周期独立于每局。资料导入入口可传空路径供无需文件的回归使用。

## 通用工程基线

[工程配置](../像素/project.godot)是当前唯一的游戏侧组装信息。不同于仓库根，`res://` 的相对路径由 `像素/` 起算。导入器从 SVG 和导入设置重建纹理，测试驱动位于资源根之外。

```mermaid
flowchart LR
    CI[GitHub Actions 或开发机] --> PS[PowerShell 检查入口]
    PS --> E[Godot 编辑器与运行时]
    PS --> Probe[工程资源探针]
    Probe --> E
    E --> Config[project.godot]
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

**渐进目标。** 第一个获批玩法以独立 Scene 和就近的脚本、配置实现。入口负责创建和释放对象，输入将意图传给规则，表现层消费结果。可以单独验证的规则只依赖数据。Inspector 只暴露所属组件可调整的参数。后续有真实跨模块需求才引入服务接口、共享 Resource 或全局生命周期。任何打破依赖方向的决定写明使用方、替代方案和回滚边界。
