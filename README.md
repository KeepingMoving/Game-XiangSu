# 月租300元凶宅合租守则

**蓝色复写纸　·　0.6.0**　　第一人称 3D 体素怪谈　／　普通话配音　／　键鼠与横屏触控

> “试住七晚，半步别跨出这扇门。周日六点五十五验好房，九百块一分不少退你。”

周日早上九点，你要带一份本地住址证明去面试。你有九百零二块四。王桂兰收走三个月押金，低头替你缝好外套的纽扣。

门关上了。你喊她还少一把钥匙。门外有人用你的声音说了一遍。

[下载这个分支的源码 ZIP](https://github.com/KeepingMoving/Game-XiangSu/archive/refs/heads/feat/room404-lease-v5.zip)　·　[进入 404 工程](room404-zaohua)　·　[运行、打包与排错](room404-zaohua/README.md)　·　[制作与声音来源](room404-zaohua/CREDITS.txt)

![贴着招租告示的主菜单，右侧是实时绘制的房间与零四号](doc/audits/room404-story/menu.png)

## 住进 404

1. 下载上面的源码 ZIP 并解压，或在终端执行下面的克隆命令。
2. 用 [Godot 4.7.2 标准版](https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable) 导入 [room404-zaohua/project.godot](room404-zaohua/project.godot)，等首次资源导入结束。
3. 按 **F5**。点绿色钥匙牌 **签约入住** 或继续已有进度。右上角可以先看交房录像，不会改动租约。右下角的 **翻阅旧版租约** 进入 0.5 的规则和存档。

```sh
git clone --depth 1 --single-branch --branch feat/room404-lease-v5 https://github.com/KeepingMoving/Game-XiangSu.git
cd Game-XiangSu
```

仓库里有多个游戏。如果看到吴家村，请切换到 [404 室的项目文件](room404-zaohua/project.godot)。这个分支提供源码和资源，运行游戏无需造化账号、语音密钥或在线服务。

## 第一天晚上

先去圆桌。玻璃下压着《短住交接联》，台历背面有人用铅笔留了话。按 **R** 看该干哪些活。要泡面，得先把电视柜上的面和桌上的暖水瓶都拿到手。东西带不下时，到书桌旁寄存。

听见敲门，转身看猫眼。等对方说完再答。你可以核对他说的楼层、手里的东西和屋里的痕迹。做完杂活，确认门链和用电，再到铁床边睡觉。

![房间里的第一夜](doc/audits/room404-story/room.png)

## 抽屉、手账和家电

靠近物件按 **E**，或点手机右侧的交互键。电视柜下层的木门能打开。点图或点名称都能拿取，书桌则可以分别寄存和取回。四个随身格里，第一格固定放清障工具。墙上的公用电话前四夜贴着维修单，第五夜才恢复通话。

| 电视柜的杂物门 | 装订手账 |
| --- | --- |
| ![三张带小图的拿取卡片](doc/audits/room404-story/drawer.png) | ![手账的租约、随身物和索引](doc/audits/room404-story/book.png) |
| **显像管电视** | **四栋公用电话** |
| ![二台的港剧，屏幕右侧可以换台](doc/audits/room404-story/tv.png) | ![点拨盘上的数字，右侧有退格和拨出](doc/audits/room404-story/phone.png) |
| **床头收音机** | **分路电表** |
| ![业委会广播和收听进度](doc/audits/room404-story/radio.png) | ![三路电闸和当天的留言](doc/audits/room404-story/grid.png) |

## 先听完他怎么说

七晚里有十二次来访。七场主要盘问共二十四轮，门外还有五次邻居或工作人员来访。电视上的通知、收音机里的话和墙上盖的章，有时候互相矛盾。翻手账时，记得把转抄的字和原件放到一起看看。

![猫眼里的第一位访客和右侧回应选项](doc/audits/room404-story/visitor.png)

| 动作 | 电脑 | 手机横屏 |
| --- | --- | --- |
| 移动与环顾 | WASD、鼠标 | 左侧移动、右侧滑动 |
| 拿取、查看、交谈 | E | 交互 |
| 切换四格物品 | 1 至 4 或滚轮 | 点物品格 |
| 使用、清扫、冲泡 | 按住左键 | 按住使用 |
| 翻手账、查杂活 | Tab、R | 手账、杂活 |
| 选择对话 | 数字键、鼠标或方向键与回车 | 点选预览，再点同一行确认 |
| 楼道监控 | 第四夜起电视通电后按 F | 轻点猫眼左上角的监控 |
| 返回、暂停 | Esc | 屏幕内的返回或暂停 |

电脑按 **V** 回听当前盘问。计时不会因为重听而重置。手账里的原件与夹在衣袋里的物品分开保存。游戏含近距离惊吓、敲门和灯光变化。建议保留音效和对白。浏览器首次进入时点击游戏启用声音。

![站在穿衣镜前，镜中的手和物品随玩家变化](doc/audits/room404-story/mirror.png)

## 存档与制作

- 周日清晨可以留在房间整理底单。完成查房后，已解锁的结局可从主菜单 **违约档案 → 退租记录** 回看。六条结局和二十项成就跨周目保留。
- [工程指南](room404-zaohua/README.md)介绍模块、存档、复测和构建。[蓝色复写纸验收记录](doc/audits/ROOM404_STORY.md)含剧透。
- 主角的脸是分面三维网格。可以看[交房近景](doc/audits/room404-story/tenant.png)、[全身站姿](doc/audits/room404-story/full.png)和[侧面近景](doc/audits/room404-story/side.png)，也可以进屋对着穿衣镜转头、换物。住户档案肖像、雨巷与片尾插画用二维美术。有关配音、旧乐谱改编和字体，见[制作与许可](room404-zaohua/CREDITS.txt)。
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
