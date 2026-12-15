# 404 室开发与运行指南

[游戏分支首页](https://github.com/KeepingMoving/Game-XiangSu/tree/feat/room404-lease-v5) · [直接打开项目文件](project.godot) · [制作与许可说明](CREDITS.txt)

本目录是《月租300元凶宅合租守则》0.5.0 的完整 Godot 工程。房间、灯光、楼道、访客和结局由游戏实时绘制。源文件已包含五套材质、中文字库、环境声与角色录音。直接游玩无需安装 Python、Node.js 或额外素材包。

## 启动

在 Godot 项目管理器中导入本目录的 `project.godot`，等导入结束，按 **F5**。主场景为 [MainMenu.tscn](scenes/MainMenu.tscn)。启动后能看到“签约入住”和一间剖开的老屋。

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

## 猫眼与监控档案

敲门后靠近门，按 E 或点交互。点右侧“盘问”和“回应”切页，键盘用 Q 切换，1–3 选择。V 回听。电视通电后可点左上角“监控”或按 F 切换楼道画面。剩余时间越少，心理戒备越高。已经问过的问题不会重复加时。

结算时可选“重新入驻”开始新租约，或“离开凶宅”返回主菜单。监控记录在“租客红黑榜”的“监控档案”页，旧照片仍在“违约档案”。第七夜开门前已核验的分机跟随检查点保存，旧版本的查房存档仍然回到楼道。

## 从哪里改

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

先验证引擎版本并导入，再运行十三组回归。带 `-Graphics` 时另开游戏窗口，驱动 1920×1080 键鼠与 844×390 模拟触控。运行期间请让游戏窗口保持可用。无桌面环境可以去掉这个开关。默认每种输入推演 512 个种子，开发时可以传 `-Seeds 16` 做短检查。

每轮的日志、测试存档和图形截图放在输出目录下面的独立 `work/verify-*` 文件夹。测试不会接触正常游玩的存档。正常完成会输出 `Verified  13 suites`。详见[租约回归](../doc/audits/ROOM404_LEASE.md)与[监控档案复验（含剧透）](../doc/audits/ROOM404_CCTV.md)。

## 配音和实际混音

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

- 本地进度文件是 `user://room404_meta.json`。Windows 默认在 `%APPDATA%\Room404Watch`。读取有效的 0.4 旧档时会迁移永久记录及可用的第七晚检查点，保留原始文件。
- 浏览器记录跟随站点、端口及用户资料。请沿用同一地址。不同设备间没有云同步。
- 进入吴家村或看到红绿门时，重新导入本目录下的 `project.godot`。在 404 独立工程内按 F5 启动。
- 若连菜单和交房都没有声音，先核对操作系统当前输出设备、系统静音和这款游戏的应用音量。游戏会尊重系统选择。
- 听不到敲门时检查“音效”。人物、电视剧、广播和电话交谈受“对白”控制。已保存的静音值会保留。若只听得到回答，可在设置里切回“完整对话”。
- 浏览器需要页面激活。切回游戏后，先继续暂停中的游戏。排查音频请用可见窗口和有效的输出驱动。无头回归可验证资源和路由，不能判断听感。
- 反馈问题时请附引擎版本、平台、分辨率、晚数、手持物品和最后几步操作。存档、密钥、签名材料和导出缓存请留在本机。

## 素材

[制作记录](CREDITS.txt)列出普通话语音、四段公版乐谱改编和字体来源。工程附有 [Noto Sans SC](room404/assets/OFL.txt)、[Noto Serif SC](room404/assets/OFL-NotoSerifSC.txt)、[思源宋体简中子集](room404/assets/OFL-Archive.txt) 和 [Godot](room404/assets/Godot-LICENSE.txt) 许可及[依赖声明](room404/assets/Godot-COPYRIGHT.txt)。公开源码用于查看和本地运行。再发行和商业使用前，请分别核对代码、美术、语音与第三方组件的授权。
