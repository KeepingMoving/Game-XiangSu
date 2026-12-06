# Game-XiangSu · 像素

《诸神典当行》是《像素》工程的单人体素搜打撤原型。在「独目牧场」找回铜印，给渡口盖戳，就能带货回柜。也可以继续追查牧人的真名，给石契补回落款。即使归途中倒下，已经登记的首通仍在账上。

用 Godot 4.7.2 标准版导入 [项目文件](像素/project.godot)。在 PowerShell 7 中，将 `GODOT_BIN` 指向本机 Godot 可执行文件，从仓库根运行以下命令。

```powershell
& $env:GODOT_BIN --editor --path ./像素
./tools/check_project.ps1
& $env:GODOT_BIN --headless --path ./像素 --script ../tools/test_pawn_run.gd
& $env:GODOT_BIN --headless --path ./像素 --script ../tools/test_pawn_scene.gd
```

编辑器按 **F5** 从柜台开始。WASD 移动，鼠标或方向键观察，E 交互，F 举灯，V 切视角，Tab 或 G 切换引路目标。J 敲击，K 放块。第一次试玩可先取印、开渡，再决定把封装银铃带回还是拆封诱羊。[初步 GDD](doc/01_GAME_DESIGN.md) · [完整操作](doc/06_UI_UX_SPEC.md) · [牧场玩法](doc/02_CORE_GAMEPLAY.md) · [Web 导出预设](像素/export_presets.cfg)

- [接手当前工作](doc/11_CODEX_HANDOFF.md)
- [项目设计与工程文档](doc/README.md)
- [开发规则](AGENTS.md) · [变更摘要](CHANGELOG.md) · [初始架构审计](doc/audits/INITIAL_ARCHITECTURE_AUDIT.md)
