# Game-XiangSu · 像素

在[首页](像素/wu_village/arrival/arrival.tscn)选「天上那桌」试玩 [v5 三桌送餐](doc/design/wu-village-v5/README.md)。老槐庄保留 56 栋房屋。按住左键瞄准公厨前的碗，绿线松手。WASD 移动，右键拖动转身，C 切观察，M 看乡亲去处。按 H 查[操作](doc/06_UI_UX_SPEC.md)。旧版 [v2.4 晨练](doc/superpowers/specs/2026-12-12-add-wu-village-v24-morning-design.md)与两个存档从第三张票「第七只猫」进入。[模块索引](doc/04_MODULE_INDEX.md) · [交接](doc/11_CODEX_HANDOFF.md)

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
