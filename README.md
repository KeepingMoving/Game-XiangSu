# 文明典当行 · 青铜诡面站

程潜从岁余旧物铺出发，在城区沙盘选择青铜诡面站，用斜俯视镜头探索三维体素车站。普通撤离需要找齐两节电池并守住设备。也可以取站长令，闯入祭坛，击败祭司，再破坏镇魂柱冲向电梯。每个正式实例最多进入三次，车站会随探索次数改变路线与敌情。详情见[游戏设计 v1.1](doc/design/文明典当行_GDD_v1.1.md)与[首关设计 v1.1](doc/design/levels/文明典当行_第一关青铜诡面站_LDD_v1.1.md)。

用 Godot 4.7.2 标准版导入 [项目文件](像素/project.godot)。在 PowerShell 7 中，将 `GODOT_BIN` 指向本机 Godot 可执行文件，从仓库根运行以下命令。

```powershell
& $env:GODOT_BIN --editor --path ./像素
./tools/check_project.ps1
```

在编辑器按 F5 进入旧物铺，点击「直接进站」立即开始初窥演练；正式行动从城区沙盘接受委托。长按 WASD、方向键或左下屏幕方向盘移动，鼠标瞄准，左键开火，F 交互，T 开关手电，Q/E 使用已装备的奇物，Tab 打开行囊，M 查看地图。[完整键位](doc/06_UI_UX_SPEC.md)

桌面 Web 版使用键鼠。安装同版本的 Web 导出模板后，从仓库根运行 `./像素/build-web.cmd`，通过本机 HTTP 服务打开 `像素/dist/index.html`。使用同一浏览器和地址可从旧物铺继续上次已保存的正式行动。v1.1 用独立存档保留旧版《尘渊行者》的进度。

- [接手当前工作](doc/11_CODEX_HANDOFF.md)
- [本地验证及四组 Godot 回归](doc/08_TESTING_SPEC.md)
- [项目设计与工程文档](doc/README.md)
- [开发规则](AGENTS.md) · [变更摘要](CHANGELOG.md) · [初始架构审计](doc/audits/INITIAL_ARCHITECTURE_AUDIT.md)
