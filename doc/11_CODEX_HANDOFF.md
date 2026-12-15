# 11 · 开发交接

## 2026-12-15 · 凶宅守则 0.7.0

当前 [Windows x64 下载](https://github.com/KeepingMoving/Game-XiangSu/releases/tag/room404-v0.7.0) 对应 `room404-v0.7.0`。仓库只跟踪源码、素材与说明。下载包取自干净检出的 Windows 预设，保留原始制作说明和许可，更新时继续使用 `Room404Watch` 存档目录。封面用猫眼来访，第二张为二台夜宵。本次发行只面向 PC。原造化作品的发布版与候审版须按平台回执分开核对，勿重复投稿。

正式工程仍是 [room404-zaohua](../room404-zaohua/project.godot)。从 [Story](../room404-zaohua/scenes/Story.tscn) 启动。旧场景供存档兼容和独立回归。改名见 7187593，移除两个菜单入口见 5618dca，就寝、来访与混音见 6669a74，广播对照测试与发布文字见 b04c0c0。正式提交分支沿用 feat/room404-lease-v5，勿改变吴家村入口。

本轮按 [add-room404-game](../openspec/changes/add-room404-game/tasks.md) 第 16 组验收。日程保存在 almanac.gd。只有访客或住户的收尾动作推进事件游标。night_rest.gd 与 session.gd 在床边和跨夜两个位置核验，night_intruder.gd 只在失败镜头出现。不要用家务数量、时间或 ready 字段推断安全。访客新增时一并补错过后的痕迹、来访用例与测试计数。

[声音工具](../tools/room404/audio/README.md)提供真实游戏总线的配对录音检查。展示图和实际游戏截图分开，发布状态与未通过真人复核的项目见[验收记录](audits/ROOM404_STORY.md)。实体手机触控、热机表现及独立听评需要另行复核。

## 2026-12-15 · 404 室蓝色复写纸

[第十组计划](../openspec/changes/add-room404-game/story-plan.md)和[验收记录](audits/ROOM404_STORY.md)对应 [0.6 独立工程](../room404-zaohua/project.godot)及 feat/room404-lease-v5。零四号模型 8356f26、492fd92、919bd15、b5c8d39。音库 9690848，七夜规则 79cf16b，场景 490ffaa，首轮回归 6e1ea4f。APK 清单 c59f734，网页声画及回放验证 796ad06。颈肩、站姿及缝扣镜头 e31c9b7。复查修复和第六夜分轨回录 e048fed。后续改版时从同一角色模型读取缝线位置，保留镜面手腕和肩膀避让的边界验证。

第十一组恢复默认入口的实物界面。设备面板见 `0c8eb6d`，招租剖面、手账、取物和触控见 `abb2d46`，签约和滑杆复验见 `d9d7078`，单次输入与换台取消见 `e74e51b`，旧版鼠标轨迹复验见 7201cfb，七类 Web 实物界面预绘见 1c454e9。新增二级页先在 [实物界面入口](../room404-zaohua/scripts/story/physical_surfaces.gd) 核对归属。保持剧情判定在会话中，并在 [界面回归](../room404-zaohua/tests/physical_ui.gd) 从正式入口验证坐标、按键和返回。父类已处理系统返回，新版不要再接一次。

以后修改默认剧情从 [Story](../room404-zaohua/scenes/Story.tscn) 进入。更换台词同时核对故事索引、设备声部和实际时长。分机不再直接结束游戏，旧逻辑只属于旧租约。请保留两份独立存档。实机验收还需核对 Android 热机、不同手机安全区及外放。造化保持本地准备，未授权登录上传。

## 2026-12-15 · 404 室监控档案

[验收报告与复现方法](audits/ROOM404_CCTV.md)含六条路线剧透。继续 [add-room404-game 第九组](../openspec/changes/add-room404-game/cctv-plan.md)，入口为 [room404-zaohua](../room404-zaohua/project.godot)，分支为 [feat/room404-lease-v5](https://github.com/KeepingMoving/Game-XiangSu/tree/feat/room404-lease-v5)。实现 `f74a00c`，回归 `9b6a8ea`，判定与检查点复核 `96ebc58`，网页转场与录音复测 `3d57841`。

新结局键与旧影片编号分开。勿在选中前将判定字段发给控件。重排不能再次截帧、授奖或落印。第七夜室内继续用 verified_calls，进楼道后沿用旧格式。现场待核验实体触控、系统音量和手持设备帧时间，造化只作本地准备。

## 404 室租约版音频交接

沿用 [add-room404-game](../openspec/changes/add-room404-game/audio-plan.md) 和分支 [feat/room404-lease-v5](https://github.com/KeepingMoving/Game-XiangSu/tree/feat/room404-lease-v5)，从基线 `35ab810` 延续。正式入口为 [room404-zaohua](../room404-zaohua/project.godot)。见[音频验收](audits/ROOM404_AUDIO.md)和[工具说明](../tools/room404/audio/README.md)。保留本地普通话母带、三类音量、继续签约与旧进度。更新录音前先核对演员、台本、母带哈希和导入模式。提交或重建无需接入语音服务。发行验收 In Progress。复核 Windows 播放端静音、Android 实体机、盲听与渠道要求，造化保持本地准备。

本轮实现见 `d121bb7`、`41ad73c`、`9c77947`、`7d664f0` 和 `eef4443`，测试见 `802e215` 与 `d521345`。复测优先使用 `handover` 不跳片路线、`first/control` 开关对照，以及浏览器的失焦和连续两轮。实际证据在单独交付的声音验收包中。

## 2026-12-14 · 404 室租约版 0.5.0

`feat/room404-lease-v5` 基于 `feat/room404-seven-nights` 的 0.3.0 提交 `d9feb54`，主要功能为 `ca63e9d`，抄表员口供修正为 `0b8c226`，继续 [add-room404-game](../openspec/changes/add-room404-game/v5-plan.md)。从 [room404-zaohua](../room404-zaohua/project.godot) 进入。原版独立入口及吴家村保持原状。双端输入和六结局回归详见[租约版记录](audits/ROOM404_LEASE.md)。PowerShell 7 的 [verify_lease.ps1](../tools/room404/verify_lease.ps1) 可在隔离存档运行。Android 使用 [android.ps1](../tools/room404/android.ps1) 的 -LeaseProject 参数。先前的 build.ps1 仍然构建 0.3 系列。

[分支首页](../README.md)提供实拍和首次运行方法，[独立工程说明](../room404-zaohua/README.md)提供构建和回归入口。[公开分支 feat/room404-lease-v5](https://github.com/KeepingMoving/Game-XiangSu/tree/feat/room404-lease-v5) 的图文说明提交为 `c86d75b`。已用未登录访问验证 README、四张实拍和下载源码。后续回归加入混音释放检查，详见验收记录。造化继续只做本地准备，保留本机绑定。安装包为调试签名，不包含签名材料。下一步为低端手机带热运行、异形屏安全区、多扬声器混音和真人盲玩。新问答录音见上方音频交接。发行复核完成前保持 In Progress。

## 2026-12-14 · 404 室值守版 0.4.0

在分支 `feat/room404-seven-nights` 的 0.3.0 基线 `d9feb54` 上继续 [add-room404-game](../openspec/changes/add-room404-game/v4-plan.md)。新版从 [room404-zaohua](../room404-zaohua/project.godot) 启动，使用自己的存档目录。旧的 tools/room404/build.ps1 仍构建 0.3 系列。新版本复建、验证与待办见[验收记录](audits/ROOM404_WATCH.md)。按用户的本地准备范围，本轮不推送或上传。

## 2026-12-14 · 404 室普通话配音 0.3.0

分支 `feat/room404-seven-nights`，提交 `c2f7773`，对应 [add-room404-game 第五组任务](../openspec/changes/add-room404-game/tasks.md)。主菜单“重看交房”可试听租客、王大妈和卡顿姐。完整配音使用 MiniMax 系统音色，按[配音制作与验证](audits/ROOM404.md)从台词表维护。仓库保留游戏实际使用的 WAV，外部交付包另含未处理音频。离线验证与打包都不需要密钥。录制和独立 EXE 并行时使用分开的用户配置与缓存目录。下一步在目标手机上检验人声与警报的可辨度，发布前复核素材与语音使用范围。

## 2026-12-14 · 404 室角色拟声 0.2.1

分支 `feat/room404-seven-nights`，提交 `c01db06`，对应 [add-room404-game 第四组任务](../openspec/changes/add-room404-game/tasks.md)。主菜单点“重看交房”可听到租客、房东和卡顿姐。修改音色从 [合成脚本](../tools/room404/reactions.py) 进入，按[重建与测试说明](audits/ROOM404.md)保留单声道 PCM。音量默认 85%，升级不覆盖已有设置。下一步在目标手机上听清门锁声与人物声的相对位置，验证扬声器音量、转屏和切后台。调试包版本代码 3，已比较 0.2.0 的证书。

## 2026-12-14 · 404 室交房演出 0.2.0

分支 `feat/room404-seven-nights`，实现 `a0c2f03`，对应 [add-room404-game 第三组任务](../openspec/changes/add-room404-game/tasks.md)。进入标题后选“重看交房”可直接预览。首次入住也会播放，跳过或看完会记住观看状态。查看[分镜、测试和录制方法](audits/ROOM404.md)。Web 首个合约镜头复用标题材质。保留两种画质的差异复测，尤其是首次启动、片尾捕获鼠标和移动浏览器音频解锁。下一步在目标手机检验字幕安全区、扬声器、持续运行帧率与真实玩家对红绿门的理解。Android 延续调试包身份，发行签名另行准备。

## 2026-12-14 · 404 室七夜试玩

实现提交 `0b49aac`，分支 `feat/room404-seven-nights`。[add-room404-game](../openspec/changes/add-room404-game/tasks.md) 尚待手机真机与商用发布复核。使用 [404 室交接记录](audits/ROOM404.md) 的 F6 或命令行入口。下一步重点验证移动浏览器首次着色器编译、操作热区、实际帧时间和扬声器音量。继续使用独立应用包及独立存档。

## 2026-12-10 · 吴家村地图工坊

双击 `tools/village-map/index.html` 编辑村图。核对正式内容选“0.9.0 游戏现状”，讨论摆位选“完整布局草案”。草案在现状上补入 24 处院落与设施、两条支巷，北河钓位西侧可找到补网棚。方案用 JSON 接力，审图用 SVG。获确认的摆位再进入 Godot 白盒。变更编号 `add-village-layout-editor`。[打开工坊](../tools/village-map/index.html) · [村庄地图与生活路线](design/wu-village-workshop/map.md)

## 2026-12-09 · Godot 0.9.0 南圩开街

在 Godot 项目管理器选中“吴家村生存指南”并运行，或打开编辑器后按 F5。封面直接显示游戏版本与开村时刻。首选“进入新村 · 首日上午”，次选“经典下午 · 末班车”。0.8.1 的默认按钮曾进入经典下午局。

新村从老村口向南连续扩展。与蓝围裙的豆角交谈，将绿牌的黄箭头转向南方。做这件事、帮西田护苗或亲手完成北河首竿，各可挣一枚村券。到南路票柜按 E 用一枚券买通票。跨过牌楼后可到青布染坊拓票、三盏茶楼听茶，向南还有梨园和磨坊。无票入街或进入施工封堤会回到村口出生点。村民档案保存领奖与通票，重开保留两者。[地图与物理测量](../像素/wu_village/first_day/districts) · [票券存档](../像素/wu_village/profile/village_profile.gd)

用直径 0.70 米、高 1.70 米的玩家胶囊逐平方米排查地面碰撞，再从村口做四邻连通搜索。旧村连通面积约 1,925 平方米，新村免票约 8,781 平方米，持票约 53,309 平方米。总地面 59,432 平方米，施工封闭 3,224 平方米。铺面在临街柜台互动。

外星猫到免费街口认路，豆角招呼赶集的人，摄影游客阿照在街里找光拍照。北河的普通鱼、怪生物及旧物共用盲钓候选池。登岸后模型、吴建国的动作和处置结果随渔获而变。[游客](../像素/wu_village/first_day/visitors) · [渔获](../像素/wu_village/first_day/fishing) · [回归入口](08_TESTING_SPEC.md)

按 Tab 打开手记，从“全村地图”切换村口商街详图。蓝点是当前玩家，底色显示免费、持票和施工区。地图使用物理场景的道路与建筑数据。[实机商街](audits/wu-village-production/south-market.jpg) · [地图界面](../像素/wu_village/first_day/districts/district_atlas.gd)

Windows 与 Android ARM64 成品均回读普通入口，分别走通农活及商街路线，两端各通过 515 项钓鱼检查。Godot 4.7.2 完成 43 个场景、231 项资源检查；经典下午离村回归 103 项通过，票据及原档案回归 29 项通过。本轮 Android 验收使用预览签名包、实际包内资源及 844×390 触控模拟；手机真机操作和持续帧率待测。变更编号 `expand-morning-village-visitors`。

## 2026-12-09 · Godot 0.8.1 村北大河

从普通标题选“首日上午 · 耕地与钓鱼”。西田收工后绕过矮墙西头，沿北巷到河堤。按 E 借竿和抛竿，咬钩后按住升钩、松手降钩，跟住右侧目标带。鼠标左键和横屏控钩键可持续控制。起鱼后再处理渔获，11:00 前可回建国身边按 F 再借。指南保存第一竿，岸石提示反映现场留下的物件与最近结果。

河道沿东西延伸 224 米，钓位附近宽约 43 米。固定的投竿镜头兼顾浮漂与对岸桥村；上午移开旧远山和房顶，回到下午恢复。可编辑河岸、桥船、倒影截面与烘焙命令在[建模源](../像素/wu_village/first_day/fishing/models/build_river.gd)，控钩宽容度、进度得失与收摊时刻在[钓鱼活动](../像素/wu_village/first_day/fishing/fishing.gd)设置。变更编号 `rework-morning-river-fishing`。[行为规范](../openspec/specs/wu-village-morning/spec.md) · [回归入口](08_TESTING_SPEC.md)

Godot 4.7.2 导入与启动通过，检查了 36 个场景、187 项资源。Windows 成品资源上的键鼠路线通过 31 项，Android ARM64 安装包资源上的横屏触控路线通过 38 项，两端各通过 144 项钓鱼检查。原西田 13 项、下午路线 103 项、街口 HUD 21 项和正式村规现场 21 项通过。Android 预览包 versionCode 11，签名与上一版一致。手机触感、持续帧率与新玩家是否能自己学会控钩仍待实测。[成品实拍](audits/wu-village-production/river-reel.jpg)

## 2026-12-09 · Godot 0.8.0 首日上午

在普通 Windows 或 Android 标题选择“首日上午 · 耕地与钓鱼”。按 E 拿旗、试桩或踩实，F 可喊停。西田收场后从矮墙西头绕向北巷，在两户之间的塘岸找建国。拿竿后换站位选芦根或月缝，右侧浅石可抄鞋或放线让鳐转身。横屏上的按钮显示当下能做的动作；指南可看两件农活的结果。10:00 和 11:00 各自有人接手，12:00 停钟供自由回看。重开及离开时清除这次上午的记录。

正式地图的场景装配见[上午根场景](../像素/wu_village/first_day/morning.tscn)，西田和塘岸各自存放可编辑场景、原生美术生成源和测试。键鼠及触控路线均从标题出发，验证真实步行、投竿、释放、交还与旧局返回。[回归命令](08_TESTING_SPEC.md) · [变更规范](../openspec/specs/wu-village-morning/spec.md)。下一轮用首次试玩者实测十五分钟，记录是否看懂窄埂的犁影、塘中横漂和岸上释放位置，以及 Android 真机拇指是否挡漂。

Godot 4.7.2 正式工程导入、35 个场景及 181 个资源检查通过。对普通 Windows 成品回读后键鼠路线 22 项通过，对 ARM64 APK 资源回读后横屏触控路线 29 项通过，原离村流程 103 项通过。APK 使用项目预览签名。随包的 SHA256SUMS.txt 记录 EXE、APK 与 Windows ZIP 的完整校验值。目标设备持续帧率与真人十五分钟节奏尚无实测数据。

## 2026-12-09 · 先做一垄地和一竿鱼

当前优先试玩[西田到塘岸的双段纸测](design/wu-village-workshop/playtest/field-and-fishing.pdf)。从南口开新局，或接回 09:38 村务窗的文字局。先检验玩家从兽头和犁尖的错位辨出转弯，再检验能否根据浮漂、尾叉和钓线改变手法。开场的 30 秒只用新玩家新局计；旧局的 30 元、绑好的蔗和目击关系照原状。主持人用[观察单](design/wu-village-workshop/playtest/host.md#two-jobs)单列亲手、交还和错过。[本轮设计](design/wu-village-workshop/first-day.md)列出决策依据与双端待测项。真人时长及乐趣仍待观察。

## 2026-12-09 · 首日纸测按试玩意见修订

玩家认可邻里的淳朴感，反馈耕田、鸡鸭和狗的异常尺度不足，逛街时也缺一件能立即追踪的事。新版从南口提供西田的可选线索，以翻地巨兽、红布桩和一行蔗苗演示完整任务。另用鸡鸭院、槐树与后山试钓验证不同动词。[新版玩家卡](design/wu-village-workshop/playtest/player-cards.md) · [目标与观察](design/wu-village-workshop/first-day.md)

旧局可从 09:38 的村务窗接续。游客手上仍有 30 元，先前帮大爷绑的蔗仍然立着。阿迅可指西田的路；赶到时若尚早且该趟未收，直接读[界桩卡](design/wu-village-workshop/playtest/player-cards.md#p35)；恰到 10:00 或更晚直接读[田痕卡](design/wu-village-workshop/playtest/player-cards.md#p38)。重测开局的 30 秒可读性，另起干净初态。

## 2026-12-09 · 首日纸测开场

用户选择先试玩纸测。[玩家册](design/wu-village-workshop/playtest/first-day-player.pdf)可以单人点页，也可以由另一人用[主持手卡](design/wu-village-workshop/playtest/host.md)主持。有一局非计时文字试玩：玩家先看院子，在西田主动询问、帮忙绑蔗，随后追问小卖部的厕纸、逛到旅店并看一号空房。接着回到村务窗，与吴主任和阿迅聊起那只慢钟。阿迅正在问西边田埂好不好走，现金仍为 30 元。可从窗口接话，或另起一局做双表计时；本段不作为十五分钟时长或留存证据。

## 2026-12-08 · 先做好首日与前十五分钟

从[首日体验稿](design/wu-village-workshop/first-day.md)开始。用户明确优先第一天；奶奶家作首个院口、午饭挪凳及 D1 慢钟均是待试玩的提议。分别让新玩家直奔院门和绕去买水，从按下进村起计真实时间，观察首次有反馈的动作和第 15 分钟自主去向。

## 2026-12-08 · 村民生活与路线分册

[全村生活设定 v2.2](design/wu-village-workshop/living-village/README.md)接续作者 v2 的编号，含全员人物作息、关系和村落图。用同一个晴天分别跟奶奶、守店门和错过再访，记录人物有没有时间从上一处走来、物件是否只有一份、次日谁有资格提起昨日的事。具体住处、周历和雨天替代均为讨论方案，路线时长与手机体验待实测。

## 2026-12-08 · 作者 GDD v2.0 的细化稿

[GDD v2.1 讨论稿](design/wu-village-workshop/GDD_v2.1-review.md)保留作者的开放式多日生活方向，在 Q01–Q03 补齐操作、接手、归责和隔日反馈；G4 单列鱼塘与开席。先读稿首的三种纸测，再按 Q01 的同初态推演比较帮助、缺席和中退。待用户选择首测方向，后续正式需求与游戏实现分别立项。

## 2026-12-08 · 核心重构策划工作流

从[策划工作台](design/wu-village-workshop/README.md)按问题选角色。基线为 GDD v1.3 与正式村庄 0.7.2，当前阶段在分册中比较生活模拟、多解任务与系统喜剧的纸面方案。可从[湿账页的三个方向](design/wu-village-workshop/events.md)继续推演。人物亲缘、自主作息与记忆持久化待用户选定。工作流改动可用 `git log -1 -- .agents/skills/wu-village-creative-director` 定位。[上游版本、兼容性及试跑](design/wu-village-workshop/audit.md)

## 2026-12-08 · 正式村庄 0.7.2 指南封面与游戏界面

可玩提交 `87f3dbf426f481e2f91630879c2f56f80e49e6c7` 已推送到美术主题分支和 `feat/wu-village-release`，承接祠堂修复 `0a85b23`。变更编号 `redesign-wu-village-field-guide-ui`。在原有项目管理器条目点“运行”，或在编辑器按 F5。启动后可见左侧宋体书名、右侧大黄与小卖部的插画。按 Enter 进村，WASD 移动，E 互动，Tab 查村规，Esc 暂停。

Windows ZIP、Android APK、工程美术源 ZIP 的 SHA-256 依次以 `4da015b7`、`66602ec8`、`fb947760` 开头。完整哈希随包发放。[验收记录](audits/WU_VILLAGE_FIELD_GUIDE_UI.md)含新旧对照、资产来源、打包与复测方法。下一位开发者可从[可编辑封面](../像素/wu_village/ui/field_guide/guide_cover.tscn)或[文书组件](../像素/wu_village/ui/document_panel.gd)调整排版。下一次真人试玩优先看第一次进村能否找到吴主任，以及在手机上能否读清货价、用拇指选中正确的操作。

## 2026-12-08 · 正式村庄 0.7.1 祠堂通行

基线为 `07ffeb5`，沿用正式村庄 OpenSpec 的双向通行要求。祠堂踏步的斜面现在接到室内地面高度。重烘正式导航后仍为相同的 245 个多边形。新增原路出门的真实角色回归，旧版能进不能出，新版通过。

正常 Windows ZIP 解压后可用 `WuVillage.exe` 启动。正式包的图形进程从标题接收 Enter 并以普通移动进出祠堂，入口外的起测站位由复测脚本设置。发布目录 `outputs/0.7.1/` 含截图、Windows ZIP、已验证签名的 Android ARM64 调试包及 `SHA256SUMS.txt`。Android 真机仍待验证。用 `git log -1 -- 像素/wu_village/production/production_map.gd` 定位修复提交。

## 2026-12-08 · 正式村庄 0.7.0

可玩提交为 `5a1413d162d2c93eaafa3772db9e1f1039e81ffb`。Windows ZIP 的 SHA-256 以 `87402b35` 开头，Android APK 为 `d81861d4`，源包为 `91a421a4`。完整校验值与产物同目录，源包中 312 个与仓库同路径的文件已逐字节核对。

`promote-wu-village-production-art` 合并发行线 `e36e2f7` 和全村美术 `0be8a40`。Godot 4.7.2 在 [project.godot](../像素/project.godot) 按 F5，或启动普通 Windows 导出的 `WuVillage.exe`。Enter 入村，WASD 移动，E 互动，Tab 查村规，Esc 暂停。七条村规、末班车、村务和结局继续共用 0.6.0 本地档案格式。六处地标、源文件、渲染检查、包验证与真机待验项汇总在[本次交接](audits/WU_VILLAGE_PRODUCTION.md)。

本次可追溯入口包括[正式规格](../openspec/specs/wu-village-production-world/spec.md)、[归档变更](../openspec/changes/archive/2026-12-08-promote-wu-village-production-art/tasks.md)及[最终性能实测](09_PERFORMANCE_SPEC.md)。普通包与项目入口均实测启动，旧版真实档案与三种结局已回归。Android 真机验收和全村观感评审仍待玩家。

## 2026-12-08 · 《吴家村生存指南》0.6.0 结算与 Windows 发布验收

主题分支 `feat/wu-village-release`，基线 `e3bfc57`。Change ID 为 `prepare-wu-village-windows-release`。三个结局使用真实统计和独立事故页，多个画布已检查。Windows 发布 ZIP 已原生启动，包内主线与重开、九组回归和两种画布均通过。交付包括三个实拍片段、四种场景实时数据和已签名 Android ARM64 调试包。[启动、附件和限制](devhandoff/wu-village-release.md)

下一步仍需 Android 真机与独立街口样板评审。主玩法和美术样板继续在各自入口验证。

## 2026-12-08 · 《吴家村生存指南》0.5.0 村广播与声场

主题分支 `feat/wu-village-audio` 从 `a42f8c8` 继续。Change ID 为 `add-wu-village-audio`。主试玩加入原创昼夜环境、空间脚步与事件音效、独立广播字幕。[启动、试听和验收](devhandoff/wu-village-audio.md) · [素材来路及重建](../tools/audio/README.md)

后续继续街口视觉评审、代表事件录制与双端发布。Android 真机验证补音量、通知或切后台的焦点变化、暂停恢复和持续运行。

## 2026-12-08 · 《吴家村生存指南》0.4.0 村路引导

主题分支 `feat/wu-village-navigation`，从 0.3.0 的 `f75c6d8` 开始。Change ID 为 `add-wu-village-navigation`。[启动和验收](devhandoff/wu-village-navigation.md) · [任务](../openspec/changes/add-wu-village-navigation/tasks.md)

普通入口加入六地标北向地图、朝向和即时事务指引。购票、临时追捕、货箱登记、夜间入村和靠近目标都会更新地图或目标提示。测试从普通标题进入，校准六处位置，覆盖 720p、1080p、16:10 与 20:9 桌面触控布局。下一阶段留待街口美术评审，以及有设备后的 Android 真机与双端发布验收。

## 2026-12-08 · 《吴家村生存指南》0.3.0 七条村规

| 接手问题 | 当前答案 |
|---|---|
| 分支与变更 | `feat/wu-village-p0-events` 从 `9e1c3e1` 继续。`add-wu-village-p0-events`。[OpenSpec](../openspec/changes/add-wu-village-p0-events/tasks.md) |
| 可玩内容 | 七条村规、九个 P0 事故入口、四星会面和离村／滞留／入村三种结局。本地档案记录发现与设置。 |
| 启动与回归 | Windows 原生包与实机截图见任务输出目录，命令、路线与验证见 [0.3.0 试玩交接](devhandoff/wu-village-p0-events.md)。 |
| 下一步 | Android 真机验收待设备。M4 按 GDD 打磨美术和玩法手感。独立美术工作树继续其现有评审。 |

## 2026-12-08 · 午后街口精修试玩

分支 `feat/wu-village-art-pipeline`，Change ID `establish-wu-village-art-pipeline`，上一轮普通入口修复为 `25b543d`。用户反馈街口仍粗糙、氛围不足后，本轮重做七件可编辑模型，调整服务点、店面朝向、吴姨、槐树、沿街路肩、宣传栏、肩后构图和日照。Godot 项目管理器选「吴家村生存指南」点「运行」，编辑器内按 F5。打开标题便能看见侧坐的大黄，按 Enter 后从服务点出发。

先对照[上次和本次同站位实拍](audits/WU_VILLAGE_STREET_REVIEW.md)。八张 1600×900 原始游戏截图及机位 JSON 在本次交付目录 `outputs/after/`。对照图使用 `05-lane`，大黄近景使用 `06-dog`。独立源文件、角色动作、材质和可重建命令见[资产清单](design/wu-village-v1.3/street-assets.md)。街口导航重新烘焙为 231 个多边形。纯规则 104 项、原入口 90 项、村中生活 79 项、模拟触控 13 项、角色 47 项、材质 22 个表面均通过。街口正常路线无画面检查 28 项，带截图走完标题、首次移动、交报、购票、离村、重开共 36 项。桌面 HUD 19 项、触控 HUD 34 项通过。图形采样见[性能分册](09_PERFORMANCE_SPEC.md)。

试玩时重点观察店面与大黄的第一眼可读性，以及从窗边朝巷内转镜时的远近关系。全村推广等候用户认可本轮实拍。Android 持续触控、发热与帧时间等候真机。

本轮可玩提交为 `c0327410f7f55549a2a253de909e2565d236f10e`，交付目录名为 `wu-village-atmosphere`。直接运行 `outputs/release/Windows/WuVillageStreet.exe`。Windows ZIP、Android ARM64 APK 和美术源 ZIP 的 SHA-256 分别以 `a9013f21`、`390f3862`、`96bf7104` 开头。完整校验在 `outputs/release/SHA256SUMS.txt`。Windows 原生 EXE 从新解压目录启动后已通过 Enter、W 和三帧截图复核。Windows 内嵌 PCK 与 Android 包内资源分别回读，核实 8 个模型、3 张印刷和矿物纹理、231 个导航多边形，并分别通过 28 项路线、47 项角色、22 个材质表面。源 ZIP 共 109 项，已逐项重新打开核对。

本地严格工程、仓库及全部 OpenSpec 验证已通过。Git 读回远端主题分支并核对了可玩提交，GitHub 的 Actions 与提交状态 API 当次查询均返回 404，远端 CI 结论待核。

## 2026-12-08 · 首个街口视觉切片

分支 `feat/wu-village-art-pipeline`，Change ID `establish-wu-village-art-pipeline`。审阅起点 `e38a913`，已将村中生活 0.2.0（`9e1c3e1`）合入 `5bc95c3`。Windows Street 在原工程或独立包可玩，项目级美术主控已接入。在 Godot 项目管理器选「吴家村生存指南」并点「运行」，或在编辑器按 F5，默认进入[新版街口](../像素/wu_village/art_review/street.tscn)。标题背景可见小卖部和大黄。对照原美术时打开 [village.tscn](../像素/wu_village/world/village.tscn) 按 F6。Windows Street／Android Street 导出街口，普通 Windows／Android 预设导出原村庄。

可玩里程碑提交 `d76b4a2f85bd02932025972d6019cdb8db3ab4a9`。后续测试收尾只让固定帧率截图进程在退出前等候音频线程回收，1600×900 实拍回归在 10 秒内通过且输出干净。

入口修复前，普通运行被回归定位到原村庄；修复后在 Godot 4.7.2 的项目管理器选同一工程并实际点击「运行」，标题出现蓝棚小卖部、槐树和大黄。按 Enter 后显示新版游客、头像、圆形小地图和 30 元初始现金。默认入口的送报路线 28 项通过，村中生活在新版与经典包各通过 79 项。另从四个预设实际导出资源包核对场景和模型。

先读[六维审查与前后图](audits/WU_VILLAGE_STREET_REVIEW.md)，再从[源资产清单](design/wu-village-v1.3/street-assets.md)按 ID 重做。交付目录以 `WuVillageStreet-ArtSources.zip` 保存正式原件，`street-after/`、`street-before/`、`hud/`、`performance/` 保存证据。普通模式规则、送报/追捕、村中生活及触控已回归。Android ARM64 的真机手感、持续性能和街口整体观感仍待验。下一步是玩家评审这个街段，再按 [Change 任务](../openspec/changes/establish-wu-village-art-pipeline/tasks.md)决定后续范围。

交付根下直接运行 `release/Windows/WuVillageStreet.exe`。分发包 `release/WuVillageStreet-Windows-x64.zip` 的 SHA-256 为 `f660dbbee5cac29da6489a22a4c81479228ae2b196539f030e498338fe88b2be`；从全新解压目录按 Enter 已进入游戏。`release/Android/WuVillageStreet-arm64-preview.apk` 使用独立包名 `io.keepingmoving.wuvillage.streetreview`。两包读回均为 WuVillageStreet、8 个模型及 199 个导航多边形。普通 Windows 预设中没有 art_review 资源。各包哈希在 `release/SHA256SUMS.txt`。

实测记录包括 104 项规则、90 项原入口、77 项生活玩法、13 项原触控，街口窗口路线 33 项、角色 47 项、材质 17 个表面、桌面 HUD 各 19 项、模拟触控 HUD 34 项。16 项工程检查器用例和 8 项仓库检查器用例通过。采样、启动和重开时间见[性能分册](09_PERFORMANCE_SPEC.md)。

成品复核分两步。直接运行解压的 EXE，从原生标题按 Enter 进入游戏并截取两帧。发行 EXE 未执行外置测试脚本；从同一 EXE 提取并核对 PCK 原字节后，以官方同版引擎加载最终打包资源，从标题完成送报、复访、购票、结算和再开，28 项通过。`release/windows-final-pck-route.json` 和 `release/windows-native-playing.jpg` 可分别复核。测试收尾提交为 `d8a3cd9`。Git 已核对远端主题分支；当前 Actions API 返回 404，本机未取得服务器 CI 结果。

## 2026-12-08 · 吴家村美术管线审阅

分支 `feat/wu-village-art-pipeline` 从试玩提交 `d57b285` 建立，Change ID 为 `establish-wu-village-art-pipeline`。本轮重新核实原件、基线实机和三项生产工具。[工具审计与实机图](audits/WU_VILLAGE_ART_PIPELINE_AUDIT.md) · [范围与取舍](../openspec/changes/establish-wu-village-art-pipeline/design.md) · [实施计划](superpowers/plans/2026-12-08-establish-wu-village-art-pipeline.md)

在当时的审阅基线，严格启动、65 项规则、90 项入口、10 项触控模拟、98 项窗口路线均通过。本节记录实施前状态；获准后的街口和生活玩法衔接见本页首节。

## 2026-12-08 · 《吴家村生存指南》0.2.0 村中生活

| 接手问题 | 当前答案 |
|---|---|
| 分支与阶段 | `feat/wu-village-first-playable` 从上一可玩提交 `d57b285` 继续。新 Change ID 为 `add-wu-village-local-life`。[变更待办](../openspec/changes/add-wu-village-local-life/tasks.md) |
| 可玩内容 | 小卖部购物、搬货、给大黄加餐、村务零工、欠款补救与 E02。原送报、甘蔗事故及正常离村保留。 |
| 启动与回归 | 见 [0.2.0 试玩交接](devhandoff/wu-village-local-life.md)。编辑器仍固定 Godot 4.7.2。 |
| 下一步 | Android 真机待验。后续实现大黄凝视、其余异常与终局。 |

## 2026-12-08 · 《吴家村生存指南》Windows 首个试玩

| 接手问题 | 当前答案 |
|---|---|
| 分支与起点 | `feat/wu-village-first-playable` 从已核对的 GitHub `main` 完整提交 `5b8e2b301d9e5d6cdf51d3033d0ae62e707776c3` 建立。 |
| 设计来源 | [GDD v1.3](design/wu-village-v1.3/GDD_v1.3.md)与[首个切片评审稿](design/wu-village-v1.3/first-playable-review.md)。 |
| Change ID | `add-wu-village-first-playable`。开始前读[提案](../openspec/changes/add-wu-village-first-playable/proposal.md)及[待办](../openspec/changes/add-wu-village-first-playable/tasks.md)。 |
| 启动与已测 | 固定 Godot `4.7.2.stable.official.ed1daf0bf`，F5 从[工程配置](../像素/project.godot)启动。Windows 原生包、操作步骤、证据和 APK 位于[试玩交接](devhandoff/wu-village-first-playable-preview.md)。 |
| 状态及下一步 | In Progress。Windows 切片已可试玩。Android ARM64 已签名导出，手机多点触控、安全区、后台恢复及全流程仍待真机。Change 保持活动，收齐设备结果后再同步归档。 |

## 工程基线历史

截至 2026-12-02，维护目标为《像素》3D／2.5D 项目的工程基线。工作从[协作规则](../AGENTS.md)进入；只修改当前任务关联的目录。生产入口、控制方式及首个玩法仍待确认。

| 接手问题 | 当前答案 |
|---|---|
| 从哪里打开 | 用固定版本的 Godot 导入 [像素/project.godot](../像素/project.godot)。 |
| 造化 SDK 装到哪一步 | 工程已启用 Zaohua Platform 0.1.0。Godot 4.7.2 已通过编辑器导入和运行时单例检查。浏览器试玩仍需主场景、Web 导出预设及实际构建验证。[模块与版本](04_MODULE_INDEX.md) |
| 哪些已经跑过 | GitHub 干净检出在 Windows 上完成导入、图标加载和严格缺入口检查。工程验证已扩展至 16 项跨平台 Godot 回归，涵盖平台配置、静音和失败路径，另有 8 项仓库链接回归。图形编辑器已在 OpenGL Compatibility 下正常启动退出。真实游戏默认启动仍受缺主场景阻塞。 |
| 哪些有待验收 | 首个可玩流程、画面、相机、输入、音频及目标硬件性能，等待正式设计和场景。 |
| 哪里记录行为 | [正式工程检查规范](../openspec/specs/project-validation/spec.md)。变更 ID 为 `establish-engineering-baseline`，按 ID 从[归档目录](../openspec/changes/archive)查 proposal、design、tasks 和验收增量。 |
| 如何定位提交 | 起点 `4056564`，原始五文件基线 `5c38c5d`。治理基线 `c9e6f26`，退出码修复 `16837e6`，跨平台验收记录 `8e8e219`，工程属性、原则与决策顺序 `901b919`，双框架协作及首次任务复核 `6ffbe4f`，Godot 验证修复 `9f7b9a8`。[首次工程基线的远端验收](https://github.com/KeepingMoving/Game-XiangSu/actions/runs/46852364170) |
| 下一项决策 | 确定目标设备、3D／2.5D 视角及玩家第一次输入后的可见反馈。给出一个可以从初始状态复现的结束／重试条件，再创建第一项玩法变更。 |

根规则及两套开发框架的复核、首次任务五阶段的验收依据和历史流程缺口，都在[初始审计与逐项复核](audits/INITIAL_ARCHITECTURE_AUDIT.md)。后续 C／D 类任务按[项目简报中的协作顺序](00_PROJECT_BRIEF.md)关联设计、提案、计划与测试。[路线图](10_ROADMAP.md)记录阶段验收，[测试分册](08_TESTING_SPEC.md)列出可复制命令。
