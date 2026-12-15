# 凶宅守则

**蓝色复写纸　·　0.7.0**　　第一人称 3D 体素怪谈　／　普通话配音　／　Windows x64

**[下载 Windows 免安装版](https://github.com/KeepingMoving/Game-XiangSu/releases/download/room404-v0.7.0/Room404-0.7.0-Windows-x64.zip)**　·　[版本说明与 SHA-256 校验](https://github.com/KeepingMoving/Game-XiangSu/releases/tag/room404-v0.7.0)

完整解压 ZIP，双击 `Room404.exe`，点绿色钥匙牌 **签约入住**。游戏可以离线运行，无需安装 Godot。旧玩家可直接继续本机租约。

![陈大爷又来敲门了。回来的还是他吗？](doc/audits/room404-story/posters/02-visitor.png)

你住四楼。房屋登记表上，这栋楼一共就四层。

> “小伙子，睡了没？我是楼上老陈。家里有起子吗？”

前天，你把螺丝刀从门底下推了出去。昨天，陈大爷把它还了。今晚，猫眼里又是那张脸。他来借同一把螺丝刀。

**隔着这扇门，你想先问他什么？**

## 月租三百，押金九百

> “试住七晚，半步别跨出这扇门。周日六点五十五验好房，九百块一分不少退你。”

周日早上九点，你要带一份本地住址证明去面试。你有九百零二块四。王桂兰收走三个月押金，低头替你缝好外套的纽扣。

镜中鬼穿睡裤练面试，关二爷欠薪二十年想仲裁，楼上“水箱”半夜盘核桃。人出事还能再招，房东的钱不能出事！

门关上了。你喊她还少一把钥匙。门外有人用你的声音说了一遍。

[下载这个分支的源码 ZIP](https://github.com/KeepingMoving/Game-XiangSu/archive/refs/heads/feat/room404-lease-v5.zip)　·　[进入 404 工程](room404-zaohua)　·　[运行、打包与排错](room404-zaohua/README.md)　·　[制作与声音来源](room404-zaohua/CREDITS.txt)

![《凶宅守则》二台夜宵宣传图](doc/audits/room404-story/posters/01-night-supper.png)

[九张图看玩法与 AI 制作说明](doc/audits/room404-story/README.md)　·　[招租菜单实拍](doc/audits/room404-story/menu.png)　·　[来访铃与时间](doc/audits/room404-story/bell.png)　·　[更多展示图](doc/audits/room404-story/posters)

## 从源码运行

1. 下载上面的源码 ZIP 并解压，或在终端执行下面的克隆命令。
2. 用 [Godot 4.7.2 标准版](https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable) 导入 [room404-zaohua/project.godot](room404-zaohua/project.godot)，等首次资源导入结束。
3. 按 **F5**。等楼道灯亮起，或点一下门牌跳过。绿色钥匙牌用来 **签约入住** 或继续租约。右上角可重看交房录像、调整设置。主菜单左下方有违约档案、租客红黑榜和入住前须知。

```sh
git clone --depth 1 --single-branch --branch feat/room404-lease-v5 https://github.com/KeepingMoving/Game-XiangSu.git
cd Game-XiangSu
```

仓库里有多个游戏。如果看到吴家村，请切换到 [404 室的项目文件](room404-zaohua/project.godot)。这个分支提供源码和资源，运行游戏无需造化账号、语音密钥或在线服务。

## 第一天晚上

圆桌玻璃底下压着一张交接联。台历正面是老黄历，背面有人写过字。今天是十五号，可那行字提到的事，刚刚才在你屋里发生。

隔壁小刘说他送完这沓纸就能转正。楼上陈叔半夜来借东西，说家里漏水。你可以留他在门口等一会儿，也可以说自己没找着。隔几天，同样的敲门声还会再响一次。

![房间里的第一夜](doc/audits/room404-story/room.png)

| 纸背上的字 | 铁床边 |
| --- | --- |
| ![前一位住户的台历背面](doc/audits/room404-story/diary.png) | ![铁床边只留现场与休息动作](doc/audits/room404-story/bed.png) |

## 抽屉、手账和家电

靠近物件按 **E**。木抽屉里的东西可以点图或名称拿取，书桌有三个寄存位。入住时两手空空，清障工具要在柜中发现，余量随租约保存。墙上的电话贴着维修单，第五夜才恢复通话。

| 电视柜的杂物门 | 装订手账 |
| --- | --- |
| ![电视柜内的物件](doc/audits/room404-story/drawer.png) | ![手账的租约、随身物和索引](doc/audits/room404-story/book.png) |
| **显像管电视** | **四栋公用电话** |
| ![二台的港剧，屏幕右侧可以换台](doc/audits/room404-story/tv.png) | ![点拨盘上的数字，右侧有退格和拨出](doc/audits/room404-story/phone.png) |
| **床头收音机** | **分路电表** |
| ![业委会广播和收听进度](doc/audits/room404-story/radio.png) | ![三路电闸和当天的留言](doc/audits/room404-story/grid.png) |

## 先听完他怎么说

七晚里有十二次来访。七场主要盘问共二十四轮，还有五次短访。人和物都记得你上次怎么回答。收据上的缺角、电话另一头的停顿、纸背上一行小字，都可能让你多问一句。铃铛一响，有十秒应门。帮忙或谢绝都可以，先把话说完。门外还有人在等时，铁床未必安全。错过的纸条不会自动补进手账。

![猫眼里的第一位访客和右侧回应选项](doc/audits/room404-story/visitor.png)

| 动作 | PC 键鼠 |
| --- | --- |
| 移动与环顾 | WASD、鼠标 |
| 拿取、查看、交谈 | E |
| 切换四格物品 | 1 至 4 或滚轮 |
| 使用、清扫、冲泡 | 按住左键 |
| 翻阅手账与已读纸背 | Tab |
| 选择对话 | 数字键、鼠标或方向键与回车 |
| 楼道监控 | 第四夜起电视通电后按 F |
| 返回、暂停 | Esc |

电脑按 **V** 回听当前盘问。计时不会因为重听而重置。手账里的原件与夹在衣袋里的物品分开保存。游戏含近距离惊吓、敲门和灯光变化。建议保留音效和对白。浏览器首次进入时点击游戏启用声音。

![站在穿衣镜前，镜中的手和物品随玩家变化](doc/audits/room404-story/mirror.png)

## 存档与制作

- 周日清晨可以留在房间整理底单。完成查房后，已解锁的结局可从主菜单 **违约档案 → 退租记录** 回看。六条结局和二十项成就跨周目保留。
- [工程指南](room404-zaohua/README.md)介绍模块、存档、复测和构建。[蓝色复写纸验收记录](doc/audits/ROOM404_STORY.md)含剧透。
- 主角的脸是分面三维网格。可看[近景](doc/audits/room404-story/tenant.png)、[全身站姿](doc/audits/room404-story/full.png)和[侧面近景](doc/audits/room404-story/side.png)。雨巷、房间、六个片尾与三幕尾声由 Godot 实时绘制。档案中另有二维肖像。配音、公版乐谱改编和字体来源见[制作记录](room404-zaohua/CREDITS.txt)。
- [变更记录](CHANGELOG.md)　·　[0.5 监控档案](doc/audits/ROOM404_CCTV.md)　·　[旧租约](doc/audits/ROOM404_LEASE.md)　·　[声音制作](tools/room404/audio/README.md)　·　[0.3 红绿门](doc/audits/ROOM404.md)

---

## 吴家村生存指南

在 Godot 项目管理器选中 **吴家村生存指南**，点击 **运行**，或在编辑器按 **F5**。普通 Windows 和 Android 预设均进入正式村庄 0.7.2。首页是大黄和蓝棚小卖部的插画封面。[新版界面实拍](doc/audits/WU_VILLAGE_FIELD_GUIDE_UI.md)

按 Enter 入村，WASD 移动，鼠标转镜，E 互动。找吴主任接报，去蓝棚下找吴姨交报，回村委买票后在客车站上车。向西到甘蔗地可触发追捕，沿北巷可到祠堂查看登记簿，槐树下的村口鸡也接受切磋。按 Tab 查七条村规，Esc 暂停。[全村实拍和可编辑资产](doc/audits/WU_VILLAGE_PRODUCTION.md)

用 Godot 4.7.2 标准版导入 [项目文件](像素/project.godot)。在 PowerShell 7 中，将 `GODOT_BIN` 指向本机 Godot 可执行文件，从仓库根运行以下命令。

```powershell
& $env:GODOT_BIN --editor --path ./像素
./tools/check_project.ps1
```

单独复核午后样板时打开[街口关卡](像素/wu_village/art_review/street.tscn)按 F6，早期美术留在[历史村庄](像素/wu_village/world/classic_village.tscn)。

- [接手当前工作](doc/11_CODEX_HANDOFF.md)
- [项目设计与工程文档](doc/README.md)
- [开发规则](AGENTS.md) · [变更摘要](CHANGELOG.md) · [初始架构审计](doc/audits/INITIAL_ARCHITECTURE_AUDIT.md)
