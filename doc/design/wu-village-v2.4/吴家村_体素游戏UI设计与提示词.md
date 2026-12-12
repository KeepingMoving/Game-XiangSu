# 《吴家村》体素游戏 UI 设计与提示词

**美术方向 · 体素村庄 × 乡村票据印刷 × 轻拟物**

主菜单选中一张进村票，走在村里只露出一截日期票根，和吴大爷说话时展开一张带头像的回执，打开背包时翻到自己的物资账。几张纸都像出自村口同一家印刷铺。

| 现在想做的事 | 直接使用 |
| --- | --- |
| 给现有游戏做界面改版 | 复制第 1 节给 Codex，附原图和喜欢的体素版效果图 |
| 只画一张新页面 | 复制第 2 节，再追加第 3 节里对应的一行 |
| 试着复现这次四张体素效果图 | 在第 5 节选对应英文原稿，按说明附图 |
| 检查成品有没有跑偏 | 对照第 4 节，在真实游戏里走一遍 |

以主菜单、吴大爷对话、村口 HUD、体素背包这四张图为视觉参考。前面的写实村庄示意稿可以忽略。下列尺寸是按 1280 × 720 拟的起点。背包容量、快捷栏数量、物品、时刻、状态条和按键以项目数据为准。

## 1　给 Codex 的实现提示词

将下面整段贴入已有游戏项目。可以把第一行的目标换成某个具体页面。

```text
请在现有《吴家村》项目中统一游戏 UI，先完成主菜单和吴大爷对话，再把相同风格应用到已有的 HUD、背包和其他同类页面。只改视觉与必要的 UI 交互反馈。保留原有 3D 体素场景、美术资产、相机、人物、剧情文本、按键映射、动作回调、数据与存档。不要凭概念图增删玩法、选项或物品，不替换已有背景，不把效果图整张贴进游戏。

开始前先查看项目约定、引擎版本、现有场景、主题、字体、输入、UI 缩放和数据绑定。沿用项目架构和可用资产，优先复用现有控件与场景。保存当前页面截图作为对比。先说明现有资源与改造位置，然后实施并验证。

【共同语言】
以中国乡村老饭票、村委会回执、供销社账本为视觉来源。用纸张承载信息，用窄票根区分身份，用朱红三角表示当前焦点。体素感出现在转角、箭头、头像和物品上。标题有老印刷品的方正重心，正文用清楚的现代中文字体。让玩家在移动时看到村子，在对话时看清回答，在整理背包时看清物品。

【共享设计参数】
以 1280×720 为初始设计坐标，适配项目原有缩放。暖米纸 #F3E5BE，深松墨 #193A30，朱红 #A43826，浅麦黄选区 #F7D98D，橄榄灰格线 #92946B，深底反白字 #FFF2CF。深底文字优先反白。正文用深松墨，朱红主要留给焦点、印章和少量标题。颜色集中维护。
间距采用 4、8、12、16、24、32。分隔线 1 像素，外缘 2 像素，转角做两级短直角切口。外层只留一层约 3 像素硬投影。纸纤维极淡，只作用于纸底。停用多层阴影、橙色发光描边、胶囊按钮、镀金边和大圆角。日出梯田图案每个主面板最多出现一次，票证物品原画除外。
主标题首选有授权的粗宋体或自绘字标，约 84–96 像素。页面标题 26–32，NPC 说话 22–24，选项及正文 18–20，按键提示 15–16。使用项目现有且覆盖中文的字体。若缺少宋体可先用现有中文粗体。不要把整层中文做成低分辨率像素字，也不要把字、金额或按键烘进底图。
图标从项目现有体素模型取材，三分之四视角、统一左上光、统一基线、轮廓占格子约 70%。像素头像使用整数倍率及最近邻采样，文字独立清晰渲染。不要对整个 UI 强制最近邻。

【主菜单】
保留原画左侧树荫、右侧橘猫和蝴蝶，左侧约 8% 起排。保持“欢迎来到 / 吴家村 / 壹 第七只猫”的信息顺序。“壹”使用小朱印。保留“走进村子、操作指南、退出游戏”。
三个选项使用同宽稳定点击区。只有当前焦点出现一张约 320×68 的浅色横票，左边朱红三角，右边是短虚线隔开的日出山纹。其余为深树荫上的米白文字。切换时票底和指针移到新行，三个标签的文字起点与基线始终稳定，选中与未选中不会推动布局。实际点击区保持原位，动画中可继续响应输入。

【NPC 对话】
把头像、姓名、台词、回答、操作提示整合进同一张横向回执。短对话参考宽约 900、高约 288–312，距底 20–28。左侧票根约占 16%，用竖向孔线隔开，放原 NPC 像素头像、朱红姓名印和一枚小山纹。右侧上方放台词，下方按顺序放全部选项，最下方放轻量按键提示。
把原先四个独立的厚按钮变成可整行点击的回答。编号等宽，选项正文左对齐，行间只留细线。未选中时无独立底色。焦点项同时显示朱红三角、浅麦黄横带和红字。箭头单独预留一列，文字不左右跳。鼠标和键盘共用同一个焦点，不允许同时高亮两行。保留数字直选、鼠标、上下移动、回车确认、Tab 换个说法、Esc 先走了及项目现有逻辑。提示文案从现有输入映射读取，原来能点的辅助操作仍然能点。
当前截图的四项只用于回归测试，不要把它们写死。正文和选项可换行，增加行高，短台词主动收紧。空间不足先收掉票根底部装饰和多余空白，再按原有逻辑分页或让选项区滚动。焦点行随时可见，不能遮住人物脸、关键道具或猫，也不能裁字。

【日常 HUD】
用一张短票根放已有日期和时刻，状态条细而方，保留能识别属性的图形。底部快捷栏使用同一条纸带，选中格用四枚朱红直角和小三角。常驻界面不铺大纸底，不重复显示标题。交互提示用深绿小底、米白键帽和简短动词，跟随本次真正可交互的 NPC 或物体。靠得太近时避让角色面部并把箭头指向正确对象。进入对话后隐藏已经失效的交谈提示，退出时按实际可交互状态恢复。

【背包】
已有背包改成平展的物资账本。左页分类、等大方格和货币，右页物品图、用途、批注与现有操作。格子共享细线。快捷栏与背包复用相同物品图和焦点标志。示意为 5 列 4 行，实际根据项目容量、可用宽度和字体缩放排版。数量与可用动作跟随数据更新，换物品不得遗留上一件的文字或按钮。没有“翻看背面”的物品不显示这个动作。

【实现和验证】
若项目是 Godot 4，优先沿用现有 Theme 和控件类型。可用 Theme Variation 统一按钮、文字和状态，用 NinePatchRect 或 StyleBoxTexture 保留票角，孔线、太阳、头像和图标独立绘制，避免跟随背景拉伸。用容器安排内容和焦点，避免大量绝对坐标。装饰层不拦截鼠标。其他引擎沿用项目的等价做法。
不把纸纹、印章、日出反复叠到每个子按钮。若缺美术资源，可用可替换的简洁图形先完成交互，逐项说明缺失资源。优先复用，不新建无关框架。
运行项目，实际检查 1280×720、1920×1080 和可用的窄屏比例。测试键鼠切换、快速连按、长中文、不同选项数、切页后焦点恢复、空物品和满背包。输出改动文件、原因、实测结果、前后同机位截图及未验证项。不要把生成的效果图当成实机验证截图。
```

## 2　给生图模型的中文母提示词

用法是附上要改的实机图作为第一张输入，再附体素版主菜单或对话效果图作为风格参考。手头只有原图也可以直接使用下面的材质描述。

```text
请基于第一张原始游戏截图，只重新设计【页面名称】的 UI 覆盖层。输出一张 16:9、全屏、中文、正在操作中的 PC 游戏截图。锁定原有第三人称体素场景、方块大小、人物比例、相机、光影和场景内道具。若有第二张图，只借用印刷风格，不复制页面功能。原图里被旧界面挡住的区域按原有体素地面延续。保留全部已有中文与功能，不额外编造任务、标题、角色或栏目。

视觉依据是中国乡村食堂的老饭票。米色无涂层纸，深松绿油墨，朱红细双线，直角阶梯切口，断续齿孔，一枚红日从墨绿梯田后升起的双色小版画。纸面干净，轻微纤维仅在大色面可见。边缘和小图形用方块轮廓呼应体素场景，文字保持清晰。标题用方正粗宋体，正文用易读黑体，数字等宽，头像使用原角色像素画，物品用同一光向的三分之四体素小模型。

每个页面只有一个当前操作焦点，用朱红三角和浅麦黄色块共同指示。其他操作降低视觉重量，点击区域不缩小。每个主要承载面最多一枚日出山纹，装饰服务于身份、分区或选中状态。控制对比，角色脸、关键物品和路线清楚可见。所有图文边缘完整，简体中文逐字准确。

避免圆角网页卡片、四周发亮的橙框、每个选项单独厚描边、塑料浮雕、全屏泛黄滤镜、羊皮卷、金属包角、水墨古风、手机抽卡界面、手绘写实人物、整屏像素化、额外英文或水印。
```

## 3　切换页面时追加一句

| 页面 | 追加的构图指令 |
| --- | --- |
| 开始菜单 | 保留橘猫和树荫，三行操作中只给当前行一张票底，票尾是日出梯田，其余两行直接反白排字。 |
| NPC 对话 | 下方一张横回执，左侧头像姓名存根，右侧台词、编号选项和按键提示，只有当前回答带浅黄横带与红三角。 |
| 游玩 HUD | 村庄占主画面，左上日期票根、人物旁交互键帽、底部一排窄快捷格，人物周围不留多余面板。 |
| 背包 | 一册平开的物资账，左页方格右页详情，数量靠右下，体素图标与快捷栏相同，选中格有四个朱红角。 |
| 村民委托 | 村委会登记簿，左栏委托人和短标题，右栏写清地点、要做的事与报酬，办结后才盖一个“已办结”章。 |
| 供销社 | 商品目录和结算小票并排，单价、数量与合计按位对齐，只突出最终应付。 |
| 村民关系 | 村民通讯簿，左页姓名与像素小照，右页关系及来往记录，保留项目原有关系称谓。 |
| 设置与操作指南 | 采用清爽的印刷说明页，左列栏目，右列控件，数值对齐。大段文字背后不铺纹理。 |
| 短通知 | 屏幕边缘一小截收据，只写图标、物名和变化数字，连续同类通知合并，不遮人物。 |
| 异常事件 | 沿用普通界面的排版，只改变一个细节，比如日期提前一天或日出变成双日。真正可以操作的选项仍用同一套焦点标志。 |

## 4　让四张图在游戏里接得上

1. 在主菜单上下移动。票底跟着当前项走，文字不偏移。按确认只触发当前项。
2. 进入村里。对比日期和快捷栏，确保角标、格线、图标像素比例一致。交谈提示应指向吴大爷，避免落到主角背后。
3. 打开对话。原稿保留“帮我扶一下！慢点，底下还有个活的。”逐项检查“您先松手，我来接！”“我扶门。里头还有几只？”“您拿的这卷多重？”“我先看看，怕给您添乱。”任何时候只高亮一个答案。
4. 打开背包。对比快捷栏与背包里同一张饭票，检查物品身份、颜色和数量。背包选中格要有完整四角，名称、数量与操作以游戏实际数据为准。
5. 将截图缩小至一半。如果只剩一堆醒目的框，先降低普通线条对比度。保留当前选项、说话人和物品轮廓，再考虑加装饰。

**素材拆分建议**　先做一套无字票底、一条孔线、一枚日出山纹、一套焦点三角与四角、一套键帽。头像、物品、中文、价格和状态独立更新。生成图适合确认美术方向。图中选区尺寸、按键和重绘的场景细节无需照搬。

## 5　四张体素效果图的英文生图原稿

以下是本次使用的完整文本，按需复制其中一段。附图顺序会影响结果。若没有单独的饭票图，用中文母提示词里关于米色纸和日出梯田的描述替代对应图片说明。再次生成时，文字、角色与格子仍可能有细微差别。

### 5.1　主菜单

依次附上原始橘猫主菜单图、拟物版明日饭票。

```text
You are an expert console game UI artist doing a surgical UI-only redesign pass on an EXISTING Chinese voxel indie game called 吴家村. Input image 1 is the edit target. Retain its exact full-bleed 16:9 framing and unchanged background pixels wherever possible. Input image 2 is ONLY a print-design reference from the same world, never copy the coupon's words, numbers, or food into this screen. Return only ONE finished, in-engine looking game screen, edge to edge. Never a presentation slide, concept board or photo of printed paper. Preserve all the original Simplified Chinese text as specified, crisp and correctly typeset. Do not invent labels or a watermark.
Shared visual direction: borrowed from authentic old Chinese village ration slips, two-ink township printing, adapted to the scale and squared silhouettes of a VOXEL world. Clean warm rice paper #F3E5BE, deep ink pine #193A30, mineral vermilion #A43826, faded olive. Clean precise square edges and measured 2-to-4 pixel stair-steps in cut corners and small graphics. A tiny woodcut sun rising over blocky tiered fields is the shared motif. Subtle ink tooth only on large flat surfaces. Confident vintage Chinese print typography, sturdy dark strokes, beautifully spaced and high contrast. Regular clear modern Chinese sans for small readable text, strong Song-style printed headlines. No distressed pseudo-antique stains, gold filigree, glossy surfaces, mobile app UI, generic orange highlights, bevels, rounded pills, giant decorative borders or blurry pixel font. No new 3D elements.
EDIT ONLY THE TITLE AND MENU LETTERING AND BUTTONS at the LEFT of the first image. Preserve its original detailed voxel orange tabby perched on the right brick wall, butterfly, tree, bright hanging flowers, distant hills, tiled rooftops, red tassels, pavement, lighting and shadow. Keep all original voxel steps and exact illustration as is. Keep the negative space in the dark foliage at the left. Keep the title and controls floating directly on this dark green space, left aligned, NOT on a large board. NO opaque sheet behind the title. No overall paper grain on the village, no border around the screen. In the left third ONLY create an outstanding, high character, incredibly legible game title lockup and menu with the following precise text and hierarchy.
At x=8% near top left, small warm cream widely tracked “欢迎来到” with a short thin traditional printer's rule to the right of it. Dominating the dark area, a stunning, largest “吴家村” in beautiful custom heavy squared Chinese Song woodblock display lettering, ivory, carved angular flares and clean chunky strokes, a single subtle hard dark moss-green 3px offset ink shadow. Keep a strong bold readable rectangular silhouette. No brush calligraphy. Right below, the exact chapter line, a tiny square red seal with the single ivory character “壹”, a small gap and neatly tracked “第七只猫” in ivory. Do NOT change title wording.
Below this group, keep generous breathing room. A column of THREE actionable game menu entries. The current focus is “走进村子” on ONE beautiful light cream die-cut horizontal village travel ticket approximately 24% of the screen width, 9% high. A tiny vermilion pixel triangular cursor on the left, bold dark pine text, a thin vermilion inset double printed rule, stepped notched corners. On the far right of this selected ticket only, a short vertical line of perforations separates a miniature two-ink pixel engraving of green terraced hills and a red sun, matching the second reference. No other symbols or words on that ticket. The inactive entries “操作指南” and “退出游戏” are equally spaced directly on the dark foliage in plain warm ivory type, with the first character aligned to the beginning of “走进村子”, no tiles, no filled buttons, no round corners. Their touch of decoration is a single subtle short fine faded rule between them. All original options retained. Treat the ticket as a focus indicator that can move between menu rows. No additional captions, key hints, toolbars, bottom UI or HUD. Preserve the quiet asymmetry and vibrant beauty.
```

### 5.2　吴大爷对话

依次附上原始吴大爷对话截图、拟物版明日饭票。

```text
You are an expert console game UI artist doing a surgical UI-only redesign pass on an EXISTING Chinese voxel indie game called 吴家村. Input image 1 is the edit target. Retain its exact full-bleed 16:9 framing and unchanged background pixels wherever possible. Input image 2 is ONLY a print-design reference from the same world, never copy the coupon's words, numbers, or food into this screen. Return only ONE finished, in-engine looking game screen, edge to edge. Never a presentation slide, concept board or photo of printed paper. Preserve all the original Simplified Chinese text as specified, crisp and correctly typeset. Do not invent labels or a watermark.
Shared visual direction: borrowed from authentic old Chinese village ration slips, two-ink township printing, adapted to the scale and squared silhouettes of a VOXEL world. Clean warm rice paper #F3E5BE, deep ink pine #193A30, mineral vermilion #A43826, faded olive. Clean precise square edges and measured 2-to-4 pixel stair-steps in cut corners and small graphics. A tiny woodcut sun rising over blocky tiered fields is the shared motif. Subtle ink tooth only on large flat surfaces. Confident vintage Chinese print typography, sturdy dark strokes, beautifully spaced and high contrast. Regular clear modern Chinese sans for small readable text, strong Song-style printed headlines. No distressed pseudo-antique stains, gold filigree, glossy surfaces, mobile app UI, generic orange highlights, bevels, rounded pills, giant decorative borders or blurry pixel font. No new 3D elements.
EDIT THE DIALOGUE ONLY. Preserve exactly the low-poly cubic voxel models, pixel scale, camera, dusty lane, cart tracks, the tiny orange cat, village trees, existing building lettering, NPC in blue, man with the huge roll above him, village props and lighting from the first screenshot. Do not smooth, re-light, upscale into realism or repaint the game world. Remove all old UI from the bottom and replace it with one NEW, perfectly front-facing dialogue overlay, a die-cut village ticket of beautifully printed uncoated cream stock. Compact and contemporary enough to play. It floats horizontally in the lower center, roughly spanning x=15%..85%, y=53%..96%. No header bar across the game world. Preserve faces and the cat. Only the extra revealed space behind the old UI should be extrapolated as matching voxel ground.
The dialogue is ONE piece of paper, almost-flat, thin dark pine exterior rule, micro 4px stepped notched ends, a fine inset vermilion rule and slight hard-edged dark bottom shadow, no bulky 3D book. On the LEFT, a narrow detachable stub, 16% of the ticket width, split off by a single vertical perforation. At the top of this stub a generous clean square pixel-art bust portrait of exactly the original friendly elderly NPC with short white beard, white brows, blue cap and blue coat, matching the source pixel art, on a muted warm buff field. Under his portrait put the exact name “吴大爷” in cream printed on a narrow rectangular vermilion name chop. Near the bottom of the stub a delicate miniature two-color pixel woodcut of a red sun over stepped green fields derived from the reference ticket. The stub is only for portrait, name and this tiny motif.
On the broad RIGHT part of the same sheet, editorial typography and comfortable padding. Align the following exact Simplified Chinese lines on a clear grid. First the generously sized bold headline dialogue “帮我扶一下！慢点，底下还有个活的。” with a fine ink double rule just below. Then exactly FOUR full-width choice rows, no individual button frames or card shapes. A small pixel red right-pointing caret, barely warm yellow printed highlight strip, dark red ink number and strong vermilion Chinese text together indicate ONLY the first row currently selected. Other three rows are flat on cream, numbers neatly in their own column, dark ink green text, separated by subtle fine olive horizontal rules. Set the four rows precisely as follows, with actual clean numerals:
1   您先松手，我来接！
2   我扶门。里头还有几只？
3   您拿的这卷多重？
4   我先看看，怕给您添乱。
Finish with a delicate ruled footer. Left side small but clear keyboard legend “按数字或点击回答　↑↓ 选择　回车 确认”. Right side compact squared off outlined keycaps “Tab” followed by “换个说法” and “Esc” followed by “先走了”. One baseline. No other controls, stamps or text. All four options are equally spaced. No elements or text cut off. Render this as a beautiful usable game shot, professional layout and precise Chinese glyphs, with the VOXEL game still unmistakably the same original image.
```

### 5.3　日常 HUD

依次附上原始吴大爷对话截图、改版后的回执对话效果图、拟物版明日饭票。

```text
Create ONE final full-screen 16:9 PC game screenshot by editing the FIRST uploaded screenshot of the original Chinese 3D voxel indie village life game 吴家村. Remove the old conversation panel covering the lower half of input 1 COMPLETELY, including portrait, letters, numbers and controls. Reconstruct the hidden area logically from the visible play scene above: voxel paved dusty ground, shoes, lower legs, shadows. The whole background remains the same unmistakable game and place: the EXISTING cubic 3D voxel village, angular stepped trees, identical block people and their block faces, little orange block cat at the tracks, old man in blue with a white beard, the strange enormous coil, tiled gate, same time of day and original hazy desaturated sun. NEVER render realistic humans, soft high-poly people, a painted illustration or photoreal environment. Preserve the same third person camera and the layout of the yard. No sky added.
Input 2 is a screenshot of the approved dialogue UI design from this game, borrow ONLY its actual color palette, tiny blocky sunrise field engraving, stepped paper cuts, red ink cursor and printed style, no dialogue whatsoever in this new shot. Input 3 is an in-world ticket item. Use a CONSISTENT native game interface language combining vintage Chinese small-town printed matter with blocky 3D voxel art. Warm cream stock #F3E5BE, dark ink green #193A30, brick vermilion #A43826. Clean green 2px keylines, small 4px squared step notches, no rounded bevels, no gloss, no sci-fi, no western fantasy parchment, no decorative noise. Small readable Chinese in crisp modern Hei, chapter headers in bold Song. Do not pixelate text. Precisely typeset Simplified Chinese. No mockup board, poster, watermark, extra invented UI or browser.
The player has CLOSED THE DIALOGUE and is back to wandering around, near enough to talk. Show the playable character's entire voxel body and feet with the green shoulder satchel, standing at center in front of the NPC. Show the full third-person game world behind a MINIMAL HUD occupying less than 9 percent of total screen area. Vast majority of the frame is gameplay. Only three small clusters on screen:
A. Upper left with 3% margin, a tiny daylight/date widget about 17% of screen width: a narrow village ticket on cream paper, small stepped ends, vermilion fine printing, on its left a miniature TWO-INK PIXEL ENGRAVING of a sun rising behind terraced green fields, on the right the exact concise date and hour “夏 12日   16:40”. Directly under it two slim straight squared segmented voxel game gauges of slightly different fill lengths, a red one with a tiny pixel heart at left and an olive one with a tiny pixel leaf, both on deep green backing. No floating panel around both gauges, squared ends. No more controls in top row.
B. ONE small anchored contextual “E  交谈” in a tight dark ink-green rectangle with tiny cream square E keycap, warm ivory text and a small pointing tab, near but not covering the older villager. No portrait, no other text in center.
C. The BOTTOM CENTER quick access belt, no more than 28% of total screen width, ample bottom margin. FIVE crisp perfectly SQUARE equal slots in one short warm ivory stock strip, fine ink dividers. A tiny number 1 2 3 4 5 at top left of each. Five miniature unmistakably 3D VOXEL items from the same game, in this order: red and cream block enamel thermos, red voxel tomato, cream paper meal ticket inspired by reference 3 with a tiny sunrise, voxel brass key, voxel yellow corn. Items are colorful isometric block art, not realistic, not soft painted. Slot 3 ONLY has a pale yellow fill, four red pixel corner brackets and a tiny red triangle below. No item names.
This is a quiet game HUD shot, the scene, little cat and mechanics are the point. Do not enlarge the HUD. NO large menus or paper panels, no open book, no inventory overlay, no slogan or menu texts.
```

### 5.4　体素背包

依次附上原始吴大爷对话截图、改版后的回执对话效果图、拟物版明日饭票。

```text
Create ONE final full-screen 16:9 PC game screenshot by editing the FIRST uploaded screenshot of the original Chinese 3D voxel indie village life game 吴家村. Remove the old conversation panel covering the lower half of input 1 COMPLETELY, including portrait, letters, numbers and controls. Reconstruct the hidden area logically from the visible play scene above: voxel paved dusty ground, shoes, lower legs, shadows. The whole background remains the same unmistakable game and place: the EXISTING cubic 3D voxel village, angular stepped trees, identical block people and their block faces, little orange block cat at the tracks, old man in blue with a white beard, the strange enormous coil, tiled gate, same time of day and original hazy desaturated sun. NEVER render realistic humans, soft high-poly people, a painted illustration or photoreal environment. Preserve the same third person camera and the layout of the yard. No sky added.
Input 2 is a screenshot of the approved dialogue UI design from this game, borrow ONLY its actual color palette, tiny blocky sunrise field engraving, stepped paper cuts, red ink cursor and printed style, no dialogue whatsoever in this new shot. Input 3 is an in-world ticket item. Use a CONSISTENT native game interface language combining vintage Chinese small-town printed matter with blocky 3D voxel art. Warm cream stock #F3E5BE, dark ink green #193A30, brick vermilion #A43826. Clean green 2px keylines, small 4px squared step notches, no rounded bevels, no gloss, no sci-fi, no western fantasy parchment, no decorative noise. Small readable Chinese in crisp modern Hei, chapter headers in bold Song. Do not pixelate text. Precisely typeset Simplified Chinese. No mockup board, poster, watermark, extra invented UI or browser.
Now the player has opened the REAL IN-GAME BACKPACK. Create a restrained, usable full view of a village supplies register open as a flat two-page album taking about 74% width and 75% height centered on the screen, the original low-poly voxel game visible (gently darkened) on all 4 sides. The player's inventory is crisp and clean and fills the album. Not a realistic photograph: tactile with discreet paper grain and absolutely SQUARE stepped silhouettes, extremely thin hardcover edge in dark cypress, 2-3 pixel stepped cut corners like ref 2, 1 thin vermilion inset rule. A small square red cloth tab pokes down below the spine. NO realistic curled corners, no 3D leather, no ornate weathering, no saturation or decoration overload. Straight-on view with pixel-solid hard shadows, perfectly horizontal baseline. No rounded panels.
Left page: heading “随身物品” aligned to left, “12 / 20” to right. A compact tab rail “全部   食物   工具   票证”, exact label 全部 marked by short red underline. One precise FIVE COLUMNS BY FOUR ROWS grid, 20 equal square slots with thin muted olive printed grid lines on ivory. Only first 12 slots filled, rest EMPTY. First row: blocky red enamel thermos, voxel tomato, tiny cream meal voucher, blue handled scissors, bowl of red braised pork. Second row: voxel brass key, voxel enamel mug with red star, voxel sweet potato, a voxel blue flashlight, folded voxel blue cloth. Third row: voxel corn cob and voxel red biscuit tin, rest blank. Every individual icon is a polished tiny 3/4 view crisp 3D isometric VOXEL INVENTORY SPRITE like an item rendered from this low-res chunky game engine with square stair step silhouette, consistent lighting, clear pixel clusters, clean shadows, NO hand-painted realistic items. A few tiny quantity digits bottom right. Only slot 3 in row 1 selected with four red square corner brackets, pale warm fill and tiny red triangle. Left footer: small pixel coin then “现金 86.50 元”.
Right page: show the meal voucher in reference 3 reinterpreted as a voxel-era two-ink printed ticket item, wide and flat, small 2° tilt. Beautiful PRINTED artifact with a sunrise over blocky green terraces, vermilion “明日饭票”, title “吴家村人民食堂”, perforated stub and red stamp “明日有效”, remove any buttons from the printed ticket. Below the item is a clear left-aligned bold “明日饭票” heading and a compact “票证” tag. Under that the exact sentence “可在村食堂兑换一份红烧肉。” Under a thin ink rule, a single more casual, smaller handwritten comment “昨天来时，也写着明日。” Bottom of right page, two actions on one baseline: a vermilion pixel wedge at left of the highlighted “翻看背面” on a short pale ochre selection band and “收好” in plain ink green to the right. In the exterior bottom right screen corner a compact outlined keycap “Esc” followed by “关闭”. No extra panels, no portraits, perfectly readable in-game UI.
```
