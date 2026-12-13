# 月租300元凶宅合租守则 · 0.1.0 七夜试玩

2026-12-14。实现提交 `0b49aac`，变更 [add-room404-game](../../openspec/changes/add-room404-game/proposal.md)，验收状态 [In Progress](../../openspec/changes/add-room404-game/tasks.md)。试玩可从办理入住一直走到结算。商用发布仍需目标设备验证及素材复核。

## 开始玩

Windows 解压后运行 Room404.exe。网页版将压缩包根目录交给支持 WebAssembly 的 HTTP(S) 静态服务器，首页是 index.html。首次进入需要加载引擎和编译着色器。Android 为独立调试签名 arm64 试玩包。

用 Godot 4.7.2 打开[现有工程](../../像素/project.godot)，选中 [404 室](../../像素/room404/main.tscn) 按 F6。F5 沿用吴家村。也可从仓库根运行以下命令。

```powershell
& $env:GODOT_BIN --headless --path ./像素 --import
& $env:GODOT_BIN --path ./像素 res://room404/main.tscn
```

左手 WASD，鼠标环顾。靠近后瞄准，用 E 交互，Tab 或右键看守则，空格跳跃，左键清障。触屏横握，左侧按住滑动行走，右侧空白处拖动转向。第一晚先看圆桌老黄历，转身推绿门。房东递来的新通知先看印章。紧急事件时阅读守则仍会计时，暂停、切出窗口或竖屏会停表。

## 规则和工程边界

- [入口](../../像素/room404/main.gd) 持有本局的状态、输入、镜头、房间与视听组件。存档在 `user://room404.json`，独立配置在 `user://room404_options.cfg`。收据、教学和通关标志跨启动保存。局内检查点供本次续租使用。
- [领域规则](../../像素/room404/rules/game.gd) 读取四份 JSON，按晚挂载独立事件。第六晚并发两个非冲突事件，任一要求清障或避险时默认走红门，完成处置后再按蓝章覆盖出口。假章不改变出口。
- [抽池](../../像素/room404/rules/night_deck.gd) 为第 2、4、6 晚补足不同朋友，避免抽签带来必败。相应地，正常过关后低默契背刺只在注入测试中出现，主动误伤友军可触发隐藏结局。未抽到递烟事件时室友在第二回合借烟。查房使用每回合 10 秒、触控 12.5 秒，三轮完成即结算，未强制拖满 90 秒。清障合同需命中 12 次。
- [第一人称角色](../../像素/room404/player.gd) 在固定物理步处理碰撞、跳跃、方向与目标选择。步行中有 0.12 秒离地宽限。手机以中心视锥和距准星射线 0.25 米的目标近似辅助瞄准。倒置时改变实际上方向、重力及相机，至少落上一个浮台。碎块按简化边界反弹，单次精细档 60 块、流畅档 28 块，终局分别为 240、100 块，最长 2.5 秒回收。
- [场景](../../像素/room404/world/room.gd) 以米为单位，房间 8 米见方。程序几何合批，主灯、冷色电视、供桌、双门灯和查房光源随事件变化。采用实时阴影、程序间接光、窗影及接触阴影，未烘焙 LightmapGI。流畅档关闭主灯实时阴影。菜单与结局复用房间切面。猫眼使用两幅用户参考图改绘的静态插画，显示实时计时和字幕。角色台词以文字呈现。
- [界面](../../像素/room404/ui/hud.gd) 负责菜单、纸质守则、正反面黄历、收据、17 项图鉴、设置和安全区。纸张、桌面道具与缩略画使用绘制代码和着色器。音频按局面交叉淡化，位置音效和界面声分池播放。

## 美术和声音来路

- 房间、访客以外的角色、持物和界面均有 GDScript 或着色器源。猫眼两幅 PNG 由用户所附第三张图经图像工具消除旧按钮、旧倒计时，保留砍价邻居并另绘夜巡访客。上架前需复核参考资产授权与平台要求。
- [字库工具](../../tools/room404/typeface.py) 使用 Noto Sans SC 可变字体，来自 Google Fonts 修订 `a85815a42757630ce188fdad368c2dfc444d4773`，保留 OFL。更改文案后运行 `python -B tools/room404/typeface.py`，缺字时使用 `--source` 指向匹配原始文件，根据脚本和数据重新取子集。工具使用 fontTools。
- [配乐渲染](../../tools/room404/score.py) 从 [Erik Satie《第一号裸体舞曲》1888 年谱](https://imslp.org/wiki/Gymnopedie_no._1_%28Satie%2C_Erik_Alfred_Leslie%29) 与 [Edvard Grieg《培尔·金特》第一组曲 1888 年 Peters 版](https://imslp.org/wiki/Peer_Gynt_Suite_No.1_Op.46_%28Grieg%2C_Edvard%29) 第一及第四乐章的主题重新配器。日常 42.99 秒、查房 25.26 秒、结算 16.74 秒。查房用合成双簧哨音及鼓点，结算用芯片音色。没有引入现代录音。运行 `python -B tools/room404/score.py --ffmpeg <可执行文件>` 重建。
- [音效工具](../../tools/room404/foley.py) 输出 28 个 32 kHz 单声道 WAV，含老楼环境、CRT、脚步、衣柜、纸声、印章、敲门与碎块。运行 `python -B tools/room404/foley.py --check` 复验。两个声音工具均需 NumPy 和 SciPy，配乐另需带 libvorbis 的 FFmpeg。[随包说明](../../tools/room404/CREDITS.txt)

## 构建和回归

用 PowerShell 7。将 `$destination` 指向专属任务目录，脚本会建立独立的 work 与 outputs。桌面和 Web 需事先装好固定版本对应的模板。Android 使用本地 SDK、JDK 及同版本 android_debug.apk，保留 work/android 中的调试身份以便覆盖安装。

```powershell
./tools/room404/build.ps1 -Godot $env:GODOT_BIN -Destination $destination
./tools/room404/android.ps1 -Godot $env:GODOT_BIN -Destination $destination -AndroidSdk $sdk -Template $debugTemplate
foreach ($test in 'rules/test_game','ui/test_hud','world/test_showcase','tests/test_route') {
    & $env:GODOT_BIN --headless --fixed-fps 60 --path ./像素 --script "res://room404/$test.gd"
    if ($LASTEXITCODE -ne 0) { throw $test }
}
& $env:GODOT_BIN --path ./像素 --fixed-fps 30 --script res://room404/tests/photos.gd -- $existingScreenshotDirectory
```

构建脚本只复制 404 室的资源目录，套用[专用入口](../../tools/room404/project.godot.in)。吴家村四个预设反向排除 room404。Windows EXE 和 Web PCK 通过 Godot 挂载回读，APK 校验 v2/v3 签名、包名、平台和内容后，用宿主机引擎挂载 APK 里的 assets 执行相同回归。

| 检查范围 | 本次证据 |
|---|---|
| 领域逻辑 | 256 个固定种子、15 个事件、4 条公告、17 张收据、双结局、超时、重试和损坏档案恢复通过。 |
| 实际交互 | 源码及三种成品资源各跑 5 条七夜路线。自动设置部分站位和视角，真实射线、键鼠和触控事件参与判定。实走断电到衣柜、倒置跳台、误伤重试和长按清合同。 |
| 边界 | 复现并修正失焦未停表、紧急事件被黄历遮挡、清掉收款码后击中正常床未处罚。复合夜猫眼补上电价计时。广告已经消失的重复命中不会再扣款。 |
| 桌面 | Windows 独立 EXE 启动成功。图形进程从成品截取 14 张画面。吴家村原入口回归 103 项断言通过。 |
| 浏览器 | 本机 Edge 159、WebGL 2、ANGLE D3D11。1280×720 键鼠与 844×390 触控模拟均能入住、查看守则、转向和推绿门进入第二晚。触屏模拟还做了上下滑动、误拆、结算与续租。 |
| 性能 | RTX 4060 Laptop，1920×1080、Compatibility、关闭垂直同步。成品回读每场景预热 45 帧后采样 240 个过程帧间隔，菜单、电视、合同碎块 P95 分别 2.94、3.52、3.10 毫秒，合同最大 105.46 毫秒。仅一次短样本。 |
| 待验收 | 无头 Edge 冷启动到中文加载页关闭约 17–24 秒。最终触控模拟首次破碎最大间隔 182.2 毫秒，第二次 24.3 毫秒。需继续优化首次着色器编译。没有手机实机、Safari、微信浏览器、持续整局发热、扬声器听感或陌生玩家通关时长结论。 |

复测帧耗可运行 [frame_times.gd](../../像素/room404/tests/frame_times.gd)，使用 `--disable-vsync --resolution 1920x1080`。正式上线前应另外核实用户素材许可、商店签名、分级、隐私和首局可理解性。Web 包没有上传到游戏平台。
