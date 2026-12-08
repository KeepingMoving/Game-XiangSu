# 07 · 美术、音频与特效

正式界面采用午后村口插画、米纸纹理、墨绿主色和赭色提示。生图原件为无字封面、纸纹与六枚插画的透明底图集；工具将其导出为可平铺纸纹、封面和独立小图。HUD 的纸色、墨绿、赭色九宫格使用同一纸纹派生。车票和回执可引用对应插画；金额、标题和选项使用可聚焦的原生界面绘制。封面中文使用单独的思源宋体系 Noto Serif SC 字形子集。[素材处理脚本](../tools/art/build_field_guide_assets.py) · [HUD 九宫格](../tools/art/street_hud.py) · [宋体许可](../像素/wu_village/ui/OFL-NotoSerifSC.txt)

正式村庄的站车、主任、农户、田间作物、附属农具、祠堂、狗窝、母鸡与南侧田坎由项目美术管线维护。定稿前同时检查各 POI 的正常肩后镜头、可交互轮廓及玩家退路。生产资产清单附可编辑生成器、实拍及发现遮挡或曝光问题后的修正记录。[全村交接](audits/WU_VILLAGE_PRODUCTION.md)

吴家村从[项目美术 Skill](../.agents/skills/wu-village-art-pipeline/SKILL.md)进入生产。街口的 BLEND 源、GLB、配色、脚本、九宫格、肖像、场景和取证机位见[资产清单](design/wu-village-v1.3/street-assets.md)。评审阶段将局部补光、观察角度和遮挡修改与[实拍前后图](audits/WU_VILLAGE_STREET_REVIEW.md)共同交接。

午后街口的主光照在大黄靠街的一侧，屋檐、槐树和游客投下长影。宣纸张贴物、褪色墙字、掉漆招牌属于场景，任务、钱款、关注度和交互提示则分别从运行状态取值。修改店铺转向时要同时复核营业窗的碰撞、售货点、地图占地和肩后相机里的商品可读性。

## 吴家村美术生产筹备

工具、真实小卖部机位和六维差距已在试玩提交 `d57b285` 上核对。[2026-12-08 审计](audits/WU_VILLAGE_ART_PIPELINE_AUDIT.md) · [街口设计](../openspec/changes/establish-wu-village-art-pipeline/design.md)

## 吴家村 0.5.0 声场

10 段原创单声道 WAV 由 [Python 生成器](../tools/audio/build_wu_village_cues.py)重建，收录于[声音清单](../tools/audio/README.md)。风声使用完整 7.2 秒 PCM 循环。其他短音使用 Godot 短音压缩。昼夜与重要反馈的环境响度在 [first_playable.tres](../像素/wu_village/session/first_playable.tres) 调整。广播铃走独立音源，位置音源用既有世界坐标，静音时仍可看字幕与警示。复核命令和 Windows 实际混音见[交接](devhandoff/wu-village-audio.md)。

## 吴家村首切片

[ART-MASTER-001](design/wu-village-v1.3/reference/ART_MASTER_001.png) 确定暖色真实体素和纸本像素 HUD。村庄建筑、地形、标牌、农作物、角色、面板和短音均由本项目源文件构造。地形不投射阴影，房屋和树的简化碰撞与视觉网格分开。中文通过本地字体资源绘制，标牌文字和 HUD 实时更新。

[字体子集](../像素/wu_village/ui/wu_village_sans.ttf)源自 Google Fonts 中 SIL OFL 1.1 的 Noto Sans SC，取字重 540，子集重命名为 Wu Village Sans。新增中文后按运行字符串检查字形覆盖，许可随包附带。[OFL 原文](../像素/wu_village/ui/OFL-NotoSansSC.txt) · [字体上游修订 a85815a](https://github.com/google/fonts/tree/a85815a42757630ce188fdad368c2dfc444d4773/ofl/notosanssc)

## 工程基线历史

现有素材只有 [icon.svg](../像素/icon.svg)，原稿宽高为 128 × 128。引擎通过项目图标字段加载它，[导入设置](../像素/icon.svg.import)保存纹理类型、UID、SVG 缩放和压缩配置。可编辑 SVG 和导入元数据随 Git 共享，缓存由每次干净导入重建。

首次审计没有发现模型、材质、Shader、动画、音轨或粒子资源。像素风的具体分辨率、贴图过滤、光照、声音响度和特效强度均为 TBD。新资源出现时就近记录作者、来源和许可证，保留人类可编辑的源文件。模型确认单位、轴向和材质依赖；声音确认采样与循环边界；视效随实际场景记录 GPU 开销。

当前 995 字节的图标不需要 Git LFS。引入大型且频繁变更的二进制资产时，先记录实际大小、历史增量、协作者下载成本和仓库配额，再决定追踪模式。
