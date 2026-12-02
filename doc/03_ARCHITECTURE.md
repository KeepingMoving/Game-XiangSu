# 03 · 架构与依赖

[工程配置](../像素/project.godot)是当前唯一的游戏侧组装信息。不同于仓库根，`res://` 的相对路径由 `像素/` 起算。导入器从 SVG 和导入设置重建纹理，测试驱动位于资源根之外。

```mermaid
flowchart LR
    CI[GitHub Actions 或开发机] --> PS[PowerShell 检查入口]
    PS --> E[Godot 编辑器与运行时]
    PS --> Probe[工程资源探针]
    Probe --> E
    E --> Config[project.godot]
    Config --> Icon[icon.svg]
    Icon --> Import[纹理导入器]
    Meta[icon.svg.import] --> Import
    Import --> Cache[本机 .godot 缓存]
```

**状态和生命周期。** 引擎负责导入和缓存；工程探针只在独立检查进程中运行，并以退出码交回控制权。当前没有生产脚本、Autoload、信号连接、跨场景状态或运行期外部依赖。详细接口见[验证模块](modules/PROJECT_VALIDATION.md)。

**渐进目标。** 第一个获批玩法以独立 Scene 和就近的脚本、配置实现。入口负责创建和释放对象，输入将意图传给规则，表现层消费结果。可以单独验证的规则只依赖数据。Inspector 只暴露所属组件可调整的参数。后续有真实跨模块需求才引入服务接口、共享 Resource 或全局生命周期。任何打破依赖方向的决定写明使用方、替代方案和回滚边界。
