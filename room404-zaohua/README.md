# 404 室开发与运行指南

[游戏分支首页](https://github.com/KeepingMoving/Game-XiangSu/tree/feat/room404-lease-v5) · [直接打开项目文件](project.godot) · [制作与许可说明](CREDITS.txt)

本目录是《凶宅守则》0.7.0《蓝色复写纸》的完整 Godot 工程。房间、三维角色和合约楼道由游戏实时绘制。源文件已包含五套材质、中文字库、环境声与角色录音。直接游玩无需安装 Python、Node.js 或额外素材包。

## 启动

**[下载 Windows x64 免安装版](https://github.com/KeepingMoving/Game-XiangSu/releases/download/room404-v0.7.0/Room404-0.7.0-Windows-x64.zip)**　·　[发布记录与校验值](https://github.com/KeepingMoving/Game-XiangSu/releases/tag/room404-v0.7.0)

解压后双击 `Room404.exe`，从绿色钥匙牌进入。把同一目录的制作说明与许可文件一起保留。本次下载仅含 Windows 版。下面的导入步骤用于编辑和开发。

在 Godot 项目管理器中导入本目录的 `project.godot`，等导入结束，按 **F5**。主场景为 [Story.tscn](scenes/Story.tscn)。门牌亮灯后进入招租菜单。左边是贴在绿板上的招租告示和钥匙牌，右边是有 04 号站在桌旁的公寓剖面。点击绿色钥匙牌签约或继续。右上可看交房录像、调整声音与操作。

下面的命令使用 **PowerShell 7**，工作位置为仓库根目录，也就是本目录的上一级。准备与 [tools/godot-version.txt](../tools/godot-version.txt) 一致的 Godot 4.7.2 标准版。把 `GODOT_BIN` 指向实际的控制台程序，把 `ROOM404_OUTPUT` 设为项目以外的可写目录。路径带空格也可以。

```powershell
$env:GODOT_BIN = (Get-Command godot -CommandType Application).Source
$env:ROOM404_OUTPUT = Join-Path (Split-Path -Parent $PWD.Path) 'room404-build'
New-Item -ItemType Directory -Force -Path $env:ROOM404_OUTPUT | Out-Null
& $env:GODOT_BIN --version
& $env:GODOT_BIN --headless --path ./room404-zaohua --import
& $env:GODOT_BIN --path ./room404-zaohua
```

若系统找不到 `godot` 命令，第一行直接填本机 Godot 可执行文件的绝对路径。只使用编辑器试玩时可以跳过整段命令。

## 蓝色复写纸

按 F5 启动，点门牌或按空格可略过亮灯。菜单的绿色钥匙牌进入默认租约。在 8 米见方的单间里，朝物件按 E，按住左键使用选中物品。Tab 打开手账、证据和旧记录。翻阅台历后，纸背留在手账里。前六夜先送走该见的人。家务可以省，主动婉拒也算道别。楼道里的动静和台历背面的手记值得留意。

铃铛亮起后有 10 秒去应门。打开猫眼后，等对方讲完问题再开始单独的答题计时。电脑按 V 回听，按数字或点选回复。手机先点选再确认。第四夜接入楼道监控，给电视通电后在猫眼按 F 或点左上角。选择后才有禁忌判定。违约画面来自这一局的实际截帧。可从当夜起点重试。 要离开门口去找东西，留意这次来访还剩多少时间。

开抽屉后，物品图和名称都可点。书桌可寄存第二至第四格物品。第一格起初为空，找到的清障工具共有四次用量。袋面来自具体交往，留在门垫上等人拿。第二夜的二台插播持续 30 秒。做完热面还要手持、走近、对准并主动递出，隔桌、空手、隔着面板点电视或只把面泡好均不算交付。第七夜的独立回报不消耗第二碗。

周日清晨在屋里核对材料，再去门边查房。主菜单的“违约档案”可以查扣款和已解锁结局，红黑榜可以查成就。交房录像可提前看，不占用新租约。主菜单、交房近景和穿衣镜使用同一位三维男主。肖像沿用插画，雨巷和片尾在引擎内演出。

| 本版内容 | 维护入口 |
| --- | --- |
| 入口、鼠标与多点触控 | [场景](scenes/Story.tscn) · [场景适配](scripts/story/story_stage.gd) |
| 七夜日程、证物、互助和触发顺序 | [日程](scripts/story/almanac.gd) · [互助](scripts/story/favors.gd) · [访客记忆](scripts/story/door_memories.gd) · [会话](scripts/story/session.gd) |
| 入睡与来访 | [就寝和未完交涉](scripts/story/night_rest.gd) · [破门演出](scripts/story/night_intruder.gd) · [铃铛](scripts/story/story_pages.gd) |
| 柜中道具、二台、纸背 | [有限用量](scripts/story/story_kit.gd) · [二台](scripts/story/supper.gd) · [台历](scripts/ui/calendar_page.gd) |
| 交接联、日记、结局和成就 | [故事资料](data/story_book.json) · [手账](scripts/story/folio.gd) |
| 可调查物件与电话、广播、电视 | [屋内](scripts/story/household.gd) · [设备](scripts/story/receivers.gd) |
| 猫眼与程序化人物 | [台词树](data/story_visits.json) · [判定](scripts/story/visitors.gd) · [道具](scripts/story/visitor_props.gd) · [面部](scripts/story/visitor_heads.gd) |
| 主角、持物与穿衣镜 | [角色](scripts/apartment/tenant_model.gd) · [反射](scripts/apartment/looking_glass.gd) |
| 开场与屋内演出 | [分镜表](scripts/story/prologue.gd) · [特写](scripts/story/inserts.gd) · [房间](scripts/story/house_props.gd) · [镜头](scripts/story/story_camera.gd) |
| 亮灯、影片、配乐 | [门灯](scripts/story/boot/power_on.tscn) · [场景与镜头](scripts/story/cinema) · [选曲](room404/audio/story_score.gd) · [渲染](../tools/room404/render_films.py) |
| 菜单、装订手账与实物控件 | [共用招租告示](scripts/ui/tenancy.gd) · [界面挂载与输入](scripts/story/physical_surfaces.gd) · [纸张](scripts/story/paper_trail.gd) |
| 物品、收音机、电闸、电话与电视 | [随身栏](scripts/story/room_display.gd) · [拿取和寄存](scripts/story/room_findings.gd) · [设备面板](scripts/story/appliance_faces.gd) |
| 界面、盘问和触控预览 | [排印](scripts/story/lettering.gd) · [页面](scripts/story/story_pages.gd) · [交互](scripts/story/story_screen.gd) |
| 查房、三联破契和影片 | [判定](scripts/story/contract.gd) · [三维终审](scripts/story/contract_landing.gd) |
| 新租约进度 | [检查点与恢复](scripts/story/lease_file.gd) |
| 对白与设备声部 | [绑定](scripts/story/voice_sheet.gd) · [校准](scripts/story/story_mix.gd) · [对白索引](data/story_cast.json) |

### 设备和纸张

- 墙机前四夜贴着维修条。第五夜起可以接听、拨号或转值班室，拨盘支持鼠标、触摸、数字键、退格和回车。听完一通才会记进手账。
- 显像管右侧的四个频道键用于换台。节目、来访者和接线时段会随剧情改变。“关闭电视”切断电视电路，“移开视线”只离开面板。
- 调频收音机设有三个预选键，调台时红针随旋钮移动。切台或关机可中断收听。电表的三个闸柄分别控制主灯、电视和电子香炉。
- 进入卧室物件特写时，左边是现场物件，右侧纸条可选操作。手账里点“收据夹”“台历原稿”可以查验纸上记录。

## 旧版租约与共享模块

正式菜单只显示《凶宅守则》的本次租约。0.5 的进度独立保留。开发者可以在编辑器单独运行 [MainMenu.tscn](scenes/MainMenu.tscn)，通过“返回 · 蓝色复写纸”回到当前菜单。以下盘问、档案与结局仅用于 0.5 兼容检查。

敲门后靠近门，按 E 或点交互。点右侧“盘问”和“回应”切页，键盘用 Q 切换，1–3 选择。V 回听。电视通电后可点左上角“监控”或按 F 切换楼道画面。剩余时间越少，心理戒备越高。已经问过的问题不会重复加时。

结算时可选“重新入驻”开始新租约，或“离开凶宅”返回主菜单。监控记录在“租客红黑榜”的“监控档案”页，旧照片仍在“违约档案”。第七夜开门前已核验的分机跟随检查点保存，旧版本的查房存档仍然回到楼道。

### 旧租约模块

| 想调整的内容 | 入口 |
| --- | --- |
| 开场教学、状态切换、第一人称输入 | [GlobalState](autoload/GlobalState.gd) · [入口脚本](scripts/main.gd) |
| 桌面与触控、安全区、移动端读秒 | [DeviceAdapter](autoload/DeviceAdapter.gd) |
| 房间模型、灯光、墙面与镜子 | [房间组合](scripts/apartment/room_builder.gd) · [材质着色器](scripts/apartment/apartment.gdshader) · [镜面](scripts/apartment/looking_glass.gd) |
| 杂活、背包、收音机、电视和电话 | [租约与生活物件](scripts/lease) · [夜间事件](scripts/threat_director.gd) |
| 猫眼问答、监控与角色动作 | [访客台词](data/visitors.json) · [判定](scripts/peephole_dialog.gd) · [问答版面](scripts/ui/interview.gd) · [人物](scripts/ui/visitor_cast.gd) |
| 三行选择和戒备 | [回应](scripts/lease/door_responses.gd) · [选项控件](scripts/ui/door_choice.gd) · [镜片](scripts/ui/peephole.gd) |
| 监控定格和档案 | [六案字典](autoload/EndingDatabase.gd) · [截帧](scripts/ui/hud.gd) · [场景](scenes/ui/EndingScreen.tscn) · [排印与时序](scripts/ui/EndingScreen.gd) · [滤镜](scripts/ui/cctv.gdshader) |
| 供电和睡前检查 | [电闸](autoload/PowerGridManager.gd) · [入睡条件](scripts/bed_sleep_validator.gd) |
| 第七晚、结算与荣誉 | [楼道](scripts/boss) · [结局演出](scripts/finals) · [荣誉记录](scripts/lease/honor_roll.gd) |
| 手账、存档与声音 | [RuleNotebook](autoload/RuleNotebook.gd) · [AudioManager](autoload/AudioManager.gd) · [原始声音文件](room404/audio) |

`room404/` 是本工程内的资源子目录。改七夜规则时，以 `autoload/`、`scripts/`、`data/` 和 `scenes/` 的实际引用为准。仓库另有供旧版使用的 `像素/room404` 和 `tools/room404/build.ps1`。

## 自动检查

```powershell
& ./tools/room404/verify_lease.ps1 -Godot $env:GODOT_BIN -Destination $env:ROOM404_OUTPUT -Graphics
```

先验证引擎版本并导入，再运行二十三组回归。带 `-Graphics` 时另开游戏窗口，驱动 1920×1080 键鼠与 844×390 模拟触控。运行期间请让游戏窗口保持可用。无桌面环境可以去掉这个开关。故事版按固定七夜路线验证，旧租约默认每种输入推演 512 个种子，开发时可以传 `-Seeds 16` 做短检查。

每轮的日志、测试存档和图形截图放在输出目录下面的独立 `work/verify-*` 文件夹。测试不会接触正常游玩的存档。带图形验证会在桌面与手机横屏各跑十二组，共二十四组。装有 Node.js 时一并验证封面的时刻和 Web 加载交接。正常完成会输出 `Verified  23 suites`。详见[新故事验收](../doc/audits/ROOM404_STORY.md)、[租约回归](../doc/audits/ROOM404_LEASE.md)与[监控档案复验（含剧透）](../doc/audits/ROOM404_CCTV.md)。

## 配音和实际混音

故事版独立使用 348 段本地录音，含 30 条曾说过的话的回声，程序装入时绑定，退出场景时释放。[声音制作档案](../tools/room404/audio/carbon.json)包含每位角色的基准录音键及发音方向，[后期记录](../tools/room404/audio/carbon_masters.json)保存母带指纹和响度。游戏安装包只需本地索引和导入文件。复测详见[故事版声音工具](../tools/room404/audio/README.md#蓝色复写纸)。

### 旧版声音

[声音工具与复测方法](../tools/room404/audio/README.md)列出本地音库、调度和回录步骤。[完整验收记录](../doc/audits/ROOM404_AUDIO.md)含剧透。主角与访客在猫眼里按问答顺序接话。设置中的“只听回答”可以省去主角提问。重读不会再次延长倒计时，按 V 或触控“回听”可以再播当前回答。

源文件使用 [演员档案](../tools/room404/audio/cast.json)、[台本](../tools/room404/audio/takes.json)和[母带校验值](../tools/room404/audio/masters.json)。旧 22 个录音键保留在 [dialogue.json](room404/rules/dialogue.json)。新增 223 个键在 [recordings.json](data/recordings.json)，拟音组在 [foley.json](data/foley.json)。实际播放用 Godot 导入的本地资源。签约、重新开局和回听都不会调用语音服务。

## 构建本地试玩版

导出前安装与引擎版本匹配的 Godot 导出模板，并先完成一次项目导入。Windows 和 Web 预设在 [export_presets.cfg](export_presets.cfg) 中。

### Windows x86-64

```powershell
$win = Join-Path $env:ROOM404_OUTPUT 'Windows'
New-Item -ItemType Directory -Force -Path $win | Out-Null
& $env:GODOT_BIN --headless --path ./room404-zaohua --export-release Windows "$win/Room404.exe"
if ($LASTEXITCODE) { throw 'Windows 导出失败' }
Copy-Item ./room404-zaohua/CREDITS.txt, ./room404-zaohua/room404/assets/*.txt -Destination $win
```

资源已内嵌到 `Room404.exe`。保留同目录的制作和字体许可。预设不进行商业代码签名。

### WebGL 2

在 Windows 下运行以下命令。`build-web.cmd` 会检查加载页和造化 SDK 标记，成功后把运行文件放到本目录的 `dist/` 下。最后一行使用 Python 3 提供仅本机可访问的静态服务器，也可以换成已有的 HTTP 服务。

```powershell
& ./room404-zaohua/build-web.cmd $env:GODOT_BIN
if ($LASTEXITCODE) { throw 'Web 导出失败' }
python -m http.server 40409 --bind 127.0.0.1 --directory ./room404-zaohua/dist
```

浏览器打开 `http://127.0.0.1:40409/` 并点一下画面。用 Ctrl+C 停止服务器。Web 版需要 WebGL 2 和 WebAssembly。双击 HTML 打开时，浏览器可能阻止加载资源包。

### Android arm64

使用 Windows、JDK 21、Android SDK 与 Build Tools。把 `JAVA_HOME` 和 `ANDROID_HOME` 分别指向 JDK 与 SDK 根目录，另将 `GODOT_ANDROID_TEMPLATE` 设置成同版本官方 `android_debug.apk` 的完整路径。

```powershell
& ./tools/room404/android.ps1 -Godot $env:GODOT_BIN -Destination $env:ROOM404_OUTPUT -LeaseProject ./room404-zaohua -AndroidSdk $env:ANDROID_HOME -Jdk $env:JAVA_HOME -Template $env:GODOT_ANDROID_TEMPLATE
```

脚本在输出目录中创建独立的调试签名环境，核对包名、签名和入口，生成 `outputs/android/Room404.apk`。保留相同的工作目录才能复用本机调试签名。另一个签名的安装包可能无法覆盖当前版本。替换前先备份存档。桌面模拟触控和 APK 回读无法替代手机实测。

## 存档与排错

- 故事版使用 `user://room404_carbon_v1.json` 和 `.bak`。文件名沿用初版，数据格式为 v2，可读 v1。旧版进行中的二台倒计时按剩余时间和 30 秒的较小值恢复。夜晚起点与安全时的屋内进度分开保存。正在盘问、通话或终审时，继续游戏可能回到此前检查点。回看档案不会替换租约。
- 旧租约进度文件是 `user://room404_meta.json`。Windows 默认在 `%APPDATA%\Room404Watch`。读取有效的 0.4 旧档时会迁移永久记录及可用的第七晚检查点，保留原始文件。
- 浏览器记录跟随站点、端口及用户资料。请沿用同一地址。不同设备间没有云同步。
- 进入吴家村或看到红绿门时，重新导入本目录下的 `project.godot`。在 404 独立工程内按 F5 启动。
- 若连菜单和交房都没有声音，先核对操作系统当前输出设备、系统静音和这款游戏的应用音量。游戏会尊重系统选择。
- 听不到敲门时检查“音效”。人物、电视剧、广播和电话交谈受“对白”控制。已保存的静音值会保留。旧版租约若只听到回答，可在旧版设置里切回“完整对话”。
- 浏览器需要页面激活。切回游戏后，先继续暂停中的游戏。排查音频请用可见窗口和有效的输出驱动。无头回归可验证资源和路由，不能判断听感。
- 反馈问题时请附引擎版本、平台、分辨率、晚数、手持物品和最后几步操作。存档、密钥、签名材料和导出缓存请留在本机。

## 素材

[制作记录](CREDITS.txt)列出普通话语音、四段原有配乐、二十三条按公版乐谱改编的剧情配乐和字体来源。工程附有 [Noto Sans SC](room404/assets/OFL.txt)、[Noto Serif SC](room404/assets/OFL-NotoSerifSC.txt)、[思源宋体简中子集](room404/assets/OFL-Archive.txt) 和 [Godot](room404/assets/Godot-LICENSE.txt) 许可及[依赖声明](room404/assets/Godot-COPYRIGHT.txt)。公开源码用于查看和本地运行。再发行和商业使用前，请分别核对代码、美术、语音与第三方组件的授权。
