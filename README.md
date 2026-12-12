# Game-XiangSu · 像素

本分支可试玩《欢迎来到吴家村》v4.1 的第一段《吴大爷的晨练》。按 F5 从牌坊进村。WASD 走、鼠标转向、E 互动、Q 收放钢卷，交差后 Tab 可结束并重玩。[操作与提示](doc/06_UI_UX_SPEC.md) · [插件与模块索引](doc/04_MODULE_INDEX.md)

用 Godot 4.7.2 标准版导入 [项目文件](像素/project.godot)。在 PowerShell 7 中，将 `GODOT_BIN` 指向本机 Godot 可执行文件，从仓库根运行以下命令。

```powershell
& $env:GODOT_BIN --editor --path ./像素
./tools/check_project.ps1
./tools/test_morning.ps1
```

后两条命令严格验证默认启动和八组晨练回归。Windows 预设生成 WuVillage.exe 和同名 PCK，两者须放在一起。[测试与导出](doc/08_TESTING_SPEC.md)

- [接手当前工作](doc/11_CODEX_HANDOFF.md)
- [项目设计与工程文档](doc/README.md)
- [开发规则](AGENTS.md) · [变更摘要](CHANGELOG.md) · [初始架构审计](doc/audits/INITIAL_ARCHITECTURE_AUDIT.md)
