# 吴家村美术生产审计 · 2026-12-08

本次实际检查使用 `feat/wu-village-first-playable@d57b285` 的独立检出。其共同祖先 `main@5b8e2b3` 包含造化 SDK；吴家村试玩在此之后提交。开始时原工作目录已有未跟踪生活玩法提案，检查过程中还出现生活玩法测试改动，所以采样和提交使用独立审查分支 `feat/wu-village-art-pipeline`。本审计覆盖初始化与选型；制作范围见[街口方案](../../openspec/changes/establish-wu-village-art-pipeline/design.md)。

## 基准与现有表现

[GDD 原始 ZIP](../design/wu-village-v1.3/Wu_Village_GDD_v1.3_Cross_Platform_Pack.zip) 的 SHA-256 为 `09676c7b19f8ae1e143608d99d2f3be75170f4b6a83c21d3dd24916ca2f37e81`。原包内 Markdown、PNG、README 与归档解包件逐个字节哈希一致。[视觉母版](../design/wu-village-v1.3/reference/ART_MASTER_001.png)中的游客在前景，左有蓝棚小卖部，右有大黄、红绳和树荫，视线沿路延伸到中远处屋顶。图上示例数值依 GDD 替换为真实状态。

![原试玩在真实第三人称镜头下的送报路段](wu-village-art-pipeline/baseline-shop.png)

图为本轮从项目默认入口进入，接取送报后经过小卖部的实际游戏视口。来源为 `test_boot_route.gd` 的 `02b-blue-awning`，1600×900，SHA-256 为 `a3f1c97b66cbc784e272b936eaf794d8c33fb9d6a7729b5e2713573bc9a5354d`。母版与当前镜头的场景布局不同。本图用于定位现状；精修后须另从同一游戏机位前后复拍。

| 审查维度 | 基线证据 | 首轮验收时要看到的变化 |
|---|---|---|
| 模型 | [村民脚本](../../像素/wu_village/world/villager_model.gd)用有独立摆动枢轴的方块创建游客与配饰。在此距离人物的头、手臂、背包几乎是单个大色块。当前静态目标清单包含商店、服务点、车站、甘蔗。 | 远处先读剪影，走近能看到肩带与包盖、黄狗耳口尾；房檐有厚度，柜台后方真实留空，绕到侧面成立。 |
| 材质 | [方块网格](../../像素/wu_village/world/voxel_batch.gd)逐盒写六面和顶点色，经 SurfaceTool 索引后合批；贴合处内面仍在。通用材质粗糙度 0.92。基线图砖缝清楚，蓝棚、柜台、路面高光差异很小。 | 用共享色板和 GDD §13.2 各材质粗糙度；从正常游玩距离区分旧蓝铁皮、红砖、木板、叶面和水泥。 |
| 光照 | [村庄构造](../../像素/wu_village/world/village_map.gd)使用程序天空、轻雾、暖色主方向光、冷色环境光。PC/移动的方向光阴影距离为 62/32 m。当前街口曝光偏亮，柜台暗部缺层次。 | 檐下保持可读的商品轮廓，游客和大黄脚下有接触感，树影落在路上且不抹去狗的轮廓。 |
| 场景密度 | 已有台面、冰柜、纸箱、线杆与重复树形；街心、路肩、店后地平线大片留空。 | 把陈设集中在营业窗口；路肩设边沟、修补与草簇，远处以屋顶/树梢收住道路，留下连续的可走空间。 |
| 镜头 | [角色控制器](../../像素/wu_village/player/tourist.gd)的碰撞弹簧臂使用 4.5 m 和 75° 初值。基线图以砖侧墙占画面，棚面窄、店窗纵深不明显。 | 在同一真实控制器下以可复现站位拍到左店、右树狗、前方道路；移动与贴墙转镜仍可读。 |
| UI | [现有 HUD](../../像素/wu_village/ui/village_hud.gd)动态显示任务、四星、现金、欠款和时间；[已有九宫格](../../像素/wu_village/ui/village_style.gd)运行时绘制 32×32 图并用 8 px 纹理边距。基线图能读任务，尚缺同源头像、图标和实地圆图。 | 把资金变化、提示和真实交付做进同一家族的皮肤；不同长宽比保持中心开放、角部不变形，移动端留出双手操作区。 |

## 环境与工具发现

| 工具 | 这次从本机取得的结果 |
|---|---|
| Godot | `4.7.2.stable.official.ed1daf0bf`，显式指定控制台程序，窗口版在同目录。与工程固定版本相符。 |
| Blender | `5.1.2`，构建 `ec6e62d40fa9`，自带 glTF 2.0 扩展。Godot 与 Blender 均使用已安装程序。 |
| Python / Node.js / Git / uv | `3.12.3` / `v24.19.0` / `2.54.0.windows.1` / `0.12.5`。 |
| Codex / OpenSpec | 桌面 `26.1201.5006.0`、CLI `0.174.0-alpha.17`；OpenSpec `2.2.0`。 |
| Skills | 项目有 7 个 OpenSpec Skill；本机 Superpowers 7.0.1 有 15 个，另有 ImageGen、图像风格库、造化工具。美术审查前没有项目专属主控。 |
| MCP 与生图 | `codex mcp list --json` 的启用项包含 cua_repl、node_repl、unityMCP、zaohua-game-builder；桌面还注入应用连接器与内置 ImageGen。两项新 MCP 在 E 盘经独立客户端实测；常用 Codex 会话未全局注册。 |

工具绝对路径、各试验的本机位置见任务输出 `tool-paths.md`。依赖、编译器、缓存、测试源与导出均独立在任务盘。内置 ImageGen 自行保存了一份 Codex 内部副本，测试样片另复制到任务输出。

## 七个候选的固定版本与处理

| 候选及版本 | 源码/依赖/许可核对 | 本轮决定 |
|---|---|---|
| [arjun988/blender-skills](https://github.com/arjun988/blender-skills/tree/904f095d8f36a6e72adaebb08d07f884a074743d) | v1.3.0、MIT、94 个专项，含工程导出。MCP 安装说明列 Blender 3.0+、Python 3.10+、uv。 | 整包与已有出图、建模和导出路径重叠，保留定向查阅。 |
| [majidmanzarpour/blender-game-skills](https://github.com/majidmanzarpour/blender-game-skills/tree/f5a1a73aad4a75911185df76dcafd60b1a506c6d) | MIT，Blender 4.2+；角色量测、`review_render.py`、`export_delivery.py` 与 GLB 往返脚本。拼图用 Pillow。 | 角色比例板、多视图和回读环节按需调用；待角色制作时验证特定脚本与本机 5.1.2。 |
| [oh-ashen-one/blender-agent-skills](https://github.com/oh-ashen-one/blender-agent-skills/tree/e45ebb2b4ef29eace83572f083daff94c10215a1) | 5 项 MIT Skill，体素批处理和同机位复审有增量。未声明统一 Blender 最低版；示例 `voxel_core.py` 顶层会清空当前场景。 | 采用独立场景、固定机位审查方法；模板如需运行，只在新进程空文件验证。 |
| [gvastethecreator/spritesheet-expert-skill](https://github.com/gvastethecreator/spritesheet-expert-skill/tree/c53428e8080dab09c2290bfb717291e771948b4d) | Python 3.11+，核心依赖 Pillow 12.3.0、jsonschema 4.26.0；整体 MIT，sprite-gen 部件带 Apache-2.0 与 NOTICE。 | 图集变多时按需选裁切/校验。单幅纸框试验使用内置 ImageGen，暂免该套依赖。 |
| [openai/skills](https://github.com/openai/skills/tree/49f948faa9258a0c61caceaf225e179651397431) | 上游 README 已标记为弃用，各目录分别授权；审计的 imagegen、screenshot 各为 Apache-2.0。截图脚本读桌面。 | 复用会话内置 ImageGen 与游戏视口；无需安装整个目录。 |
| [ahujasid/mcp-for-blender](https://github.com/ahujasid/mcp-for-blender/tree/69efd711b98d028424098e6deeb77f0327e2dcd6) | 包 2.5.0、GPL-3.0-or-later，Python 3.10+，MCP SDK 和 httpx；插件 2.2、协议 18。审过包清单、插件和执行/截图入口；自动安装脚本可涉及多个客户端。 | 固定 wheel + 内置插件，只在 E 盘 venv 和独立有窗口 Blender 中启用。SDK/stdIO 与回环连接已实测，无需云素材或账户。 |
| [OREBRON/godot-mcp](https://github.com/OREBRON/godot-mcp/tree/20ca9bd083ad752d81fdcd7913cf217712512597) | Godot 4.4+；该提交 go.mod 为 Go 1.27.3，直接依赖 coder/websocket 和 MCP go-sdk，无公开 Release。固定树未见 LICENSE，项目元数据 license=null。运行时桥经回环交互。 | 用校验过的 Go 1.27.4 隔离构建，`go mod verify` 通过。仅用于本机验证；待授权条款明确后再评估分发。仓库仅收录本项目文档及游戏画面。 |

## 实际通过的链路

| 链路 | 操作与证据 | 验证范围 |
|---|---|---|
| Blender MCP | 本机 5.1.2，mcp-for-blender 2.5.0，SDK 1.30.0。MCP 创建三块具名网格，`look` 返回前、右、顶、四分之三共四视图，保存 BLEND 与 GLB。另起 Blender 逐个重新打开，比对对象名、位置、包围尺寸、网格和材质。 | `outputs/blender-probe/` 下有 `angles.png`、`blocks.blend`、`blocks.glb`、`readback.json`。这是合成工具探针。 |
| ImageGen | 实际生成独立无字米纸框 `imagegen-paper-frame-probe.png`，复制后重新打开。2172×724、32 位 RGBA，角像素 alpha=0、中心 254。SHA-256 `6450d15f9c1dd7563743ecc5893d4ee89d2c1e26beb29642e476760c5601fc29`。 | 已验证生成、保存与透明度，尚待裁切、边距和游戏内九宫格审查。 |
| Godot MCP | 在独立试玩快照调用 project_info、game_run、game_scene_tree、game_node_get、game_performance、game_screenshot、game_output 与 game_stop。读到 WuVillage/Node3D，1280×720 PNG 非陈旧帧；GPU 为 RTX 4060 Laptop。 | `outputs/godot-mcp-probe/` 中保存结构化结果和图片。菜单 2 秒样本 164.01 FPS、平均 6.10 ms、72 次绘制、166 节点。关卡持续性能另有下列数据。 |
| 生成资产在 Godot 中往返 | 对实际探针 GLB 和 ImageGen PNG 做独立 headless import；实例化 PackedScene 并查到 Probe_Base/Post/Cap 及三个预期材质，导入纹理类型为 CompressedTexture2D，2172×724、角/中心 alpha=0/254。无窗口与有窗口两次检查均无失败。 | `outputs/import-probe/` 含结构化记录、导入日志、800×600 GPU 预览。正式街口、图标尺寸与九宫格拉伸另验。 |
| Godot 严格入口与回归 | 严格工程检查加载 1 场景、31 资源；规则 65/65、正常入口路线 90/90、触控模拟 10/10、有窗口路线 98/98。 | 本次 `outputs/baseline/` 保存 8 张真实截图及 5 份日志。RTX 4060 Laptop / NVIDIA 566.26 / Compatibility / 1600×900：村庄 10,103 帧，追逃 3,148 帧，两组 p50 6.06 ms、p95 6.24 ms，均是呈现帧间隔。新资产、1080p 预算与 Android 仍须独立测。 |

## 交接

第二次 Godot MCP 实测通过游戏输入进入村庄，读取 mode=PLAYING，用游戏截图工具返回新帧并正常停止进程。1280×720 游戏截图 SHA-256 为 `4d4a8f54ce0505f8bf2a190079da50692d12994cc1fd6d2c43b6096e2fa117cb`。两秒样本 165.01 FPS、平均 6.06 ms、77 次绘制、156 节点、0 个孤儿。对应记录在 `outputs/godot-mcp-probe/gameplay/`。这两次 MCP 探针使用游戏运行时桥，编辑器内场景编辑未测。

本次已验证生成、保存、Blender 文件回读、同一批测试资产经 Godot 重导入及游戏真实取证。玩家、大黄、精修店屋、老槐树、道路、正式 HUD 和独立验证关卡均列入待确认实施清单。后续每次美术调整记录资产 ID、改动原因、设备与机位、前后图和剩余问题；只有受影响维度通过后更新状态。[实施计划](../superpowers/plans/2026-12-08-establish-wu-village-art-pipeline.md)
