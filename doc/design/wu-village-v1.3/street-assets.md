# 小卖部与老槐树街口 · 美术资产清单

变更编号 `establish-wu-village-art-pipeline`。制作依据为 [ART-MASTER-001](reference/ART_MASTER_001.png) 和 [GDD v1.3](GDD_v1.3.md)。打开[游戏场景](../../../像素/wu_village/art_review/street.tscn)，可从村委服务点动身，走到此处，转镜观察侧后方。镜头见[前后对照与六维审查](../../audits/WU_VILLAGE_STREET_REVIEW.md)。

## 角色与建筑

下表每个 ID 直接对应[可编辑 BLEND](../../../tools/art/source) 中同名的 `.blend`，以及 [Godot 模型目录](../../../像素/wu_village/art_review/models) 中同名的 `.glb` 和导入设置。模型与脚本为本项目制作。采用米制、地面原点；游客和大黄正面朝 Godot −Z，店铺门脸朝 +Z。Blender 5.1.2 构建，Godot 4.7.2 实测导入。八件成品源约 2.8 MiB，放在 `res://` 外，源图、多视角和未定稿工作文件另随本地源包交付。

| ID | 用途与规格 | 可观察的检查 |
|---|---|---|
| char_tourist | 1.75 m 游客，2,578 三角面，分块肢体、背包、甘蔗和饮品挂点 | 背面可见斜挎包；走动摆臂，原持物结果显示在手边。头像来自此模型。 |
| char_dahuang | 0.925 m 黄狗，4,208 三角面，独立头尾枢轴 | 坐姿、折耳、低胸、口鼻和红棕项圈可辨；喂食沿原规则转身、动头摆尾。 |
| env_shop | 39,508 三角面，完整实体屋顶、砖墙、蓝铁皮棚、营业窗、商品与台面 | 掉漆字已烘进店面，可见报捆、秤、陈货与吴姨；绕至侧后方能看见墙和屋脊。 |
| env_locust | 37,412 三角面，树根、分叉、红绸带和树冠 | 树干与树下公示栏、大黄分开，地面有树影。 |
| env_lane | 15,432 三角面，可重复路段，含车辙、修补、杂草和路肩 | 从店与树之间转入北巷，泥路仍连续。 |
| env_cottage | 20,922 三角面，前后可见的瓦房 | 沿巷、东向和北面以不同朝向实例化，形成中景屋顶。 |
| env_ridge | 18,720 三角面，三层山脊和沿坡树丛 | 从树旁转镜看到北、东两片山体。 |
| env_broadcast | 580 三角面，沿街广播杆 | 经过时识别喇叭和线杆，保留原碰撞。 |

[角色生成器](../../../tools/art/street_characters.py)保留角色比例和部位配色，并可独立打开源文件和 GLB 回读。[环境生成器](../../../tools/art/street_environment.py)保留各部件的组织、色板和固定种子。静态环境每个 GLB 一个网格，以 PBR 材质合并。店铺有三个表面，槐树有三个表面，村屋有两个表面。控制器、简碰撞、导航及可交互文字在 Godot 维护。八个导入资源共 22 个游戏表面使用线性顶点色，通过[材质回归](../../../像素/wu_village/art_review/tests/test_street_materials.gd)逐面检查。

## HUD 与再生产

| ID | 源与生成方式 | 游戏输出及检查 |
|---|---|---|
| HUD-portrait | char_tourist 的 Blender 相机，读取同一头部和服饰 | player_portrait.png；并排检查三维模型与角落小像 |
| HUD-paper / dark / wanted | 项目 ImageGen [透明原图](../../../tools/art/street_hud.source.png)及 [Pillow 清理脚本](../../../tools/art/street_hud.py) | paper_frame、dark_frame、wanted_frame；九宫格保留边角，纸纹与字分层 |
| HUD-icons / touch | 同一脚本内的逐像素图元及配色 | street_icons、touch_controls；键帽、地图指示、星位与触摸按下态 |
| ENV-notices / orchard | [街景脚本](../../../像素/wu_village/art_review/street_map.gd)与[可编辑场景](../../../像素/wu_village/art_review/street_world.tscn) | 牌文、果树、道路边界、灯光与锚点随场景维护；可在 Inspector 调牌位、灯位和能量 |
| ENV-print | [印刷与矿物纹理生成器](../../../tools/art/street_print.py)，Noto Sans SC（SIL OFL） | 老木栏的红头纸、村规章、山墙褪色标语和可平铺的微粒；游戏材质启用 mipmap |
| ENV-arrival / lane | [入村服务点](../../../像素/wu_village/art_review/arrival_frontage.tscn)、[道路与院坝过渡](../../../像素/wu_village/art_review/street_apron.gd)、[道路中景](../../../像素/wu_village/art_review/lane_landmarks.gd) | 从村口到吴姨窗前可见土路、菜畦、院墙、板凳、广播喇叭及弧形架空线 |
| CHAR-shopkeeper | [吴姨的可编辑体素与动作](../../../像素/wu_village/art_review/street_keeper.gd) | 身高 1.659 m，828 三角面，低髻、袖口、围裙与竹扇。柜台触发沿用原交易入口 |

在仓库根执行下列命令；先把环境变量指向本机现有执行文件和任务盘工作目录。HUD 脚本按自身位置输出游戏资源；复演应先按相同相对结构将脚本和输入图复制到任务盘。项目主控规定完整的检查和返工程序。[项目美术 Skill](../../../.agents/skills/wu-village-art-pipeline/SKILL.md) · [第三方采购、许可和工具测试](../../audits/WU_VILLAGE_ART_PIPELINE_AUDIT.md)

```powershell
& $env:BLENDER_BIN -b --factory-startup --python tools/art/street_characters.py -- --output "$env:WU_ART_WORK/actors"
& $env:BLENDER_BIN -b --factory-startup --python tools/art/street_characters.py -- --output "$env:WU_ART_WORK/actors" --verify
& $env:BLENDER_BIN -b --factory-startup --python tools/art/street_environment.py -- --models "$env:WU_ART_WORK/models" --sources "$env:WU_ART_WORK/sources" --previews "$env:WU_ART_WORK/views"
python tools/art/street_hud.py
python tools/art/street_print.py --font "$env:NOTO_SANS_SC"
& $env:GODOT_BIN --headless --path ./像素 --import
& $env:GODOT_BIN --headless --path ./像素 --script res://wu_village/art_review/tests/test_street_materials.gd
```

交付目录中的 `WuVillageStreet-ArtSources.zip` 含源文件、GLB、生成器、实际图像、许可说明及哈希索引。六个环境 GLB 在第二个空目录重建后哈希相同。Python 3.12.3 / Pillow 10.4.0 在独立目录重建五张 HUD 贴图，五份 SHA-256 均与仓库一致。模型正侧背和 Blender MCP 回读记录在交付目录的 `characters/`、`environment-turnarounds/`。
