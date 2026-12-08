# 吴家村 0.4.0 · 村路引导

Change ID 为 `add-wu-village-navigation`，主题分支 `feat/wu-village-navigation`，基线为 0.3.0 发布提交 `f75c6d800b5be9c663a55670bd52b6fa7e461dc0`。用 `git log -1 -- doc/devhandoff/wu-village-navigation.md` 查看交付提交。[实施计划](../superpowers/plans/2026-12-08-add-wu-village-navigation.md) · [OpenSpec](../../openspec/changes/add-wu-village-navigation/tasks.md)

## 启动与操作

从任务目录 `outputs` 解压 `WuVillage-Windows-x64-v0.4.0.zip` 后双击 `WuVillage.exe`。开发时用固定版本 Godot 4.7.2 打开 [project.godot](../../像素/project.godot)，按 F5。WASD 移动、鼠标转镜、E 互动、Shift 冲刺、Tab 村规与委托、Esc 暂停。

地图北向固定。三角是角色和面对方向，空心菱形是当前事务。左上角箭头给出目的地相对方位。走到并面对可交互目标时，圆点和 E 提示接管引导。任务之间仍通过实际村道连通。

- 送报、货箱两个登记点和交单、入村与补救共享实际互动点。已购车票可用时，优先指引车站。临时受关注度限制时先引导投案或等待解除。
- 18:00 停办后停止指向车站。满足入村条件时会指向吴主任，18:30 仍是硬截止。
- 游戏打开对话、指南或结算时隐藏圆图。20:9 桌面触控预览中，钱款、村规／暂停与地图上下排开，地图处仍可转镜。

## 实现与验证

[世界](../../像素/wu_village/world/village_map.gd)从地形构造收集道路与房屋底面。[HUD 地图](../../像素/wu_village/ui/village_minimap.gd)用同一缩放绘制静态地形、地点及动态标记，无额外 3D 视口。[引路规则](../../像素/wu_village/session/village_guidance.gd)只读已有任务、票据、关注和时间。灯光、模型和关卡通行未改，HUD 使用现有米纸和深棕色板。独立街口美术的审核流程继续保留。

六地标投影检查小于 1 个逻辑像素，朝向、边界钳制、夜路安全位移、靠近时背对目标和持票优先条件均有回归。Windows 1280×720、1920×1080、1440×900 各通过 53 项导航图形断言，截图分别存入 `outputs/screenshots` 下的比例子目录。可查看领报、登记下一件货箱、购票和夜路折返四种状态。

无界面测试共 492 项通过，含规则 165、旧入口 90、村中生活 77、P0 事件 60、导航 49、触控 26、档案 25。16:9 和 20:9 图形触控预览各通过 27 项，新增验证包括触控完整命中区避开钱款和地图，以及在地图上拖动仍转镜。

RTX 4060 Laptop、1080p、Compatibility，在 120 FPS 上限和关闭垂直同步下实走 30 秒，六个路口经过，采样 3599 帧。帧间隔 p50 8.30 ms、p95 9.37 ms、p99 12.26 ms，帧内绘制调用峰值 148。此记录只覆盖有地图的白天探索。Windows ZIP 的 SHA-256 为 `ff41ecbe3ba3ea5de2ff46e6d35483be422b5d7377d7c790570d1a7fc1c70429`。

从全新目录解压后运行最终 EXE，确认原生 OpenGL 窗口启动和退出。重建包的 Windows 键盘自动化受前台焦点限制。使用解压 EXE 的嵌入包原字节和同版 Godot 单独完成 19 项打包资源回归，实际步行交报、买票、乘车和重开，全通过。

Android ARM64 调试包已按版本 0.4.0 导出并检查 v2/v3 签名，最低 API 24，目标 API 36。真实设备触点、安全区和持续性能继续待验。发布阶段余项包含街口视觉评审、其余实机画面及双端完整验收。
