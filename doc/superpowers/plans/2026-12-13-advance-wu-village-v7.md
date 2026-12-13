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
