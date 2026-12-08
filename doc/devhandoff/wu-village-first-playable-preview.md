# 吴家村首个可玩切片交接

分支为 `feat/wu-village-first-playable`。从 `5b8e2b3` 通用分支起步，Change ID 为 `add-wu-village-first-playable`。Windows 首次试玩已交付，Android 真机验收仍是活动变更的一部分。[交接入口](../11_CODEX_HANDOFF.md) · [OpenSpec](../../openspec/changes/add-wu-village-first-playable/tasks.md)

## 启动

Windows 解压 `WuVillage-Windows-x64.zip`，双击 `WuVillage.exe`。编辑器使用 Godot `4.7.2.stable.official.ed1daf0bf`，在仓库的 [像素/project.godot](../../像素/project.godot) 按 F5。产物与截图保存在任务的本机 `outputs` 目录。

WASD 移动、鼠标转镜、Shift 冲刺、空格跳跃、E 互动、Tab 村规、Esc 暂停。守规路线找吴主任接送报，去蓝棚小卖部交付，回去买票，再到站牌乘车。甘蔗路线主动确认违规后，可被抓、投案，或冲刺跳过田埂矮墙、往西绕到砖房后等搜索结束。收到回执后找吴主任归还道歉，带着真实记录离村。

## 证据

| 检查 | 结果 |
|---|---|
| 严格启动与资源 | `./tools/check_project.ps1` 从真实默认项目入口导入并启动通过。 |
| 规则回归 | 65 项通过。含 30→60→10 元、重复确认、独立欠款、17:40 与降星同帧、18:00 拒绝及 18:30 截止。 |
| 入口回归 | 90 项无界面断言通过。实际操纵角色穿过三处，验证安全点、被抓后继续，冲刺越过田埂后逃脱、两种事故后补救通关、连续五次通过结算界面重开。 |
| Windows 图形实跑 | Compatibility、RTX 4060 Laptop GPU、1600 × 900。98 项含截图检查通过。正常村庄 10,056 帧，p50 6.06 ms、p95 6.28 ms。追逃 3,160 帧，p50 6.06 ms、p95 6.30 ms。数值为该设备的渲染帧间隔，含显示刷新节奏。 |
| Windows 解压包 | 新解压目录启动通过。用原生进程窗口点击进村、按 Tab 打开村规、点击返回、按 Esc 暂停，画面逐步确认。逻辑键与扫描码不一致曾导致 Tab 失效，已补回归并重导出。 |
| 实际画布 | Windows 1280 × 720、1920 × 1080、1440 × 900 的三块顶部状态无交叠。Android 的四种横屏比例在 Windows 上模拟布局，触控中心可命中并在画布内，实际屏幕安全区另验。 |
| Android 预览 | 独立触点、右滑镜头、冲刺、跳跃、面板与恢复的桌面事件模拟共 10 项通过。ARM64 签名 APK 通过 v2/v3 校验，manifest 含 Launcher，最低 API 24、目标 API 36。 |

截图中 `02-village-entrance.png` 是新局服务点机位，`02b-blue-awning.png` 是送报经过小卖部，`03-cane-warning.png` 是确认前警告，`04-cane-chase.png` 是吴大爷追捕和 200 元欠款，`06-departure-after-cane.png` 是补救后乘车的真实结算，`07-escaped-debt-retained.png` 是脱离后仍有欠款。

## 下一步

- Android `NOT RUN`。ADB 当轮没有发现连接设备。真机首次验收使用 `WuVillage-android-arm64-preview.apk`。从干净安装开始，分别完成两条路线，核对系统返回、刘海安全区、左右横屏、同时按下三个触点、后台恢复、连续重开及帧率和发热。
- 手感、追逐难度和母版美术密度交给玩家反馈。当前只实现 GDD 首切片已批准的 A/B/E 区域、甘蔗事件和两种当前终局原因。其余 P0 逐项按[路线表](../design/wu-village-v1.3/first-playable-review.md)推进。
- 碰撞布局更新后，用 `& $env:GODOT_BIN --headless --path ./像素 --script res://wu_village/tests/bake_village_navigation.gd` 重建共享导航，并重跑入口测试。
