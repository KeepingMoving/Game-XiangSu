# 07 · 美术、音频与特效

## 吴家村 0.5.0 声场

10 段原创单声道 WAV 由 [Python 生成器](../tools/audio/build_wu_village_cues.py)重建，收录于[声音清单](../tools/audio/README.md)。风声使用完整 7.2 秒 PCM 循环。其他短音使用 Godot 短音压缩。昼夜与重要反馈的环境响度在 [first_playable.tres](../像素/wu_village/session/first_playable.tres) 调整。广播铃走独立音源，位置音源用既有世界坐标，静音时仍可看字幕与警示。复核命令和 Windows 实际混音见[交接](devhandoff/wu-village-audio.md)。

## 吴家村首切片

[ART-MASTER-001](design/wu-village-v1.3/reference/ART_MASTER_001.png) 确定暖色真实体素和纸本像素 HUD。村庄建筑、地形、标牌、农作物、角色、面板和短音均由本项目源文件构造。地形不投射阴影，房屋和树的简化碰撞与视觉网格分开。中文通过本地字体资源绘制，标牌文字和 HUD 实时更新。

[字体子集](../像素/wu_village/ui/wu_village_sans.ttf)源自 Google Fonts 中 SIL OFL 1.1 的 Noto Sans SC，取字重 540，子集重命名为 Wu Village Sans。新增中文后按运行字符串检查字形覆盖，许可随包附带。[OFL 原文](../像素/wu_village/ui/OFL-NotoSansSC.txt) · [字体上游修订 a85815a](https://github.com/google/fonts/tree/a85815a42757630ce188fdad368c2dfc444d4773/ofl/notosanssc)

## 工程基线历史

现有素材只有 [icon.svg](../像素/icon.svg)，原稿宽高为 128 × 128。引擎通过项目图标字段加载它，[导入设置](../像素/icon.svg.import)保存纹理类型、UID、SVG 缩放和压缩配置。可编辑 SVG 和导入元数据随 Git 共享，缓存由每次干净导入重建。

首次审计没有发现模型、材质、Shader、动画、音轨或粒子资源。像素风的具体分辨率、贴图过滤、光照、声音响度和特效强度均为 TBD。新资源出现时就近记录作者、来源和许可证，保留人类可编辑的源文件。模型确认单位、轴向和材质依赖；声音确认采样与循环边界；视效随实际场景记录 GPU 开销。

当前 995 字节的图标不需要 Git LFS。引入大型且频繁变更的二进制资产时，先记录实际大小、历史增量、协作者下载成本和仓库配额，再决定追踪模式。
