# 吴家村 0.6.0 · 结算与 Windows 发布验收

Change ID 为 `prepare-wu-village-windows-release`。主题分支 `feat/wu-village-release` 从 0.5.0 提交 `e3bfc57dbb4efbb6667f600c3d3dfbcb3c3e682d` 开始。用 `git log -1 -- doc/devhandoff/wu-village-release.md` 核对本次提交。[OpenSpec](../../openspec/changes/prepare-wu-village-windows-release/tasks.md) · [实施计划](../superpowers/plans/2026-12-08-prepare-wu-village-windows-release.md)

## 启动和结算

解压 E 盘任务输出中的 `WuVillage-Windows-x64-v0.6.0.zip` 并双击 `WuVillage.exe`。开发时用固定版本 Godot 4.7.2 打开 [project.godot](../../像素/project.godot)，按 F5。WASD 移动，鼠标转镜，E 互动，Shift 冲刺，Tab 村规，Esc 暂停。

三种结局采用核验离村、留村待办与试用村民证的村务印记。结算以本局结束时的数据显示原因、剩余钱款、时间、善举和事故数。详情列出本局事故及处置状态，详情和结算均可直接重开。较长事故页可用滚轮、拖动或 Page Up／Page Down 查看。[快照格式](../../像素/wu_village/ui/ending_report.gd)

## 实机画面和片段

三种结局与两种滞留原因从主入口复拍。输出目录 `screenshots/1080p` 和 `screenshots/720p` 含离村、滞留、试用村民证和事故详情。

| 文件 | 实际操作 |
|---|---|
| `clips/cane.mp4` | 读甘蔗提示，选择拿蔗，看到欠款、关注升星和追捕，从场边实际跑开。 |
| `clips/shop.mp4` | 接近蓝棚，查看商品，确认买水。余额由 ¥30 变为 ¥29，出现真实收据。 |
| `clips/plaza.mp4` | 在广场申请与鸡切磋，看到地面警示圈，移动至圈外后获得躲避回执。 |

各 MP4 的视频为 1280×720、60 FPS，时长约 13 秒，AAC 双声道 48 kHz。原生音轨随 Godot 录制。用于缩短预录的站位设在保留片段之前。保留片段使用实际游戏操作、镜头和原有规则。三段均完成全文件解码。原始 AVI、裁剪日志和音轨检查在任务工作目录。

## 1080p 实时采样

使用本机 Windows、Compatibility、实际画布 1920×1080。录像模式和性能测量分别运行。指标按相邻渲染帧的单调墙钟间隔计算。只累计被采样场景实际符合条件的区间，追捕及短威压使用重复真实事件减少空档。完整参数和排除区间见发布输出的 `windows-performance.json`。

设备为 Intel Core i9-13900H 与 RTX 4060 Laptop GPU，关闭垂直同步，限帧 120。下表为渲染帧间隔。追捕累计可见且移动中的农人，威压累计真实蓄势与释放。夜间按村庄时钟切至全夜。数据不拆分 CPU 与 GPU 时间。

| 场景 | 有效秒数 | 帧数 | P50（ms） | P95（ms） | P99（ms） | Draw Calls 峰值 |
|---|---:|---:|---:|---:|---:|---:|
| 平常探索 | 30.009 | 3602 | 8.304 | 9.471 | 10.099 | 146 |
| 甘蔗追捕 | 30.004 | 3610 | 8.269 | 9.718 | 11.463 | 121 |
| 广场威压 | 30.090 | 3624 | 8.279 | 9.568 | 11.387 | 126 |
| 夜间探索 | 30.002 | 3601 | 8.323 | 9.540 | 10.497 | 149 |

## 验收与发布包

- 九组玩法及本地档案回归共 641 项通过。结算新增用例覆盖事故重点摘录、待清偿与已清偿、警示被时限打断。1080p 与 720p 图形进程均 127 项通过，包含 Tab 与 E 打开事故、Esc 返回、Page Up／Page Down 滚动。满长度滚动单独用边界用例验证。
- Windows ZIP 从空目录解压，原生 EXE 完成 720p OpenGL 启动。提取同一 EXE 的内嵌包，从主入口走送报、购票、核验离村、事故页与重开，23 项通过。ZIP 的 SHA-256 为 `F15675B3E08D02CE4A6C3B8C9D25E48A77C0EB4F31E9C7B9CFE3B0E1EAAFA2AB`。
- Android 交付 ARM64 调试 APK `Android/WuVillage-Android-arm64-v0.6.0.apk`。核对版本 0.6.0、启动别名 MAIN／LAUNCHER、v2 与 v3 签名。APK 的 SHA-256 为 `C38F63A6A755AE09645C1D62825ED296CC92D2F2183C173CCB48A4F0E8E84715`。


## 后续

Android 真机的可安装性、屏幕安全区、触控、持续性能和完整结局路径继续留待设备。独立午后街口按原评审推进。
