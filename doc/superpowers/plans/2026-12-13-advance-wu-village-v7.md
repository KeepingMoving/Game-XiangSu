# 老槐庄 P1 实施计划

> **For agentic workers:** 使用 superpowers:executing-plans 或 superpowers:subagent-driven-development 分任务实施，打勾以 OpenSpec 为准。

**目标** · 21 位乡亲能自己生活，八场事件可动手、旁观和回访，玩家在原 3D 乡村度过五天。
**架构** · 正式入口组装 Street、Player、日程、物件、场景、款项与 UI，只有确认结果才能存档。复用现有 Godot 体素、票据、音效和角色工具。
**技术** · 固定 Godot 4.7.2，GDScript，Blender 5.1.2，Windows 桌面，OpenSpec 2.2.0。
**规格** · [设计](../specs/2026-12-13-advance-wu-village-v7-design.md) · [验收](../../../openspec/changes/advance-wu-village-v7/specs/village-life/spec.md) · [进度](../../../openspec/changes/advance-wu-village-v7/tasks.md)

## Global Constraints

旧数据和入口可继续用，沿用 V5 同一老槐庄和 56 栋门牌。P1 新模块在 像素/wu_village/life 下，以下相对路径从该目录起算。坐标 X 东 Y 上 Z 南，米秒，人物脚底原点，面朝 -Z，光照用 Compatibility。按 PDF 重建缺表，记录假设。每项先写相关回归或图形检查并观察红灯，最小实现后复测。命令以 PowerShell 7 为准。运行单测用 & $env:GODOT_BIN --headless --fixed-fps 60 --path ./像素 --script res://wu_village/life/tests/test_<名称>.gd，结合退出码及错误日志判断。提交仅限该项文件，检查 diff 与 UID。美术源在 E 的 work 和 outputs，脚本和运行资源进入主题分支。不要用测试数据替代玩家输入或写真实进度。

## Review Focus

- 原地观察和消失重进均无复制 NPC，无自动发奖。
- 失焦、对话、取消长按不遗留输入。
- 站位、门牌与路面不被装饰或树冠遮挡。
- 计分、交接、连续时长和物件身份在临界值正确。
- 五日、读档与错过演出不永久卡关。

### Task 1: 村民与旅客造型

- [ ] 先在 tests/test_people.gd 中验证旅客和 21 人可实例化、姿态和道具变化、角色互不重叠且骨架节点可用。
- [ ] 建立 people/person.gd 和专用资源，tools/bake_life_people.py 位于仓库根的 tools，使用 Blender 批量创建可动的分部模型并导出 GLB，保留 BLEND。旅客、吴大爷、吴婶、吴二叔、吴奶奶、村长和其他乡亲按职业和动作区分。参考 PDF 第 8–14、70–76 页。
- [ ] 公开 Node3D，加载后 new()、add_child 后调用 setup(index: int)，0 为玩家，1–21 是第 70–76 页顺序，每页三人。pose(action: String, velocity: float, delta: float) 每帧刷新。动作 walk、idle、read、wave、fish、cook、sweep、trade、repair、wash、carry、sit、talk、tea、serve、write、play、water、rest、hold、throw。read 坐凳上左手举卷，另手报纸，卷、报纸和身体分开，卷心可放阿柚，卷沿点位交给场景。完全站立后能放下卷和报纸。行走有脚和手臂动作，动作和附属道具随状态切换，不控制世界位置。报告挂点。可新增其他动作。
- [ ] 单独重开 BLEND 和回读 GLB，核对引擎实际镜头、模型数量、轴向、关节与可读性。通过后单独交付。

### Task 2: 村日、账本与档案

- [ ] tests/test_diary.gd 先断言三段、等级边界、事件首次奖励、重复、存读备份、先存后显与异常恢复。
- [ ] domain/diary.gd 实现 new、advance、jump、settle、buy、meet、save 与 load_slot，domain/storage.gd 维护版本、校验和恢复。保留五日记录、不让试吃分污染正式账。以第 6、25–30、89 页为准。
- [ ] 执行单测并记录中断、异版和重复发奖处理。

### Task 3: 村路与自主生活

- [ ] tests/test_population.gd 测 21 人全名、分散起步、有效路线、工作与会面、玩家打断后恢复、五日无奖励及保存一致性。
- [ ] residents/roster.gd 维护职业、原籍、在村落脚点、话题、晨午暮安排和替代行为。residents/paths.gd 从原图、水面和实际障碍提取通路。residents/population.gd 实例化角色、错峰处理决策和服务点预约，按稳定 ID 保存。
- [ ] 同日与五日实走复测。姓名不能当存档 ID，G02/N02 及云鲸各一只。

### Task 4: 原村美术、光照与声画

- [ ] tests/test_set.gd 加载 Blender 场景、角色道具与原图，查可见度、挂点、光影与门前通路。
- [ ] tools/bake_life_set.py 制作原村关键店面、木石、炉灶、田园、院子与细节，景物在 scenery 下。日照、灯光、蒸汽、落叶、水纹、互动反应仅跟随时间和真实状态。
- [ ] 反复检查 Blender、导入资源、游戏画面和 1080p 帧时间，保持旧地图可通行。

### Task 5: 镜头、按键、场景与交互

- [ ] tests/test_controls.gd 验证短长按边界、失焦、遮挡、视角切换、移动和优先级。
- [ ] life.tscn 与 life.gd 组装，controls 处理长短按和摄像机，UI 位于 ui 下。接通村口分部交互、树下签、地图、手账、背包和晚报。首张票开新日或继续，旧票调整选择回归。乡亲对话读本地表。
- [ ] 复测报纸、钢卷与帘子互不误触，日程暂停恢复、旧入口走通。

### Task 6: 送餐、鱼塘和大黄

- [ ] tests/test_delivery.gd、tests/test_fishing.gd 覆盖 手放、碰撞、一次猫接、轨迹、命中顺序、鱼影、稳定钓与拒接。
- [ ] activities/delivery、activities/pond 处理 E13 与 E01，按 9–10、18–21、34、46、88 页。场景按输入和检测器提交事实，接住可改向，塘下甜饵与鱼影联动。
- [ ] 复测先高后低、无猫可交、水流与重复收据。

### Task 7: 村中事件

- [ ] tests/test_stories.gd 检查 E02、E03、E04、E08、E14 事实、连续时间、中断和旁观。
- [ ] activities 下分场实现停车、投影、影子走路、晒龙、端汤和行李。角色行为与物件改变实际场景，条件按第 24、35–37、41、47、88 页，不能通过点菜单结算。
- [ ] 验证 1199/1200 毫米、错包、途中受阻、180 秒转寄、已送行李保留、时间中断重算。

### Task 8: 红薯坑与地形

- [ ] tests/test_crater.gd 验证白名单、掉落限制、E15 唯一件、热件及中间层拒绝、三路线混用。
- [ ] activities/crater 制作真实三维坑、梯、索篮、筐与土层。第 11–12、22、48 页。下坑后可退出并回到最近安全台。
- [ ] 复验实体通路、冷件和原件判定，持续检查误填埋和重复生成。

### Task 9: 小院和五日回访

- [ ] tests/test_visit.gd 验证主动邀请、借物、帮忙、摆件、跨日、每日一次新组合和留座后果。
- [ ] activities/home 等接入 B008 留座开席、首茶、剪报、次日回访，以及签、旧物、助行、购物。优先第 6、23、25–31 页的 P1 玩法。
- [ ] 让没参与、提前交、反悔、已完成后重演的人看到不同结果，演出回调不写奖励。

### Task 10: 成品与交接

- [ ] 随验收补全原村 56 户。tests/test_thresholds.gd 对每户用前进和右拖完成进出，核实闭合侧墙、读档和院顶。Blender 脚本沿用原生成器，单独提供生活入口的开门模型与配套碰撞表，保留旧玩法。
- [ ] 按第 86 页在设置接入 InputMap 改键。测试提示、冲突、失焦、还原与再进。

- [ ] tests/test_life_loop.gd 走正常入口的 P1 五日和八场结果，补自动检查，运行 tools/check_project.ps1、tools/test_morning.ps1、tools/check_repository.ps1、openspec validate --all --strict。
- [ ] 从 Windows 导出包用真实输入走起始、完成、离开、重新进入与再次游玩。交付可玩 EXE、压缩包、实机截图、可编辑资产与记录。复查性能、六维差距、工作区和分支。
- [ ] 更新受影响分册、CHANGELOG 与交接，按路径提交到原主题分支并核对远端和 CI。保留六人盲测、美术手感与非 P1 内容的状态。

### Task 11: 二十一件隔日见闻的近景模型

- 第 70–76 页人物卡的“再见”写成实物与周围的行动。此项仅做精细的可编辑 Blender 造型、可插值的局部动作与 GLB 资产。主线接入相遇条件和具体效果。写入范围仅限 tools/bake_life_keeps.py、可选 tools/life_keeps/、residents/keeps/、tests/test_keeps_models.gd(.uid)；本项不处理正式入口、共享测试注册、存档或 UI，由主线按路径提交。可编辑源放任务 outputs 美术源/keeps，临时文件放 work/keeps。所有产物必须可重建，禁止联网取模型和音乐。
- 21 件独立可调用物件，原点在底面中心，正面 +Z，Y 上。技术接口为 residents/keeps/keeps.gd 脚本 static func make(parent: Node3D, index: int, at: Vector3) -> Node3D，返回已挂在 parent 下、position=at 的节点，外层由游戏随意朝向，提供 pose(seconds: float, active: bool) 方法，局部动态效果随秒数与 active 播放，不可改根位姿。外层无 UI 文字、无碰撞、无 Timer，材质与来客统一，近景细节、生动小动作可辨，阴影由游戏照明投射。保留可调部件并说明挂点。21 项规格如下，采用 v7 古朴、暖色、木石、清爽体素与小型实物的质感。
- 1 填字报纸叠带铅笔和方格，宽 0.55 高约 0.14。2 塘边浮出的蓝色水凳长 1.72 米、高 0.46，坐面两端垂落水花。3 新晒的蓝花折被，顶面有人形凹印，宽 0.99 深 1.39 高 0.20，摆在床上。4 小红木凳 0.48 米高。5 两张印章油纸与小包子，约 0.46 米宽。6 槐花枝缠绕的临时车站牌 2 米高，可挂小字，附朝前的标记点位置。7 飘尾燕子风筝，宽 1.05 米，底为尾尖，空中悬挂。8 白鸽衔半封红印信，宽约 0.64 米。9 开场清嗓的小扩音筒与薄荷糖。10 浮在水上的小木船挂一把汤勺，长约 1.6。11 漆红的台上小戏箱与可动戏偶，宽约 1.2。12 挂桂花的半块木路牌，附挂字位置。13 双杯托和两只豆浆杯。14 格纹竹椅带纸船扶手，高约 1 米。15 深蓝影子占座，上有一张橙色票根，宽约 0.66。16 一汪有小星星的浅水洼，宽 1.15 米，星星发光。17 放大的车票根，月牙冲孔，约 0.50 米。18 摊开的纸箱小客房，能看见纸窗和小枕头。19 歪斜雨字形小粉笔板加几滴斜雨，宽约 0.88，附字位置。20 可随身带的黄铜校铃，高约 0.43。21 村委会传送侧门木框和搪瓷杯挂件，外宽 1.82 高 2.35，避免不可见的外延装饰，留有通行空间。其他物品不超过约 0.75 米，交报告说明每个模型的几何尺寸与摆放方向。
- 以此工作区的独立只读副本或 E 盘新建小工程验证变红、转绿、导入着色和动作，单独实拍至少 3 组，检查顶点色、地面净空、轴向、重开 Blender 导出与哈希。不要对主线工作副本启动游戏或导入，主线在同时调试。只提交报告到当前 SDD 目录 task-11-report.md，主线统一 git add、commit 和 push。

### Task 12: 主角身边的四只动物与三轮车

第 7–10、15–20、31、34、46、58 页，主角周围的生物形态应比小方块更具体。实机检查发现旧 G01 阿柚没有在 P1 做表情，鲸躯和狗低模，叶子由十几条矩形拼接，三轮缺车斗细节。任务交付五套独立的原创建模与姿态脚本，供主线在 P1 正式镜头替换沿用的旧简模，不影响旧项目入口。只编辑 tools/bake_life_friends.py、可选 tools/life_friends/、像素/wu_village/life/companions/ 与 像素/wu_village/life/tests/test_companions.gd(.uid)，其余由主线整合。可以复用 tools/life_visitors/blocks.py 既有建模基础，不能修改。用 Blender 5.1.2 制作可编辑 BLEND 和运行时 GLB，精细体素，细致分段、切面、自然暖色变化，辨认度比块数重要，保留挂点与分件动作。正面、朝向、功能挂点如下，坐标 Godot，Y上，1米每单位。只依赖这五套模型或 Godot 内置功能，不读游戏状态、不加UI、无计分、无物理阻挡、无音乐。每个脚本 extends Node3D，.new() 后 add_child 装入场景即可，根位置旋转缩放由外层设置，动作只动内部节点，不自动 _process。独立检查代码可 load 后调用。
- companions/pomelo.gd G01 阿柚，正面 +Z，下边在地面，宽 1.4–1.65，高 1.47–1.63，厚约 1 米。浅青柠绿外星小猫，有两根圆触角，灵动大眼和笑脸，尖耳，腮帮大，可爱圆润，多角度体素轮廓，有腿尾和肉垫。func move(now: float, holding: bool, snooze: bool) -> void 做呼吸、眨眼、触角、伸爪和鼓腮动作，snooze 闭眼打瞌睡。提供 mouth: Node3D 接物点在局部 (0,0.56,0.52) 附近，真实位于双颊间。不要提供名为 Claw 的节点，主线保留游戏的 Claw 接口。
- companions/lotus.gd G02 笑禾和叶面，正面 +Z。荷叶面真实半径 1.48、高 0.15，缺口、叶脉、露珠、叶缘卷曲，根在地面。青蛙宽约 0.92 高 0.74、鼓腮与捧腹的表情、蹼，作为 root 的直接子节点 var frog: Node3D，初始 position=(0,0.15,0)，玩家可以把这一只移去别处。另有 var pad: Node3D。func laugh() -> void 启动一次半秒的压叶弹跳，func move(now: float, delta: float) -> void 更新，保持 frog.position.x,z 不动，允许动 y，凹下的叶片不能低于地面。外层移动时不被重置。
- companions/whale.gd G04 吨吨。大体和原有 res://wu_village/banquet/cast/cloud_guest.gd 同尺度，朝左侧 -X，看到 +Z 这面要有可爱表情。根点是现有游戏的鲸碗中心。嘴为局部 (1.04,-0.34,-1.30) 处，必须有公开 var mouth: Node3D。碗独立于本模型，不做新碗，可以保留从围兜伸往碗的倾斜短导槽（根到嘴）和系绳，不应有其他主体挤占碗里的空间。保留暗青背、奶色腹、金色装饰、斑点、喉部纹理、鳍、扇形尾、喷泉花和小星点。func move(now: float, resting: bool) -> void 摆尾鳍、眨眼、喷气与放慢。嘴高度不动。
- companions/dog.gd 大黄，体素田园黄狗，头朝 -Z，脚底根，宽 0.5–0.64、高 1.15–1.33，嘴位置 (0,0.68,-0.85) 附近。深浅金黄背毛、白口鼻、眉毛、肉爪、红项圈和铜响片、卷尾、自然动耳和眼神。var head: Node3D 与 var mouth: Node3D，var ears: Array[Node3D]，可绑定甘蔗和小鱼。func move(now: float, speed: float, turn: float, waiting: bool) -> void 负责步态、兴奋耳朵预告下一转向（turn 为 -1..1）、摇尾，等待时歪头。跑动可保持自然悬空但脚底最低不低于-0.02，不要给甘蔗与鱼添加额外副本。
- companions/trike.gd 蓝绿机修铺电三轮，前进方向 -Z，长约 2.65，宽约 1.55，外观 70 年代乡镇运货三轮，座位中心 y=0.81 z=-0.34，车斗可用净宽至少 1.08 米、净深至少 1.04 米、斗底面 y=0.59 z=0.53，车头灯和把手、后视镜、两侧后栏板、后尾灯、轮辋/胎纹/辐条/车轴、工具包、车斗拼木，三只轮胎切地。var wheels: Array[Node3D]，func move(travel_m: float, steer: float, boosted: bool) -> void 接收累计路程与转向（-1..1），驱动车轮和车把。预留车斗空间不要做乘客货物，座位游戏脚本填入。
- 先写失败用例，再在 E:/zRubbish/codex/2026-12-13/wu-village-v7/work/friends 下的独立 Godot 小工程导入、测姿态与标记，GPU 拍至少 3 组真实画面，要看得清五件近景、动作前后和接触情况。不能对主线仓库启动编辑器或游戏。可编辑源、重开后复导并核对 SHA-256，输出在同任务 outputs/美术源/friends 和 outputs/实机截图/friends。主线按路径暂存、提交与运行整合验收，子任务不操作 git add、commit 或推送。交付 task-12-report.md 到当前 SDD 目录，给出方法、证据、模型原点、接触点和实际绑定接口。

### Task 13: 让安静的一天和热闹的一天都有隔日故事

- [x] 第 7、14、17 页。先在 tests/test_still_water.gd 验塘沿取盆、檐下接水、持物读档、B008 帘子与水面、让座、早晨再见的整段交接。共用 R03 测试边界 50% 与 2 秒，离开重试，柳一人跟电影、邀请共用一位。tools/bake_life_teahouse.py 保留可编辑盆、竹帘、接水槽与茶具。场地由 activities/porch/ 独立模块负责。
- [x] 第 3、6 页。第五天路过公厨能主动教新访客，动作改变对方尝试的办法。复用现场物件与飞行规则，不改首通。
- [x] 第 30–31 页。可在吴六哥的三轮停稳时搭客与装货，原物、重量与人数限制、尾流只作用闲置轻物。补足院内几个摆件的可观察作用。保留 P2 跨区边界，原路回程和台账再验。
- [ ] 第 90 页。重新导出 Windows，核对两条首日路线、回访和退出重进，记录实机性能与尚待盲测的项目。

### Task 14: 校门、老水塔和旅行团的十位来客

用户已选 P1 的八场与 21 位乡亲。对照第 36、37、47、50–56、60、68 页，补做现场亲友，保留本作新造型。交付独立的 Blender 角色、可驱动姿势脚本、测试、实际镜头近景报告。另一项主线工作接入门牌、现场对话、行为、同客赴约，不在本任务改这些脚本。工作区仅在 E:/zRubbish/codex/2026-12-12/wu-village-v24/work/Game-XiangSu 主题分支 feat/wu-village-v24，D 盘工作树有用户改动，禁止改动 D。先读此工作区 AGENTS.md。公共环境保存在 E:/zRubbish/codex/2026-12-13/wu-village-v7/work/env7.ps1，使用现有 Blender 5.1.2 与 Godot 4.7.2。临时文件用同任务 work/classmates 目录，验证使用该目录下最小工程或项目独立副本，不在主题分支直接启动游戏，主线也在测试。把运行文件、脚本、UID 与导入记录置于主题工作区，仅限 tools/bake_life_classmates.py、可选 tools/life_classmates/、像素/wu_village/life/classmates/ 和 life/tests/test_classmates.gd 及其 uid。不能修改公用工具与已有文件，可读取并复用 tools/life_visitors/blocks.py、life/visitors/import_paint.gd 等。主线会按路径暂存并提交，不要操作任何仓库的 git 写操作。

- 新建 life/classmates/company.gd，extends Node3D。static func make(parent: Node3D, id: String, at: Vector3) -> Node3D 建一个外层节点，名为稳定 id，metadata "visitor_id"=id，位置由主线管理。未知 id 返回 null。func pose(seconds:float, action:String) -> void 只根据时间与姿态控制内部分件，基于默认值做绝对变换，传入相同时间应得到相同结果。无 _process、碰撞、UI、声音或游戏状态。可识别 idle、work、walk、react、sit 五种，至少待机、专属动作、坐下三者清晰分辨，眨眼或表情和呼吸、走动及个人特征分件。与已有来客相同，模型局部正面 +Z，Y 上，脚底 y=0，模型居中，1 米单位，自带接触影。坐姿仍保持脚底原点，主线外置椅高偏移。手上小件与活物分开关节，支持小缩略图辨识。每人可编辑 BLEND 和细分多色 GLB。所有角色原创体素设计，不照搬现存受保护人物或资产。不接入别的生成工具。
- G07 卷卷，困得想睡觉的成年女大学生，遮阳帽、发卷和手上半开的水瓶，1.44–1.63 米；G08 连轴，背着装着早餐券的旅行包、运动护目镜、印章票的成年男游客，1.44–1.65 米；G09 周末，有生动眼睛的小黄铜铃、绒套、铃舌与小领带，0.65–0.90 米；G33 团子，来自月球的白兔，有一对能调台的兔耳、小耳机和旧青瓦，0.96–1.30 米。
- N01 蒸蒸，原创建模的灶火团长，家用小饭甑生出圆脸小手、屉盖和蒸汽阀，0.83–1.05 米；N03 兜风，黑白卷耳小狗，围巾、布拖鞋，0.58–0.78 米，区别于旧大黄；N04 摊摊，住在半开瓦楞纸箱里的晒太阳奶牛猫，尾巴和耳朵明显，含箱体高 0.62–0.85、宽 0.8–1.0 米；N08 溜圆，0.46–0.58 米的小蛋，带花纹彩帽、表情和小脚，原点在底下方便主线做滚动，和节拍蛋分开。N09 桃雾，扎染印花小旅客，花布头巾、桃花脸颊和会沾粉的脚，0.77–1.03 米；N10 两勺，会举牌的小豆浆壶，盖子上两把勺子，0.84–1.08 米。每款模型在日光、侧面和暖灯下都容易认出。色彩以村中灰瓦、木、靛蓝、搪瓷红和草绿为底，明快局部点缀。
- 先写失败测试。检查 10 位各自身份、朝向、尺寸、载入材质、至少五种姿态、近地接触、互不依赖与相同时刻帧率无关。开 BLEND 复导，核对哈希，保留源文件及来源、模型外廓与脚本用法清单到 E:/zRubbish/codex/2026-12-13/wu-village-v7/outputs/美术源/classmates。用同任务 work 下的隔离验证工程跑测试、拍真实 Godot 对照图，近景图放 outputs/实机截图/classmates。至少两组三视角或相邻动作，检查正脸、眼睛和关键动作没有遮挡，无异物或残留悬空，逐项自查。报告附红绿记录、复导和图像路径、剩余风险。按本目录已有 task-12-report 的风格，输出工作区 .superpowers/sdd/2026-12-13-advance-wu-village-v7/task-14-report.md。
