# Game-XiangSu · 像素

## 月租300元凶宅合租守则

打开 [404 室](像素/room404/main.tscn) 按 **F6** 办理入住。先看王大妈交房，空格暂停，Esc 跳过，主菜单可重看。七个夜晚，十五种事件，十七张违约收据。第一晚先翻桌历，再转身找绿门。[操作、独立打包与验收](doc/audits/ROOM404.md)

## 吴家村生存指南

在 Godot 项目管理器选中 **吴家村生存指南**，点击 **运行**，或在编辑器按 **F5**。普通 Windows 和 Android 预设均进入正式村庄 0.7.2。首页是大黄和蓝棚小卖部的插画封面。[新版界面实拍](doc/audits/WU_VILLAGE_FIELD_GUIDE_UI.md)

按 Enter 入村，WASD 移动，鼠标转镜，E 互动。找吴主任接报，去蓝棚下找吴姨交报，回村委买票后在客车站上车。向西到甘蔗地可触发追捕，沿北巷可到祠堂查看登记簿，槐树下的村口鸡也接受切磋。按 Tab 查七条村规，Esc 暂停。[全村实拍和可编辑资产](doc/audits/WU_VILLAGE_PRODUCTION.md)

用 Godot 4.7.2 标准版导入 [项目文件](像素/project.godot)。在 PowerShell 7 中，将 `GODOT_BIN` 指向本机 Godot 可执行文件，从仓库根运行以下命令。

```powershell
& $env:GODOT_BIN --editor --path ./像素
./tools/check_project.ps1
```

单独复核午后样板时打开[街口关卡](像素/wu_village/art_review/street.tscn)按 F6，早期美术留在[历史村庄](像素/wu_village/world/classic_village.tscn)。

- [接手当前工作](doc/11_CODEX_HANDOFF.md)
- [项目设计与工程文档](doc/README.md)
- [开发规则](AGENTS.md) · [变更摘要](CHANGELOG.md) · [初始架构审计](doc/audits/INITIAL_ARCHITECTURE_AUDIT.md)
