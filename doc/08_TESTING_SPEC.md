# 08 · 测试与验证

## 404 室

运行[八组独立回归](audits/ROOM404.md)，覆盖规则、界面、房间、动作、交房、普通话配音、混音和五条七夜路线。Windows、Web、Android 构建均回读成品并运行交房、对白与路线用例。对照字幕试听 22 句，用带声音的引擎录像检查起音和尾字。在浏览器测试手势解锁、静音、单独开启角色声、完整播放和触控跳过。手机实测独立记录。

0.9.0 另从正式入口运行 `res://wu_village/tests/test_market_route.gd`，用键鼠和 `-- --touch-preview` 走无票折返、修路牌、买通票、逛铺和持票遇封堤。区域可达面积用 `first_day/districts/test_district_area.gd` 的地面射线、游客胶囊与连通搜索复验。游客独立行动和跨启动票据分别在 `first_day/visitors/test_visitors.gd`、`profile/test_village_profile.gd` 回归。上述短路径均相对 `res://wu_village/`。成品回读应同时检查引擎日志中的脚本错误。

首日上午用正式标题开局，运行 `res://wu_village/tests/test_morning_route.gd`，分别使用键鼠及 `-- --touch-preview`。路线从村口步行到西田，再穿北巷走到河岸，实际抛竿、持续控钩、开关指南、起鱼和处置渔获。传入 `--shots=<目录>` 可用图形进程保存岸边、控钩、揭晓和记录画面。另运行 `first_day/plow/test_plow.gd` 和 `first_day/fishing/test_fishing.gd`（相对 `res://wu_village/`）覆盖失手、重抛、同站位不同渔获、收摊与回访。普通预设用 `test_production_pack.gd` 从成品回读。

正式首页和全程离村使用 `test_boot_route.gd`，覆盖首焦、按钮可达、档案返回与安全退出。设置调节后须保留原控件焦点。结算的滚动正文、危险确认、横屏触控和正常包入口的操作见[界面验收](audits/WU_VILLAGE_FIELD_GUIDE_UI.md)。

在仓库根使用 PowerShell 7。参数 `-Godot`、环境变量 `GODOT_BIN` 或 PATH 中的 `godot`／`godot4` 可定位编辑器。完整版本须与[固定版本](../tools/godot-version.txt)一致。在 Windows 上优先选发行包的控制台可执行文件。

```powershell
./tools/check_project.ps1 -AllowEmptyProject
./tools/check_project.ps1
./tools/test_project_check.ps1
./tools/check_repository.ps1
./tools/test_repository_check.ps1
npm exec --yes --package=@fission-ai/openspec@2.2.0 -- openspec validate --all --strict
```

## 吴家村玩法与双端输入

0.7.0 的正常入口位于 `res://wu_village/world/village.tscn`。全村巡览允许传入 `-- --shots=<已存在的绝对目录>`，在有图形输出的进程中保存九处正常镜头。事件点回归使用实际玩家走上台阶、进堂并检验会面镜头、警示圈与大黄的可见性。

```powershell
& $env:GODOT_BIN --headless --fixed-fps 60 --path ./像素 --script res://wu_village/tests/test_production_world.gd
& $env:GODOT_BIN --headless --fixed-fps 60 --path ./像素 --script res://wu_village/production/test_event_sites.gd
& $env:GODOT_BIN --headless --fixed-fps 60 --path ./像素 --script res://wu_village/production/test_rural_route.gd
```

```powershell
& $env:GODOT_BIN --headless --path ./像素 --script res://wu_village/tests/run_smoke_tests.gd
& $env:GODOT_BIN --headless --fixed-fps 60 --path ./像素 --script res://wu_village/tests/test_boot_route.gd
& $env:GODOT_BIN --headless --fixed-fps 60 --path ./像素 --script res://wu_village/tests/test_local_life_route.gd
& $env:GODOT_BIN --headless --fixed-fps 60 --path ./像素 --script res://wu_village/tests/test_touch_preview.gd -- --touch-preview
```

这些回归依次覆盖领域规则、原首切片、新版购物与村务、桌面触控模拟。原路线与新路线从配置的主入口走实际碰撞、导航和按钮，触控模拟还通过实际按钮坐标完成一次小卖部购买。[首版证据](devhandoff/wu-village-first-playable-preview.md) · [新版验证记录](devhandoff/wu-village-local-life.md)

0.3 新增事件顺序、入村与档案的回归。两条旧路线与触控预览使用内存档案。新路线默认使用独立临时档案，也可通过 `--profile-path=` 指定测试输出。截屏只在图形模式传入 `--shots=` 时进行。

```powershell
& $env:GODOT_BIN --headless --fixed-fps 60 --path ./像素 --script res://wu_village/tests/test_p0_events_route.gd
& $env:GODOT_BIN --headless --path ./像素 --script res://wu_village/profile/test_village_profile.gd
```

[0.3.0 版本交接与结果](devhandoff/wu-village-p0-events.md)

0.4 的导航路线可独立运行。它验证从标题进村、六地标映射、面向提示、货箱、购票、离村和重开后的夜路折返。实际图形窗口可为各比例传入不同截图目录。

```powershell
& $env:GODOT_BIN --headless --fixed-fps 60 --path ./像素 --script res://wu_village/tests/test_navigation_route.gd
```

[0.4.0 画面与测试交接](devhandoff/wu-village-navigation.md)

0.5 新增实际会话字幕回归和需要图形窗口的声音混音回归。无界面模式断言事件时序与状态生命周期。图形窗口测试另从主声道取样，分别核对铃声、冲击、位置脚步与静音时的字幕。

```powershell
& $env:GODOT_BIN --headless --fixed-fps 60 --path ./像素 --script res://wu_village/tests/test_sound_route.gd
& $env:GODOT_BIN --path ./像素 --script res://wu_village/tests/test_sound_mix.gd
```

可给混音回归传入 `--audio-shots=` 指定已有的输出目录。[0.5.0 混音验收](devhandoff/wu-village-audio.md)

0.6 的结算回归覆盖三种结局、两种失败原因、已清偿记录、事故页和重开。录制与实时性能采样分开执行。

```powershell
& $env:GODOT_BIN --headless --fixed-fps 60 --path ./像素 --script res://wu_village/tests/test_ending_reports.gd
& $env:GODOT_BIN --path ./像素 --resolution 1920x1080 --disable-vsync --max-fps 120 --script res://wu_village/tests/test_release_performance.gd -- --output=E:/zRubbish/codex/2026-12-08/wu-village-release/work/windows-performance.json
```

[发布验收与三段录制](devhandoff/wu-village-release.md)

## 工程检查器

| 命令或方式 | 实际覆盖与判定 |
|---|---|
| 工程检查加 `-AllowEmptyProject` | 运行 headless 导入，加载项目图标和资源，报告场景数。仅零场景且无主入口时输出 `IMPORT PASSED / SMOKE BLOCKED`。 |
| 默认严格检查 | 缺主场景失败。有入口时通过实际工程默认入口运行最多 10 帧，检查子进程退出码和错误日志。两种模式下已有场景但入口缺失均失败。 |
| Godot 夹具回归 | 16 项跨平台用例覆盖两种空工程模式、遗漏入口、有效入口、无效脚本或图标、真实运行期错误和非零退出。另覆盖 stdout 与 stderr、两层用户配置、平台专属入口与图标、`.gdignore`。Linux 增测主进程退出但子进程仍占用输出管道时的时限。 |
| 仓库检查 | 根据 Git 索引检查被忽略却已跟踪的文件及常见私钥／令牌标记；用 PowerShell 内置 Markdown 解析器读取链接节点，按 Git 索引的精确大小写和本地文件逐一核对目标，并检查暂存差异的空白格式。先按路径暂存新增目标，链接中的页内锚点需另行核对。 |
| 仓库夹具回归 | 临时 Git 仓库的 8 项用例覆盖带标题或空格的路径、引用式链接、行内与围栏代码示例、普通断链及仅大小写不同的断链。 |
| OpenSpec | 严格检查规范格式；逐条场景与运行证据的对照由维护者审查。 |
| 编辑器和实机 | 首个可玩切片需用 F5、实际输入与代表设备检验画面、声音、反馈和重试。记录设备、构建、步骤及可复现结果。 |

本阶段采用 Godot 自身解析器与 ResourceLoader、PowerShell 回归夹具和 [GitHub Actions](../.github/workflows/validate.yml)。同一引擎步骤的时限涵盖进程和管道读取，非零退出或 stderr 中的引擎错误会使检查失败。关闭 stderr 的工程在临时目录生成诊断副本并重新导入，源工程的配置和用户覆盖保留原样。大型工程使用此模式时应预留一份源文件和导入缓存的空间。CI 在 Ubuntu 上校验官方引擎压缩包的 SHA-256，执行相同脚本，并要求导入后工作树可复现。工程缺入口的限制单独在日志和[审计](audits/INITIAL_ARCHITECTURE_AUDIT.md)中披露。

项目使用 Godot 的 SceneTree 驱动首个玩法和场景回归。图像、声音及帧时间单独进行实际运行检查。
## 独立街口

正式村庄的 `test_production_world.gd` 默认读生效入口，`-- --baseline` 固定读认可样板，另传 `--shots=<目录>` 输出相同镜头的 PNG 与相机 JSON。完成功能后依次回归 `test_boot_route.gd`、`test_local_life_route.gd`、`production/test_rural_route.gd`。地面重建与逐顶点核对用 `tests/bake_production_apron.gd -- --check`，正式导航重烘用 `tests/bake_village_navigation.gd -- --production`。两个普通预设均经实际资源包回读，命令见[持续集成](../.github/workflows/validate.yml)。

祠堂门口用 `production/test_event_sites.gd` 从室外接近并以普通移动进门，再原路走下台阶。成人高度射线和导航路径只能证明通道连通，不能替代实际角色的双向碰撞检查。

从仓库根执行，当前 Godot 与 CI 均使用固定版本。路线在真实游戏中走到柜台，检查资金只能结算一次、相机下狗脸没有被村务牌挡住，并完成离村和重新游玩。

```powershell
& $env:GODOT_BIN --headless --fixed-fps 60 --path ./像素 --script res://wu_village/tests/test_street_route.gd
& $env:GODOT_BIN --headless --path ./像素 --script res://wu_village/art_review/tests/test_street_materials.gd
& $env:GODOT_BIN --headless --path ./像素 --script res://wu_village/art_review/tests/test_street_actors.gd
& $env:GODOT_BIN --path ./像素 --resolution 1920x1080 --fixed-fps 60 --script res://wu_village/art_review/tests/test_street_hud.gd -- "--world-shot=$env:WU_ART_WORK/hud-desktop.png"
& $env:GODOT_BIN --path ./像素 --resolution 1560x720 --fixed-fps 60 --script res://wu_village/art_review/tests/test_street_hud.gd -- --touch-preview "--world-shot=$env:WU_ART_WORK/hud-touch.png"
```

街口路线从 Godot 实际生效的主场景启动，开局先断言小卖部模型已出现。先建立输出目录，传 `-- --shots=<输出目录>` 在图形进程拍摄可复核的画面；加 `--reference` 则打开原村庄场景，按相同机位拍对照图。真实 PNG 尺寸、逻辑视口、玩家位置、yaw、相机变换、FOV、时间和现金在同一输出下的 cameras.json。连续帧间隔采样另见[性能分册](09_PERFORMANCE_SPEC.md)。

氛围返工保留了原街口、柜台、回望与沿巷四个站位，并补拍标题、首次进村和大黄近景。交报反馈单列一帧。材质检查对八件模型的 22 个表面逐面读取顶点色，并检查店铺不同表面的粗糙度跨度和 Godot 矿物纹理。
