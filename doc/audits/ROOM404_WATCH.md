# 《月租300元凶宅合租守则》0.4.0 验收记录

2026-12-14，GDD & Tech Spec v4.0。变更 add-room404-game 处于 In Progress，保留真机和发行验收。

## 工程与边界

新版由独立工程 `room404-zaohua/project.godot` 启动。入口 `scenes/MainMenu.tscn` 使用 `scenes/Room404_Main.tscn`，查房时载入 `scenes/Corridor_BossArena.tscn`。旧版入口、吴家村场景和旧存档未替换。资料卡仍叫《凶宅合租守则》，游戏内保留全名。仅在本机构建和校验，未登录上传或推送。

DeviceAdapter 管理平台宽限与安全区，GlobalState 协调值守状态，PowerGridManager 管理三路供电，RuleNotebook 负责资料和存档，AudioManager 混合背景、效果与对白。Zaohua 接收加载和暂停事件。五份表格在 data 下，主场景按信号转交操作、按状态数据绘制。室内、查房和 UI 各自维护节点，动态实例化体素。存档使用 Room404Watch 下的 save.json 和备份，旧版 17 张图鉴不迁移。

## 实施说明

- 前六晚各约 90–106 秒。访客敲门和决断分两段，退出再进不会刷新。六晚内可发现 10 条真相。就寝按门锁和广告、断香、家具与室友异常、当夜供电四项依次核验。
- 原稿床底判定所在行截断，按 T02 与 #07 补齐。V01 至 V03 共用一个档案，V06 和 V08 共用一个，#16 用金色记录背刺，合计 18 个。固定种子 125 在修复前全部正确仍只有两种友军机会，现会保留第三位友好室友。
- 周日查房采用 8 个寻路点、三阶段、邻居帮助、三道封印和 2.5 秒终局清障。撞墙和楼梯间转场采用简短的游戏内演出。被扣光押金可重试查房，背刺则从第一晚重来。长按清除一次性违章会自动停手，避免继续打到正常墙面。
- 四段配乐根据萨蒂与格里格的 1888 年公版乐谱改编，声音库有 50 个音效文件。新增 8 项由 tools/room404/foley_v4.py 合成，原有 22 句普通话只在匹配剧情时使用，新增台词没有录制。关键情报以文字为准。
- 场景按十六色基调和六种情绪布光，保留角色细节色。动态体素采用实时灯光与着色器接触阴影，未实施静态 LightmapGI 烘焙。14 Hz 过载闪烁限定在电表局部，房间使用低频警示。

## 复建与检查

使用 Godot 4.7.2 stable、匹配版本的 Windows x86_64 和 Web 单线程导出模板。在独立工程目录配置 GODOT_BIN 后，从 PowerShell 运行以下命令。大体积导出文件请另选工作目录。

```powershell
& $env:GODOT_BIN --headless --path . --import
& $env:GODOT_BIN --headless --path . res://tests/watch_route.tscn
& $env:GODOT_BIN --headless --path . --fixed-fps 60 res://tests/integration.tscn
& $env:GODOT_BIN --headless --path . --script res://scripts/apartment/test_apartment.gd
& $env:GODOT_BIN --headless --path . --script res://scripts/boss/tests/test_boss.gd
& $env:GODOT_BIN --headless --path . --script res://scripts/ui/tests/test_hud_v4.gd
.\build-web.cmd "$env:GODOT_BIN"
```

Windows 使用 Windows 预设。Web 导出由脚本生成 dist，页面在服务根目录。源码包不包含账号状态、编辑器缓存、导出凭据或本机路径。重建音效用 foley_v4.py，重建值守配乐用 score.py --watch --ffmpeg 指定本机 FFmpeg 文件，字库用 typeface_v4.py 和原项目同版本 Noto Sans SC 生成。压缩包内已附运行时资源。

| 范围 | 本轮结果 |
| --- | --- |
| 自动规则 | 128 组固定种子，键鼠与模拟触控计时各 64 组。768 晚及 1,735 次来访，16 个真假变体、4 张通告、5 类室内表现、3 种家具变形全部出现。按正确选择均能达到 3 人以上，进入第七晚。 |
| 边界 | 18 项档案、两组宽限、重复猫眼、断香 1.5 倍、03:33 核验、饺子、背刺、重试与损坏备份恢复通过。 |
| 实际场景 | 测试主场景射线、交房、翻历、拉闸、暗字、监控、衣柜、触控暗格、收据、查房、重试与胜利。专项测试跑过弱点、邻居、封印、合同和失败。使用可控测试输入与状态，未完成人工连续七晚盲玩。 |
| 本机渲染 | Windows 笔记本 RTX 4060，Compatibility，1280 × 720，关闭垂直同步。每段预热 36 帧后采 120 个 process_frame 间隔。菜单、房间、监控、楼道 P95 分别为 2.17、1.65、1.53、1.54 毫秒。房间最大值 29.88 毫秒。短样本只反映本机引擎帧间隔，不代表显示器呈现、Web 或手机持续帧率。 |
| 双端 | Windows 可执行文件成功启动。造化 Web 预览 12 项离线校验通过，已目视核对新版 18 项图鉴主菜单。两个成品各 358 项资源，逐项校验一致，未打包测试、会话状态和吴家村。 |

## 待办

实体 Android 和 iOS 设备尚未检验横屏安全区、多指输入、后台恢复、语音听感、温升和长时间帧率。本次交付 Windows 与 Web，未生成新 Android 或 iOS 安装包。新访客配音、真实设备测试、完整素材授权与商业发行审核仍待完成。造化工坊未上传。
