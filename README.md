# Game-XiangSu · 像素

当前可玩版本是《尘渊行者》的首关「老城三号线 · 青铜诡面站」。从古玩店拾遗阁出勤，用第一人称或越肩视角探索体素车站。集齐两节电池可以撤离，持站长令进入祭坛可以封印裂隙。[全 3D 版游戏设计文档](doc/尘渊行者_GDD_v0.3_3D.md)

用 Godot 4.7.2 标准版导入 [项目文件](像素/project.godot)。在 PowerShell 7 中，将 `GODOT_BIN` 指向本机 Godot 可执行文件，从仓库根运行以下命令。

```powershell
& $env:GODOT_BIN --editor --path ./像素
./tools/check_project.ps1
```

在编辑器按 F5 进入拾遗阁。WASD 移动，鼠标环视，E 交互，Q 使用胸针，V 切人称，M 查看地图。浏览器试玩使用桌面键鼠。安装对应版本的 Web 导出模板后，运行 `./像素/build-web.cmd` 生成 `像素/dist/index.html`，用本机 HTTP 服务打开该目录。使用同一个浏览器和地址可继续拾遗阁存档。

- [接手当前工作](doc/11_CODEX_HANDOFF.md)
- [项目设计与工程文档](doc/README.md)
- [开发规则](AGENTS.md) · [变更摘要](CHANGELOG.md) · [初始架构审计](doc/audits/INITIAL_ARCHITECTURE_AUDIT.md)
