# Game-XiangSu · 像素

本分支从《像素》通用工程起步，准备制作《欢迎来到吴家村》v2.4。[首切范围与玩法](doc/superpowers/specs/2026-12-12-add-wu-village-v24-morning-design.md)和[实施计划](doc/superpowers/plans/2026-12-12-add-wu-village-v24-morning.md)待审。当前保留已安装造化插件的空工程，暂无可启动的游戏场景。[插件与模块索引](doc/04_MODULE_INDEX.md)

用 Godot 4.7.2 标准版导入 [项目文件](像素/project.godot)。在 PowerShell 7 中，将 `GODOT_BIN` 指向本机 Godot 可执行文件，从仓库根运行以下命令。

```powershell
& $env:GODOT_BIN --editor --path ./像素
./tools/check_project.ps1 -AllowEmptyProject
```

第二条命令会报告导入结果及实际入口状态。已有主场景的版本使用 `./tools/check_project.ps1` 验证默认启动。

- [接手当前工作](doc/11_CODEX_HANDOFF.md)
- [项目设计与工程文档](doc/README.md)
- [开发规则](AGENTS.md) · [变更摘要](CHANGELOG.md) · [初始架构审计](doc/audits/INITIAL_ARCHITECTURE_AUDIT.md)
