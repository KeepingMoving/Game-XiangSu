# Game-XiangSu · 像素

在 Godot 项目管理器选中 **吴家村生存指南**，点击 **运行**，已打开编辑器时按 **F5**。标题背景里，吴姨在掉漆的蓝棚下摇扇，大黄侧坐在系红绸的老槐树前。选择「进入吴家村」后，从服务点找吴主任接报纸，沿路走到蓝棚下交给吴姨。[游戏实拍](doc/audits/WU_VILLAGE_STREET_REVIEW.md)

用 Godot 4.7.2 标准版导入 [项目文件](像素/project.godot)。在 PowerShell 7 中，将 `GODOT_BIN` 指向本机 Godot 可执行文件，从仓库根运行以下命令。

```powershell
& $env:GODOT_BIN --editor --path ./像素
./tools/check_project.ps1
```

若要对照旧美术，在编辑器打开[原村庄场景](像素/wu_village/world/village.tscn)，按 **F6** 运行当前场景。

- [接手当前工作](doc/11_CODEX_HANDOFF.md)
- [项目设计与工程文档](doc/README.md)
- [开发规则](AGENTS.md) · [变更摘要](CHANGELOG.md) · [初始架构审计](doc/audits/INITIAL_ARCHITECTURE_AUDIT.md)
