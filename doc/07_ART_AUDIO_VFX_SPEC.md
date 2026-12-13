# 07 · 美术、音频与特效

## 天上那桌

复用原村房屋、角色骨架、纸张和环境声效。脚本为可编辑造型源。[演员](../像素/wu_village/banquet/cast/cast.gd)和[挂檐](../像素/wu_village/banquet/setting/porch.gd)按厘米造型，进场拼装。何闲坐姿区分髋膝，猫嘴对齐接球点。[树冠材质](../像素/wu_village/banquet/canopy.gdshader)只在送餐中让开镜头到旅客的枝叶，不改变原村碰撞。票据沿用原字体许可，用原工具重建字集。

## 工程基线

工程基线仅有 [icon.svg](../像素/icon.svg)，原稿宽高为 128 × 128。引擎通过项目图标字段加载它，[导入设置](../像素/icon.svg.import)保存纹理类型、UID、SVG 缩放和压缩配置。可编辑 SVG 和导入元数据随 Git 共享，缓存由每次干净导入重建。

首次审计没有发现模型、材质、Shader、动画、音轨或粒子资源。当时的像素密度、贴图过滤、光照、声音响度与特效强度未定。新资源出现时就近记录作者、来源和许可证，保留人类可编辑的源文件。模型确认单位、轴向和材质依赖；声音确认采样与循环边界；视效随实际场景记录 GPU 开销。

当前 995 字节的图标不需要 Git LFS。引入大型且频繁变更的二进制资产时，先记录实际大小、历史增量、协作者下载成本和仓库配额，再决定追踪模式。

## 晨练声场

[声音源文件](../像素/wu_village/audio/soundscape.gd)由本项目为 `add-wu-village-v24-morning` 原创。波形由 GDScript 的扫频振子、衰减包络、分频噪声和固定种子生成，不含外部录音、音乐或生成模型依赖。入树时一次合成 15 条单声道 22,050 Hz、16 位 PCM，6 个动作播放器与 1 个环境播放器由场景持有，退场时停止。修改频率、持续时间或振幅后重开场景即可重建。

| 声音 ID | 可核实的听觉线索 |
|---|---|
| `spring`、`cat`、`drop`、`paper` | 纱门弹簧的升降金属声、猫叫、晨练卷沉闷的低响、货卷里的纸。猫叫到卷落地的半秒间隔由现场触发层安排 |
| `knock` | 一次调用包含两下搪瓷碗沿，起点相隔 285 毫秒 |
| `ratchet`、`water`、`wedge` | 左摇的棘轮逐齿收紧，右摇水管喷溅与鸡叫，插楔后短木响 |
| `claim`、`accept`、`receipt`、`click`、`step` | 红布袋短铃、红纸落下、交差和音、选项点按、土路脚步。领取和结算只随成功结果触发 |
| `bird`、`breeze` | 鸟鸣首声在 3.2 秒，之后间隔 8–17 秒。低风和树叶底声为 6 秒循环，音量独立于动作声 |

用 `& $env:GODOT_BIN --headless --path ./像素 --script res://wu_village/audio/tests/test_soundscape.gd` 执行[波形回归](../像素/wu_village/audio/tests/test_soundscape.gd)。已在固定引擎的 Dummy 驱动验证 15 种波形可区分、非静音、首尾过零、碗两击与仅风声循环，单条音源归一化峰值最大 0.84。混音输出、实际事件间隔、远近辨认与舒适度另从普通游戏进程试听。

## 晨练街景与字体

本分支新作的模型、颜色和动作保留为 [街段生成脚本](../像素/wu_village/world/street.gd)、[庭院](../像素/wu_village/world/landscape/courtyard.gd)、[地表着色器](../像素/wu_village/world/landscape/paving.gdshader)、[旅客](../像素/wu_village/actors/traveler.gd)、[吴大爷](../像素/wu_village/actors/grandpa.gd)、[猫](../像素/wu_village/actors/cat.gd)及[机械](../像素/wu_village/morning/workshop.gd)。场景加载时由几何、固定种子和分件关节构建。Inspector 调整日照、雾和种子，真实镜头复核纱门、猫爪、把手、白圈和收据。没有从旧游戏导入场景或角色。

[字体子集脚本](../tools/bake_morning_font.py)以 [Noto Sans SC](https://github.com/google/fonts/tree/a85815a42757630ce188fdad368c2dfc444d4773/ofl/notosanssc) 的可变字体为输入，校验上游 SHA-256，使用 fontTools 4.59.2 实例化 550 字重。新增中文后在根目录运行 `python tools/bake_morning_font.py <原始ttf路径>` 再导入。随包附带 [SIL OFL](../像素/wu_village/ui/OFL.txt)。

## 老槐庄建筑与首页

1. 安装 openpyxl 和 Pillow 后执行 `python tools/extract_old_hamlet.py --check`，去掉 `--check` 可[重建](../tools/extract_old_hamlet.py)台账和道路遮罩。图册第二页主路按米格转录，台账门点贴角时向内收至能放门框的位置，保留原始列。
2. Blender 5.1.2 执行 `blender -b -t 4 --factory-startup --python-exit-code 1 -P tools/bake_old_hamlet.py -- <外部工作目录>`。[原创建模代码](../tools/bake_old_hamlet.py)保留按地址和顶点组编辑的 BLEND，核验后生成[运行模型](../像素/wu_village/world/houses/old_hamlet.glb)。Godot 使用线性顶点色，门牌另用 Label3D，主体占地使用简单碰撞。Blender 坐标为 Godot 的 (X,−Z,Y)。重烘后重新导入并跑村道测试。
3. [首页原图](../像素/wu_village/arrival/morning.png)由 ImageGen 为本轮生成。构图提示为 16:9 无字体素乡村晨光，左侧深绿树荫留标题，右侧橘白虎斑在砖墙上看蝴蝶，红缎槐树、灰瓦红砖、蓝棚自行车。标题、花粉、行走猫和[像素图标](../像素/wu_village/ui/village_marks.gd)独立绘制。此图仅用于首页。

## 票据版

保留橘猫首页底图与原角色。用 [Noto Serif SC 字体许可](../像素/wu_village/arrival/OFL-NotoSerifSC.txt)对应的可变字体执行 `python tools/bake_ticket_title.py <NotoSerifSC.ttf>`。[脚本](../tools/bake_ticket_title.py)核对输入哈希并只生成 900 字重的「吴家村」。黑体正文仍按上述脚本更新。阶梯纸角、局部纤维和梯田日出由原生控件绘制，文字不烘进图片。可调标题字体见 Arrival 的 title_font。
