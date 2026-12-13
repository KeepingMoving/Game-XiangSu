# 03 · 架构与依赖

[工程配置](../像素/project.godot)指定[到访页](../像素/wu_village/arrival/arrival.tscn)。到访页按票异步加载。[送餐入口](../像素/wu_village/banquet/banquet.gd)单独组装原 Street、Player、第三人称镜头、角色、界面和本场 Supper。UI 发意图，规则给出结果，投影、动作和声音读结果。相机和角色共用原村世界坐标，详见[坐标、输入与碰撞约定](../openspec/changes/play-wu-village-v5/design.md)。旧晨练票读取[村庄](../像素/wu_village/world/world_root.tscn)，交接同一个 Session，替换当前场景并释放自身。加载中屏蔽二次进入，失败返回菜单。不同于仓库根，`res://` 的相对路径由 `像素/` 起算。导入器从 SVG 和导入设置重建纹理，测试驱动位于资源根之外。

```mermaid
flowchart LR
    CI[GitHub Actions 或开发机] --> PS[PowerShell 检查入口]
    PS --> E[Godot 编辑器与运行时]
    PS --> Probe[工程资源探针]
    Probe --> E
    E --> Config[project.godot]
    Config --> Root[WorldRoot]
    Root --> World[街段、角色、相机与实物]
    Root --> HUD[HUD 和声场]
    Root --> Session[会话]
    Session --> Quest[纯任务与对白]
    Session --> Store[独立档位]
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

## 村口晨练的依赖边界

[空间和碰撞约定](../openspec/changes/add-wu-village-v24-morning/design.md)采用米、脚底原点、X 东 Y 上 Z 南。Jolt 固定步，左肩透视相机使用 SpringArm3D。输入沿水平朝向移动，镜头跟随玩家。场景位置在 WorldRoot 和 CoilSettings 里编辑。体素小件合批，角色按关节组合，二者仅在表现层使用。

世界交互采用具名三维挂点，按 2.5 米、视线和物理查询裁剪。1 保护地面与实物、3 玩家、4 村民，6 保留给后续独立操作区。挂点直接引用实物，无需额外 Area3D。移动碰 1/4，镜头碰 1，射线查询 1/4/6。进入对白时暂停行走、班车和摇轮，已请求的落沟与照顾猫可播完。菜单及失焦暂停现场，恢复前清掉持续输入。

入口持有会话、角色和局部信号，场景退出后释放。HUD 发意图，Session 先向纯规则取候选，再写档并发布。场景只按成功状态更新道具、便签和声音。钢卷真实运动由 Coil 所有，到档提交失败退回旧档。短音源由声场复用，退出停止。无新增单例。

物资账是 HUD 局部页面，读取 Session.view() 快照，选中项不进存档。WorldRoot 管理释放鼠标、暂停场景模拟、关账后恢复与窗口关闭时的落点保存。物资账发出 closed 后沿用 resume 意图。
