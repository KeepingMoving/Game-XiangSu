# 变更记录

## 2026-12-07 · 青铜诡面站操作与视听

- 加入方向键和可长按的屏幕方向盘，恢复浏览器画布焦点；移动、滚动与斜向镜头使用一致的屏幕方向。
- 入口加入可交互维修箱和同屏可见的青铜祭台、废车；手电可以找出暗处反光、照亮角色与压制人偶。站内加入方块结构细节与冷暖局部照明。
- 重做实时战术 HUD、装备图集和玩家肖像；新增现场点击手电、换弹、路线与行囊。

## 2026-12-07 · 文明典当行 v1.1 首关框架

- 收录项目方提供的[完整 GDD](doc/design/文明典当行_GDD_v1.1.md)和[第一关 LDD](doc/design/levels/文明典当行_第一关青铜诡面站_LDD_v1.1.md)，作为本轮设计依据。
- 首关采用斜俯视、指针瞄准和三档进场配置。两块电池、备援保险丝、站长令、三处出口和十秒后出现的封印遗物构成不同路线。
- 新版将归器、失岁、收藏缓解、世界日和封印分开结算，新增无字账册、6×5 行囊、三件奇物与中断恢复。[架构决策](doc/adr/001-civilization-first-station.md) · [测试入口](doc/08_TESTING_SPEC.md)

## 2026-12-07 · 尘渊行者 3D 首关原型

- 从带造化 SDK 的工程基线建立全 3D 体素车站，默认第一人称、可切换越肩，提供桌面 Web 导出预设。[GDD v0.3](doc/尘渊行者_GDD_v0.3_3D.md)
- 落地两块电池的普通撤离、站长令与祭司、镇魂柱封印及独立逃生，接通拾遗阁的鉴定、交易、陈列和本地存档。[玩法闭环](doc/02_CORE_GAMEPLAY.md)
- 严格启动和三套 headless 回归覆盖独立规则、战斗及真实主场景。新增行为和交接记录对应 `add-remnant-walker-3d`。[正式规范](openspec/specs/remnant-station/spec.md) · [测试](doc/08_TESTING_SPEC.md)

## 2026-12-02 · 安装造化 Godot SDK

- 从造化插件 1.1.155 安装 Zaohua Platform 0.1.0、运行时桥和官方 Web 构建脚本，保留随包的 [MIT 许可证](doc/licenses/zaohua-game-builder-MIT.txt)。
- 在固定版本 Godot 4.7.2 上验证了编辑器导入、导出插件脚本加载和 `/root/Zaohua` 单例就绪。工程仍为零场景，Web 导出与浏览器试玩待首次可玩内容就绪后验证。[交接记录](doc/11_CODEX_HANDOFF.md)

## 2026-12-02 · 修正文档链接检查

- 使用 PowerShell 自带的 Markdown 解析器和 Git 路径索引，识别带空格、标题或引用定义的链接，在 Windows 上拦住大小写不匹配。代码示例中的标记按普通文本处理。
- 新增 [8 项仓库回归](tools/test_repository_check.ps1)并接入现有 CI。本地执行命令与覆盖范围见[测试分册](doc/08_TESTING_SPEC.md)。

## 2026-12-02 · 修正 Godot 工程验证的漏报与误报

- 工程检查按当前平台读取入口和图标，遵循 `.gdignore`，分开处理普通输出和引擎错误。关闭错误输出时，在隔离副本恢复诊断，保留源工程已有的设置覆盖。
- 子进程退出与输出读取共用时限，避免后台程序持有管道时误报成功。跨平台回归从 7 项增至 16 项，Linux 额外检查继承管道的子进程。证据见[独立复审记录](doc/audits/INITIAL_ARCHITECTURE_AUDIT.md)。

## 2026-12-02 · 复核首次任务与开发流程

- [根规则](AGENTS.md)补齐局部规则适用范围、普通重构、命名及禁止行为。[项目简报](doc/00_PROJECT_BRIEF.md)给出 Superpowers 与 OpenSpec 的 12 步协作顺序，明确设计审阅、提案到实施的授权、任务状态归属和验收归档。
- [逐项复核记录](doc/audits/INITIAL_ARCHITECTURE_AUDIT.md)对照五阶段交付和 14 项根规则，记录 Codex 实际发现的技能、历史审阅证据缺口、干净检出和额外的失败路径实测。[交接入口](doc/11_CODEX_HANDOFF.md)已同步。

## 2026-12-02 · 明确工程决策原则

- 根级 [AGENTS.md](AGENTS.md) 补全 15 项工程属性和 11 条设计原则，写明发生取舍时的优先级，以及实时循环按目标设备实测预算评审的要求。逐项核对原始清单，并用仓库检查验证文档链接。

## 2026-12-02 · 首次工程初始化

- 单独登记已有的五个 Godot 工程文件，提交 `5c38c5d`。原始 Git 起点为 `4056564`。确认图标可在干净副本中导入，并记录默认启动缺少主场景。
- 保存图标导入设置，明确缓存、导出物与可编辑素材的 Git 归属。增加版本固定的本地工程检查、七个隔离回归场景与持续集成工作流。
- 建立[项目规则](AGENTS.md)、[编号文档](doc/README.md)、[初始架构审计](doc/audits/INITIAL_ARCHITECTURE_AUDIT.md)和[交接入口](doc/11_CODEX_HANDOFF.md)。OpenSpec 变更 `establish-engineering-baseline` 的正式验收条件归入[工程验证规范](openspec/specs/project-validation/spec.md)。
- 按 Actions 的 PowerShell 包装命令复现并修正了仓库检查返回 1 的问题。未命中凭据后的最后一步实际检查暂存差异格式，成功和失败均保留正确退出状态。
- 补录从 GitHub 干净检出的 Windows 结果、实际编辑器 OpenGL 后端及 Ubuntu CI 运行链接，供下一次接手时核对。
