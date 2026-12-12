# Game-XiangSu · 像素

本分支从《像素》通用工程起步，实现《欢迎来到吴家村》v2.4 第一个 Windows 试玩场景。[首切范围与玩法](doc/superpowers/specs/2026-12-12-add-wu-village-v24-morning-design.md)和[实施计划](doc/superpowers/plans/2026-12-12-add-wu-village-v24-morning.md)已选 A 手摇路线。按 F5 或从命令行启动，在[首页](像素/wu_village/arrival/arrival.tscn)点击走进村子或选择进度。可以探访老槐庄 56 栋建筑外的街巷。WASD 走向吴大爷，E 交谈，数字选句，空格继续，V 看目标，Esc 管理进度。[插件与模块索引](doc/04_MODULE_INDEX.md)

用 Godot 4.7.2 标准版导入 [项目文件](像素/project.godot)。在 PowerShell 7 中，将 `GODOT_BIN` 指向本机 Godot 可执行文件，从仓库根运行以下命令。

```powershell
& $env:GODOT_BIN --editor --path ./像素
& $env:GODOT_BIN --path ./像素
./tools/check_project.ps1
./tools/test_morning.ps1
```

后两条命令检查默认启动和十组游戏回归。详见[试玩与操作](doc/02_CORE_GAMEPLAY.md)。

- [接手当前工作](doc/11_CODEX_HANDOFF.md)
- [项目设计与工程文档](doc/README.md)
- [开发规则](AGENTS.md) · [变更摘要](CHANGELOG.md) · [初始架构审计](doc/audits/INITIAL_ARCHITECTURE_AUDIT.md)
