# 吴家村 v2.4 · 村口晨练实测

2026-12-12 · [add-wu-village-v24-morning](../../openspec/changes/add-wu-village-v24-morning/specs/village-morning/spec.md) · Windows x86_64。A 手摇路线已经接通。玩法与恢复有工程和进程证据。初玩判断仍为 In Progress。

## 入口与取证方法

- Godot 4.7.2 标准版，Compatibility、Jolt、无联网服务依赖。运行[严格检查与十组玩法回归](../08_TESTING_SPEC.md)，再从默认入口导出 [Windows Desktop](../../像素/export_presets.cfg)，运行目录独立于工程。导出包含任务 JSON 和中文字体，排除 tests。检查包内文件与原件哈希。
- 在干净的测试用户目录启动普通 EXE。通过 Windows 消息向该进程发送按键按下、松开、滚轮和点击，截取客户区。使用 W、A、S、D 和 V 走到实物，全程无跳点或调试入口。关闭进程后重新运行，选择继续。两个位置均试过，第一份完成后另开第二份，切回第一份仍已交差。记录是自动化走查，未计入盲玩人数。
- 同一构建主线为数猫、敲碗、选择手摇、摸签、扶正、摇三次、插楔、选择汤、取消后重新确认。另测两种先后顺序。脚本测试用固定时钟和指定站位覆盖 16 句、六种次序、越界、错误路径与写入故障。头部标题、便签和回答在 1280×720、1680×720 和 1920×1080 的窗口抽查，未见回答被截断。
- 交付目录内的《验收索引》可点开现场 PNG、MP4 与日志。下表为文件名去掉扩展名。主线截图取自导出进程。另两条路线和宽屏图取自同日镜头修复前的包，机位对照标注在索引中。截图证明可见状态，拒绝条件和时序另看测试与录屏。

| 场景 | 观察或回归结论 | 自动用例及证据名 |
|---|---|---|
| A01 | 新档从广场直接走到吴大爷面前，转身可见老槐树。班车在身后，近门可看见橘猫。 | [test_landscape](../../像素/wu_village/world/tests/test_landscape.gd) · start near talk tree |
| A02 | 选中物有金色三角，跨距、隔墙、失焦拒绝残留输入。补测靠右柱朝摇轮的镜头。 | [test_street](../../像素/wu_village/world/tests/test_street.gd) · near crank |
| A03 | 伸手接与扶门不同，门口三种应对触发各自反馈。猫叫先于落卷。 | [test_morning_loop](../../像素/wu_village/world/tests/test_morning_loop.gd) · count backReply |
| A04 | 可以绕过邀约或稍后再来。答应后才挂任务条。 | [test_quest](../../像素/wu_village/morning/tests/test_quest.gd) · job labor-bypass |
| A05 | 五轮共 16 个原句和替代说法，连点不穿透。三种画幅显示四行选项。 | [test_encounter](../../像素/wu_village/morning/tests/test_encounter.gd) · talk wide 1080p |
| A06 | 先领或后领，签与单把铁锹重进后保留。Q 不施放。 | [test_store](../../像素/wu_village/morning/tests/test_store.gd) · tree-early claim backClaim |
| A07 | 搬卷在先，落楔后再答应，只须补领红袋。六种顺序由纯规则穷举。 | [test_quest](../../像素/wu_village/morning/tests/test_quest.gd) · labor-parked labor-ask labor-needBag labor-ready labor-paid |
| A08 | 三吨卷分段移动，货车磅单、右侧出水及进度不变用场景输入测试。 | [test_morning_loop](../../像素/wu_village/world/tests/test_morning_loop.gd) · align one two rolled |
| A09 | 入圈等稳一秒再按 E。过早、移出重返、无楔、重复落楔均有断言。 | [test_coil](../../像素/wu_village/morning/tests/test_coil.gd) · wedge afterWedge |
| A10 | 人挡轨道提示持续至让开，绳回上档。猫和文字提示分 15 秒、20 秒。 | [test_morning_loop](../../像素/wu_village/world/tests/test_morning_loop.gd) · labor-other |
| A11 | 记得数猫，换档改问重量。四种回忆与豆腐脑回答另见录屏。 | [test_quest](../../像素/wu_village/morning/tests/test_quest.gd) · remember pudding weight |
| A12 | 取消预览，重选并确认。基础奖励和人情分列，重访不重发。 | [test_morning_loop](../../像素/wu_village/world/tests/test_morning_loop.gd) · preview cancel bill standing |
| A13 | 同一进度在回复、摸签、第二档、插楔、收据各退出一次，再从菜单恢复。 | [test_store](../../像素/wu_village/morning/tests/test_store.gd) · backReply backClaim back2 backWedge resumedBill |
| A14 | 仅在隔离目录注入写入失败、损坏和未知版本。保留现场、恢复备份或拒绝覆盖。 | [test_store](../../像素/wu_village/morning/tests/test_store.gd) |
| A15 | 点击第二位置新游戏，改问重量，切回原档仍已交差。 | [test_morning_loop](../../像素/wu_village/world/tests/test_morning_loop.gd) · secondRun secondTalk twoSlots oldSlot |

## 复现和修复

1. 主场景复现左摇计数停在 0、先干后接缺少红条、重玩班车不发车和回复恢复时猫回门。补主场景断言。到档重新呈现已保存计数，按应允前后状态发红条，按档恢复猫与发车。
2. 站在轨道上，阻挡提示 2.8 秒消失，仍提示空摇。记录位置并等 218 个物理步，原测试失败。现在挡轨时持续让路提示，让开仅完成当前一档。Esc 后班车仍走的用例也先失败，现暂停班车与门。菜单键不穿透现场。
3. 在 (11.05, 0, 6.60) 对准左把手，右门柱距相机水平投影仅 0.453 米，画面被遮住。回归要求净距大于 0.67 米。SpringArm3D 增加球形扫掠，近柱回收。相邻机位仍须关注主角肩膀遮住细小物件。
4. 无声预检退出曾有 WAV 残留。先用 Dummy 回归复现，再避免无声模式创建播放实例。MovieWriter 需混音，外部录制脚本立即退出仍可出现回收告警。对照试验先停音轨并等待 10 帧后无警告。Windows 游戏启动和退出日志另查。

## 画面、声音和主观判断

三个角色保留独立关节，左肩镜头显示大爷、卷、猫与白圈。调整肩距和对白俯角后四行回答上方能看到猫和搪瓷碗。小猫在广场远景偏小，近距离仍有角色局部遮挡。阳光、砖墙与红袋靠色彩和轮廓区分，黄三角标记当前物件。对白、数字与目标的可读性须真人确认。门廊以外的通路有施工边界，猫用短途引导，吴大爷搭手通过手势和对白表现，尚无全村寻路。

另交 156.6 秒开发态录屏，按实际镜头和台词运行，跳过部分赶路与换局菜单。四种交差开场约在 45.2、74.2、103.4、149.1 秒。解码波形与原声匹配，六次猫叫至卷落地分别为 0.5333–0.5334 秒。实际音量与好笑程度待听评。[三轮 1080p 性能记录](../09_PERFORMANCE_SPEC.md)是开发快照，同一采样进程无热重载，不能替代发布包性能或低配机实测。

五人盲玩 **0/5**。待记录首次行动、是否明白要扶什么、首次卡点和能否回忆交差前的对话。手感、美术、难度、音量与幽默感待真人判断。当前仅有手摇，第二种解法的比较保留至 M2。

## 交付校验

交付代码 `075c4c21393d305bcfd929e0edc1b9c5d3ed4af9`。正常 Windows 导出 EXE 的 SHA-256 为 `177e3c720bb68873d176be3df51dad8820df07c27b26823b94723f4e0f26e12e`。包含操作卡与三份许可的 ZIP 为 `984c7bfef939800e556aac2cc65e0876523f99caff21c5c5b14abf4bf4c3d209`。文件逐项解压回读校验通过。
