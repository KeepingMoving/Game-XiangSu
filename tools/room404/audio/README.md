# 404 室声音制作与复验

游戏实际入口在 [room404-zaohua](../../../room404-zaohua/project.godot)。本目录只供制作和测试使用。已提交的声音可以直接离线运行。完整操作、回录范围和已知限制见[游戏说明](../../../room404-zaohua/README.md)与[声音验收](../../../doc/audits/ROOM404_AUDIO.md)。

## 应门与破门的实录

用图形界面和正常音频驱动运行，指定已有游戏存档之外的独立目录。命令沿用下方的 Godot 版本与 Python 环境。

```powershell
$record = Join-Path $env:ROOM404_OUTPUT 'night-watch'
& $env:GODOT_BIN --path ./room404-zaohua --windowed --resolution 1152x648 --max-fps 60 res://tests/audio/night_watch.tscn -- $record
python -I -B tools/room404/audio/check_watch.py $record
```

同期在门外声部与游戏音乐声部的增益前后各取一次样，再对照 Master。门外声先还原旧版已有的 3 dB 补偿，以原振幅的 2 倍为目标。音乐为 1.3 倍。点开猫眼、离开和早睡会产生可区分的来访、门内拟音与归档声。检查脚本验证进出顺序、漏采、前后波形、主混音互相关和四倍采样真峰值，输出 night-watch.json 与未经响度归一化的 night-watch.wav。勿将本机录音目录或存档提交到仓库。

完整配乐测试另将戒备升到阈值、藏进柜子以及播放磁带各测一次，要求停乐期间的 404Music 对应片段逐样本静音，退出后恢复且能在 Master 中检出。游戏暂停和音量归零仍分别生效。

## 蓝色复写纸

新入口使用 [carbon.json](carbon.json) 记录 26 个发声角色的年龄感、口音、表演方向、基准键、系统音色、语速、音高和实际台本。年龄感用于指导配音。角色设定以游戏文字为准。同一人物在门内外、电话、磁带和冒名场景共用基础声线，换听音位置时才走设备滤波。无声夜巡只播放敲门和黑板声。

运行时根据 [story_cast.json](../../../room404-zaohua/data/story_cast.json) 绑定 348 条本地录音（含 30 条跨夜复述），最多缓存 24 条。片头和门前的计时沿用录音时长。部分角色的动作和内心描写只显示文字。游戏进程无需外部账号和网络。

- [carbon.py](carbon.py) 是生产工具，只应在有授权的录音任务中主动执行。网络录音和离线母带分离。原始试音及凭据留在工作目录之外的私密环境。交付时核对 [母带清单](carbon_masters.json) 与逐条 SHA-256。
- [carbon_foley.py](carbon_foley.py) 定义新加入的八组声音，包括线穿衣扣、搪瓷杯、压纸、旧磁带与室内门响。它也能从已有底声生成 Ogg 循环。离线核验采用 NumPy、SciPy 和 imageio-ffmpeg。
- [故事混音](../../../room404-zaohua/scripts/story/story_mix.gd) 在设备滤波后补偿电平。门后人声与敲门按 300–2500 Hz 处理。高戒备时停掉环境声源。离开场景卸掉本版效果器，保留三项音量设置。
- 录音测试要求桌面与有效声音驱动。第一轮核对游戏剧情中自然出现的多声部混合，第二轮把所有角色的交付录音通过游戏声部逐个播放。标记只用来选时间窗，通过与否取决于实录 PCM 的相关性、连续性、峰值和静默。第二轮不能代替对每一条路线的情境听评。

在仓库根执行以下复测。先完成 Godot 导入，并指定项目外的输出目录。录音会占用数 GB 空间。每次使用新目录，避免覆盖旧证据。

```powershell
$tools = 'tools/room404/audio'
$session = Join-Path $env:ROOM404_OUTPUT ('work/voice-' + [guid]::NewGuid().ToString('N'))
python -I -B -X utf8 "$tools/check_carbon.py"
python -I -B -X utf8 "$tools/location.py"
python -I -B -X utf8 "$tools/check_score.py"
foreach ($part in 'story','porch','receiver','supper','former','cast0','cast1','cast2','cast3') {
    $run = Join-Path $session $part
    $args404 = @('--path','room404-zaohua','--windowed','--resolution','1152x648','--audio-driver','WASAPI','--max-fps','75',
        'res://tests/audio/mix_story.tscn','--',$run)
    $verify = @()
    if ($part -match '^cast([0-3])$') {
        $slot = $Matches[1]
        $args404 += @('library','part',$slot)
        $verify += @('--library','--part',$slot)
    } elseif ($part -ne 'story') {
        $args404 += $part
        $verify += "--$part"
    }
    & $env:GODOT_BIN @args404
    if ($LASTEXITCODE) { throw "$part capture" }
    $measure = @("$tools/check_story_mix.py",$run,"$run/listen")
    $measure += $verify
    python -I -B -X utf8 @measure
    if ($LASTEXITCODE) { throw "$part measurement" }
}
```

`porch` 从第二夜陈福来借东西录到第四夜的回访。`receiver` 对比门外的小刘与听筒里的小刘，尤其检查“听得见”来自 404Phone。`supper` 记录直接跳过和三十秒到期两种失败。`former` 单独复测第六夜门链。新录音从第一夜选过的「多嘴」和第五夜较新的回答构造履历。先解链，保留主灯与香炉，再从现场回录验证原声、玄关内第三声、三人点名、扣链和四台切换。完整 story 录音也包含这些检查。

浏览器实测需本地安装 Node.js 和 playwright-core。`web_capture.cjs` 的 `--story` 走新版签约、交房、房间和手账，验证 R 不弹出旧单据，Tab 能解除指针锁并打开手账，`check_story_web.py` 对照浏览器终端波形中的十一条对白。启动语音后连续静音不得超过 120 毫秒。按双声道实际采样数判断，离散的 10 毫秒包络只用于比对台词。兼容性测试的默认、`--continuous` 和 `--cctv` 路线只在本机测试服务器返回的页面里指定旧场景，复用相同的 PCK 和 WASM。新版主菜单不再提供切换按钮。`--story` 保持发行入口逐字节不变。浏览器自动化只用临时资料目录和本机 HTTP 服务。

```powershell
node "$tools/web_capture.cjs" "$env:ROOM404_OUTPUT/Web" "$session/browser" $env:CHROMIUM_BIN --story
python -I -B -X utf8 "$tools/test_story_web.py"
python -I -B -X utf8 "$tools/check_story_web.py" "$session/browser"
```

### 音乐与影片

[曲目表](story_score.py)和[音色](score_instruments.py)沿用 [1888 年乐谱转录](../score.py)。新增 13 个游戏循环与 10 个按镜头长度收尾的片段，另有 [10 条环境声](location.py)。二胡与唢呐为合成音色。故事版使用 [房间与交互选曲](../../../room404-zaohua/room404/audio/story_score.gd) 和 [双声部切换](../../../room404-zaohua/room404/audio/score_player.gd)，不读取访客真假。高戒备、藏身和磁带播放时给拟音或人声留出空间。原始母带、试音和采集文件不进版本库。

在前文的环境里运行以下命令，依次验证音乐和七支影片。完整实录需要约五分钟。录制影片会另建临时副本，留足工作盘空间，并让窗口保持可渲染。

```powershell
$music = Join-Path $session 'score'
& $env:GODOT_BIN --path room404-zaohua --windowed --resolution 1152x648 --max-fps 60 --audio-driver WASAPI res://tests/audio/story_score_mix.tscn -- $music
if ($LASTEXITCODE) { throw 'score capture' }
python -I -B -X utf8 "$tools/check_score.py" --take $music --report "$session/mix.json"
if ($LASTEXITCODE) { throw 'score measurement' }
python -I -B -X utf8 tools/room404/render_films.py --work "$session/camera" --destination "$session/prints" --width 2560
if ($LASTEXITCODE) { throw 'render' }
python -I -B -X utf8 tools/room404/check_films.py --movies "$session/prints" --work "$session/camera" --report "$session/films.json"
if ($LASTEXITCODE) { throw 'film measurement' }
```

影片先核对引擎实际写出的帧数，再解码检查长黑场、停帧、时间偏差、对白与主输出。屏幕遮住时可能逻辑时间继续，底片却缺帧。复测时保留失败记录，在新目录重录受影响的卷。故事版七夜、闭眼等待和退单的实测范围见[本次验收](../../../doc/audits/ROOM404_STORY.md)。

## 旧版租约

### 先检查已交付的文件

从仓库根使用 PowerShell 7、[指定版本](../../godot-version.txt)的 Godot 控制台、Python 3.10 以上及 NumPy、SciPy、imageio-ffmpeg。字体检查另用 fontTools。将 `GODOT_BIN` 设为引擎绝对路径，`ROOM404_OUTPUT` 设为项目以外可写目录。下面的检查不请求在线语音服务。

```powershell
$engine = $env:GODOT_BIN
$dst = $env:ROOM404_OUTPUT
$tools = 'tools/room404/audio'
$report = Join-Path $dst 'outputs/report'
New-Item -ItemType Directory -Force -Path $report | Out-Null
python -I -B -X utf8 "$tools/audit.py" --out $report
python -I -B -X utf8 tools/room404/typeface_v5.py
& ./tools/room404/test_lease_diagnostics.ps1
& ./tools/room404/verify_lease.ps1 -Godot $engine -Destination $dst -Graphics
```

[声音契约](../../../room404-zaohua/tests/audio/contracts.gd)验证录音映射、剧情分支、时长、变体轮换、导入和可解码性。无图形回归不会证明扬声器有声音。首次导入时 Godot 会打印电话总机录音 `operator-dv_out_unavailable.wav`。检查器仅对完整的文件扫描和导入进度行辨认这类文件名。真实警告、错误、资源不可用、崩溃、退出码与缺失的完成标记仍会使检查失败。

## 录到真实游戏混音

Windows 需要可用的图形会话和 WASAPI 输出。预先导入后运行，音量自行保持舒适水平。录制器只读游戏输出，遇到无图形模式、Dummy 驱动、丢帧或失败检查会报错。不要同时运行多套有声验收。默认四条路径的顺序为第一晚、关闭敲门的同场对照、远角与设备、快速进猫眼。每秒多路波形约 5 MB，请将输出留在仓库外。

```powershell
$capture = ./tools/room404/audio/capture.ps1 -Godot $engine -Destination $dst
$take = $capture[0]
$capture
python -I -B -X utf8 "$tools/check_mix.py" "$take"
$cases = Get-ChildItem -LiteralPath $take -Directory | Select-Object -ExpandProperty FullName
python -I -B -X utf8 "$tools/inspect_output.py" @cases --out "$report/first.json"
```

另选 `-Scenario handover` 会完整观看十镜，接着拿暖水瓶、听门声和小张三问。它不跳片，也不代替上述静音对照。额外可用 `-Scenario calibration` 把小刘与热线各一条相同干声以固定输入电平送入六个实际声道。此项是设备校准，不能用它证明真实玩法派发了录音。两项均可将各自的场景目录交给 `check_routes.py`。

录音目录使用随机批次名。每条路线包含 `trace.jsonl` 和按总线命名的交错双声道小端 float32。采样率读首行 `hz`。事件 `t` 使用混音帧数，`wall` 记录运行时间。总线在同一段音频锁内挂接，文件操作在锁外。分路在推子以前，请使用 `Master.f32` 试听，勿把分路相加。以下命令只做封装和 16 位量化，采样率按当前设备替换。

```powershell
$rate = (Get-Content "$take/first/trace.jsonl" -Encoding utf8 -TotalCount 1 | ConvertFrom-Json).hz
ffmpeg -f f32le -ar $rate -ac 2 -i "$take/first/Master.f32" -c:a pcm_s16le "$report/first.wav"
```

`-Touch` 使用模拟触控输入，`-Video` 保存带帧时刻的测试画面。可在 `-Scenario` 后传字符串数组。只有首晚依赖签约后第一次拾取的自然来访，其他用例按需要布置天气、站位、夜次和分支。所有测试用例通过同一个实际游戏入口运行。完整盘点的一组独立路线如下。

```powershell
$names = @(
  'first','control','inspection','skip','visit1','visit2','visit3','visit4','visit5','visit6','visit7','visit8',
  'bulletins','hints','exchange','objects','reread','layers','damage','holds','ghosts','sleep','steps',
  'board','items','changes','default_save','mixers','replay','focus','ritual','support','receipts','wet',
  'quick','restore','end1','end2','end3','end4','end5','end6','end1fast','tv_edge','tv','intro','power',
  'liu','stress','phone','callers','movie','week','cycling','radio'
)
$live = ./tools/room404/audio/capture.ps1 -Godot $engine -Destination $dst -Scenario $names -Touch
$all = $names | ForEach-Object { Join-Path $live[0] $_ }
$edges = 'end6','liu','phone','stress','intro','tv','tv_edge','focus','replay','mixers','default_save','radio','board','holds','week','cycling' |
  ForEach-Object { Join-Path $live[0] $_ }
python -I -B -X utf8 "$tools/inspect_output.py" @all --out "$report/mix.json"
python -I -B -X utf8 "$tools/check_routes.py" @edges --out "$report/edges.json"
python -I -B -X utf8 "$tools/match_effects.py" @all --out "$report/foley" --strict
python -I -B -X utf8 "$tools/audit.py" --proof "$report/mix.json" --foley-proof "$report/foley" --require-voices --out $report
```

- `inspect_output.py` 将录音波形在分路中的位置与总输出对齐，包含设备滤波、头尾检查、整句相关度、响度和真峰值。单次被打断或用户静音的台词可以无完整证据。全库验收要求每条可触发录音另有一条完整证据。
- `match_effects.py` 按实际抽取的样本比对起音、分路和总输出。严格模式要求 160 组均有证据，9 个循环均跨过边界。每个变体的解码和轮换另由契约验证。
- `check_routes.py` 只接受上面列出的边界场景。检查取消后原波形是否继续、关闭后的残响、夜巡节奏、静音、电话、电视、磁带和永久续租的无乐窗口。桌面再跑 `holds,replay,tv_edge`，可把两次目录一起传入。快速退出可用 `-Scenario (1..12 | ForEach-Object { 'rapid{0:D2}' -f $_ })`，日志另存于对应的 work 批次。
- 时间窗含独立随机的环境和材质变体，个别边界应对照日志查原波形。发现丢帧、驱动异常或窗口内电脑休眠时，应保留失败记录并重录该场景。记录器不会把失败自动改成通过。
- 选用 `audit.py --kit` 指向提供的制作包解压根目录可按清单逐行关联。选用 `--session` 可验证外部干声的哈希。完整证据包括清单、路由、运行日志和试听，单独的清单不证明实机效果。

## 浏览器包的端到端声音检查

这项测试独立于 Godot 源码测试。使用本机安装的 Chromium 系浏览器及可供 Node 解析的 `playwright-core`，本轮使用 1.66.0。把 `CHROMIUM_BIN` 指向浏览器可执行文件，把 `ROOM404_WEB` 指向包含 index.html 的 Web 导出目录。每次指定一个新输出目录，在 48 kHz 的桌面环境执行。

```powershell
$webTake = Join-Path $dst ('outputs/web-' + [guid]::NewGuid().ToString('N'))
node "$tools/web_capture.cjs" $env:ROOM404_WEB $webTake $env:CHROMIUM_BIN
python -I -B -X utf8 "$tools/check_web.py" $webTake
```

测试通过回环 HTTP 服务加载本地导出目录。启动临时浏览器，将音频上下文挂起，点击签约，短暂让页面内另一个框架获得焦点，恢复后跳过录像。用鼠标和键盘对准暖水瓶、上前、拾取、转身、开猫眼、问第一个问题。浏览器测量程序只连接当前页面输出节点的并行静音分支。它不接触麦克风或其他应用。采集到的是浏览器送往输出端的游戏音频。

加上 `--continuous` 可跳过失焦，在新目录再跑一次。对齐程序分别检查解锁、交房中断与恢复、新闻、普通敲门变体、访客首尾、主角提问和天气回答。每个候选位置独立归一化，避免把前景人声误当成远处电视。120 毫秒以上的意外空白会报错，显式失焦导致的空白还须与被中断语音的前后片段一致。键鼠移动使用默认设置与实际帧时，在低帧率设备可能没有对准物件。请对照录像或画面排查，不能把未触发计为通过。

## 制作资产

| 内容 | 维护入口 | 约束 |
| --- | --- | --- |
| 角色档案 | [cast.json](cast.json) | 一个身份对应一个演员档案。群里由小刘代言。每档有三个基准键和校验值。 |
| 台本和口演 | [takes.json](takes.json) · [record.py](record.py) | `caption` 对应可见原话，`read` 用于发音，`performance` 处理气口和停顿。参考句与气息另标记。 |
| 后期与绑定 | [master.py](master.py) · [masters.json](masters.json) | 保留原有 22 个键，增加独立录音表。所有语音为单声道 32 kHz PCM16。 |
| 门板、设备和生活物件 | [render.py](render.py) · [acoustics.py](acoustics.py) | 分为 doors、equipment、house、apartment、climax 和 gestures。用固定随机种子生成波形，游玩时按材质轮换。 |
| 音乐 | [score_mix.py](score_mix.py) · [乐谱数据](../score.py) | 仅使用[来源说明](../../../room404-zaohua/CREDITS.txt)列出的公版谱选段和项目渲染器。 |

`record.py --session <外部绝对目录>` 默认只核算台本。只有获授权的制作人员显式使用 `--record` 时才提交 MiniMax Speech 2.8 HD，可能产生费用。凭据由本机环境或交互式隐藏输入提供。不要把凭据写在命令行、仓库、试听包或报告里。未使用的试音和制作会话不属于运行时数据。不用重新合成来验证成品。

已有选定源录音和制作台账时，`master.py --session <目录>` 先做只读检查。增加 `--deliver` 会重写正式录音及数据表。经引擎首次导入后可用 `--imports` 校正语音压缩模式并重新导入。重建物件音效用 `render.py all --session <目录>`，缺少角色干声时可单独指定非人声分类。重建音乐用 `score_mix.py --output <独立目录>`。上述制作操作完成后重新检查导入、实际时长与口型。原版工具只能处理原版范围。

## 导出检查

`check_package.py <Windows 可执行文件> <Web PCK> <Android APK> --probe-dir <外部空目录>` 校验容器、导入映射与三端音频摘要，生成带测试入口的独立回读包。原交付文件不会被改写。使用指定引擎和 `--main-pack` 对回读包运行 `res://tests/audio/contracts.tscn` 和 `res://tests/integration.tscn`。回读不能代替启动对应平台的成品、检查实际输出和在目标设备上听评。
