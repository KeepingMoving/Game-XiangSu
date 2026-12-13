# 03 · 架构与依赖

## 404 室

[独立场景](../像素/room404/main.tscn) 持有角色、事件会话、界面与声场。世界接收离散状态并提供目标坐标，实际物理查询由玩家控制器完成。配置与存档按游戏隔离。专用打包模板只组装 404 室资源，F5 及原有导出入口仍属于吴家村。[坐标、生命周期、数据与测试](audits/ROOM404.md)

## 吴家村

正式封面的“首日上午”挂载[西田、塘岸与吴大爷的站位](../像素/wu_village/first_day/morning.tscn)。入口复用游客、输入、正式地面和 HUD。上午局的时钟只在游玩中推进，两处场景各自接管超时的农活，并提供可复查的当日结果；退出场次时由入口释放。下午局继续通过原来的会话规则结算。

[正式游戏](../像素/wu_village/world/village.tscn)在原会话控制器上装配[正式地图](../像素/wu_village/production/production_world.tscn)。地图继承午后日照、小卖部、槐树与路网，按职责提供居民院落、甘蔗田、站点、祠堂与狗窝。地标在真实世界坐标上生成简图，新增区名和祠堂图标。导航从正式静态碰撞单独烘焙。追捕者接收可选视觉脚本，发现、移动、被抓和欠账均由原追捕及会话模块判定。普通 Windows/Android 与 F5 加载同一场景，历史样板通过独立 Street 预设访问。

独立[街口入口](../像素/wu_village/art_review/street_game.gd)通过地图和 HUD 构造方法组装[可编辑街景](../像素/wu_village/art_review/street_world.tscn)。控制器持有运动、目标判断、碰撞层与状态；角色视觉适配器只交出肢体和挂点。场景拥有灯光、宣传栏、道路与独立烘焙导航。HUD 从既有状态取数，小地图读取地图生成的实际脚印、目标和玩家朝向。普通导出与街口导出使用各自入口和资源过滤。

游客的开局朝向由地图在 Inspector 中配置，街口入口单独配置静止镜头俯角。小卖部以同一场景变换放置店面、柜台碰撞与吴姨，交易仍经过原有互动锚点。村屋、菜地和路肩由局部场景负责，角色和经济模块只接收既有动作。材质导入器读取 Blender 中按表面分组的 PBR 参数，并为静态环境添加可平铺的矿物纹理。

## 吴家村首切片

[早期村庄场景](../像素/wu_village/world/classic_village.tscn)由 [VillageGame](../像素/wu_village/session/village_game.gd) 组装世界、角色、双端输入、HUD 和声音。每局重新实例化玩家与追捕者并重建数据状态。静态村庄和烘焙导航由入口复用，回合中单独恢复可见甘蔗。规则在 RefCounted 对象内提交，UI、导航与音画仅提交意图或消费结果。

坐标单位为米，Y 向上，X 向东，−Z 向北。环境碰撞在第 1 层，玩家第 2 层，NPC 第 3 层。交互视线查询第 1 层。肩后相机同时查询第 1 层和仅供镜头避让的第 6 层（位掩码 32），树冠、狗窝屋顶及公告板可收短镜头，玩家和寻路仍使用原环境层。首切片目标通过世界锚点、距离、朝向和射线判断，经实体触发区扩展时预留第 4、5 层。初值见 [Inspector 参数资源](../像素/wu_village/session/first_playable.tres)。[烘焙器](../像素/wu_village/tests/bake_village_navigation.gd)从相同静态碰撞重建共享导航。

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
