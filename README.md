# Game-XiangSu · 像素

《像素》是处于工程初始化阶段的 3D／2.5D 游戏项目。当前资源树包含 Godot 配置和工程图标；首个主场景和玩法仍待设计。

用 Godot 4.7.2 标准版导入 [项目文件](像素/project.godot)。在 PowerShell 7 中，将 `GODOT_BIN` 指向本机 Godot 可执行文件，从仓库根运行以下命令。

```powershell
& $env:GODOT_BIN --editor --path ./像素
./tools/check_project.ps1 -AllowEmptyProject
```

第二条命令会报告导入结果及实际入口状态。已有主场景的版本使用 `./tools/check_project.ps1` 验证默认启动。

- [接手当前工作](doc/11_CODEX_HANDOFF.md)
- [项目设计与工程文档](doc/README.md)
- [开发规则](AGENTS.md) · [变更摘要](CHANGELOG.md) · [初始架构审计](doc/audits/INITIAL_ARCHITECTURE_AUDIT.md)
