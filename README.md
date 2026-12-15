# 月租300元凶宅合租守则

**幸福小区 · 四栋 404 室**　|　0.5.0　|　第一人称体素怪谈　|　简体中文 · 单人 · 键鼠 / 横屏触控

> “住满七晚，押金全退。我再给你一千！”
>
> “我保证，屋里就你一个活人。”
>
> —— 房东王大妈

[下载这个分支的源码 ZIP](https://github.com/KeepingMoving/Game-XiangSu/archive/refs/heads/feat/room404-lease-v5.zip)　·　[进入 404 工程](room404-zaohua)　·　[运行、打包与排错](room404-zaohua/README.md)　·　[制作与声音来源](room404-zaohua/CREDITS.txt)

![游戏内第一人称画面。灯下摆着暖水瓶和老黄历，铁架床、旧电视和红木供桌围着圆桌](doc/audits/room404-lease/room.png)

## 办理入住

1. 解压上面的源码包，或在终端运行下面的命令。准备好 [Godot 4.7.2 标准版](https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable)。
2. 在 Godot 项目管理器里选择 **导入**，打开 **`room404-zaohua/project.godot`**。首次导入请等待字体、材质和音频处理完毕。
3. 在编辑器按 **F5**，看到左侧招租启事和右侧立体房间后，选 **签约入住**。交房录像能暂停、跳过，也能回主菜单重看。

```sh
git clone --depth 1 --single-branch --branch feat/room404-lease-v5 https://github.com/KeepingMoving/Game-XiangSu.git
cd Game-XiangSu
```

仓库里有多个游戏。如果看到吴家村，请切换到 [404 室的项目文件](room404-zaohua/project.godot)。这个分支提供源码和资源，运行游戏无需造化账号、语音密钥或在线服务。

## 第一晚，面还没泡好就有人敲门

- **先找点活干。** 按 R 翻杂活单。拿起圆桌上的暖水瓶，去电视柜找桶面。准星对准物件后，按住使用键等进度环走完。夜晚随你手上的事往前走。
- **隔着门问清楚。** 外卖员说刚冒雨跑上四楼。你拉开窗帘了吗？点已问的问题能重读，按 V 能回听。只有第一次问才会多给几秒。电视通电时，监控能看见猫眼没照到的地方。
- **再想想房东说过什么。** 租赁须知、墙上的通知和邻居的口供可能互相矛盾。把屋子收拾妥当，听见闹钟，再自己决定什么时候躺下。

![猫眼里的访客。左上角开监控，右侧可切换盘问、回应或回听](doc/audits/room404-cctv/monitor.png)

**七晚 · 八位访客 · 十八份违约档案 · 二十项原版荣誉 · 六部结局影片 · 六宗监控档案**

点右侧的**回应**，选你打算怎么做。心理戒备反映剩余时间和问话进度，不能替你识破来客。别忘了先看手账。

监控定格取自你最后看到的现场。已解锁的记录可以在**租客红黑榜 → 监控档案**里查到。第七夜开门前退出，重新进入仍在屋里。进入楼道后沿用原有查房重试。

## 操作

| 动作 | 电脑 | 手机横屏 |
| --- | --- | --- |
| 走动、观察 | WASD、鼠标 | 左半屏拖动走路，右侧空白处转向 |
| 交互、使用手中物品 | E、鼠标左键 | 点交互键或右侧的动作键，需要时长按 |
| 四格背包 | 1–4 或滚轮 | 点底部格子 |
| 盘问和回应 | Q 切页，1 / 2 / 3 选一行 | 点页签，再点整行文字 |
| 查看楼道 | F，点监控画面放大 | 点左上角监控，再点画面放大 |
| 回听当前口供 | V | 轻触“回听” |
| 查手账、看杂活 | Tab、R | 点手账或杂活单 |
| 跳跃、暂停或返回 | 空格、Esc | 跳跃键、暂停或界面返回键 |

<details>
<summary>看横屏对话和一次监控中断（含一位访客与结局剧透）</summary>

![模拟横屏触控下的三种回应](doc/audits/room404-cctv/touch.png)

![同一位访客触发的监控定格和无框结算页](doc/audits/room404-cctv/signal.png)

</details>

## 听听门那边

窗帘外的雨声能帮你核对口供。电视二台的《街坊奇事》又到大结局了。墙机一响，拿起听筒听听本人怎么说。随身物品和房间里的动静也会给你线索。

交房、八位访客的盘问、广播、通话和结局都带普通话配音与字幕。保留角色有意的沉默。设置中可以切换“完整对话”和“只听回答”，也能分别调节**对白、音乐、音效**。设备里说的话归对白，门声、铃声和静电归音效。首次打开网页版请点一下游戏画面。

游戏含近距离惊吓、敲门声和灯光变化。手机截图来自桌面触控模拟，实体手机长时间表现仍需验证。详见[声音制作与实际回录验收（含剧透）](doc/audits/ROOM404_AUDIO.md)。

## 工程与版本

- [独立工程说明](room404-zaohua/README.md)包含环境配置、存档位置、构建脚本和回归命令。可本地构建 Windows、WebGL 2 和 Android arm64 调试版。
- [监控档案实测（含六条路线剧透）](doc/audits/ROOM404_CCTV.md)记录实机截帧、按键、读档与音效时序。
- [变更记录](CHANGELOG.md)和[租约版验收记录（含结局剧透）](doc/audits/ROOM404_LEASE.md)列出测试范围和仍需实测的内容。
- [0.3 旧版](像素/room404/main.tscn)保留红绿门玩法。在原项目中打开该场景按 F6。[旧版说明](doc/audits/ROOM404.md)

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
