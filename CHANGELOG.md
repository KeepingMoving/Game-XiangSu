# 变更记录

## 2026-12-13 · 吴家村 v5 天上那桌

加入原图三维送餐、五处生活站位、阿柚二传、荷叶反弹、钢卷抬升、停鲸、工分和换锅。保留晨练及旧档。修复树冠挡人、檐口浮签重叠和异步材质退出警告。[范围和试玩](doc/design/wu-village-v5/README.md) · [验收](doc/08_TESTING_SPEC.md)

## 2026-12-13 · 吴家村乡村票据版

- [restyle-wu-village-v24-ui](openspec/changes/restyle-wu-village-v24-ui/proposal.md) 改为进村票菜单、单张回执、跟随物体的提示和只读物资账。修正键鼠接管和切分类丢失选择。沿用 v2.4 晨练与进度。[验收](doc/audits/WU_VILLAGE_V24_PRINT_UI.md)。

## 2026-12-13 · 老槐庄到访

- [enhance-wu-village-v24-arrival](openspec/changes/enhance-wu-village-v24-arrival/proposal.md) 新增标题、操作指南和异步进村动画，重排对白、任务、两档进度与收据。接入 B001–056 外观、道路和植被，修复贴墙镜头、货车压路和灯笼遮牌。[验收与余项](doc/audits/WU_VILLAGE_V24_ARRIVAL.md)。

## 2026-12-12 · 第七只猫，首个 Windows 试玩切片

- [add-wu-village-v24-morning](openspec/changes/add-wu-village-v24-morning/proposal.md) 采用 A。接通体素街口、第三人称互动、五轮应答、摸签、手摇归位、记忆和收据。两份独立进度保留未读回复和已完成劳动。
- CI 使用严格启动，加入十组玩法测试和普通 Windows 预设。修复挡轨反馈、菜单暂停、重玩班车、计数与门柱遮挡。[入口证据及未测项](doc/audits/WU_VILLAGE_V24_MORNING.md) · [接手步骤](doc/11_CODEX_HANDOFF.md)。

## 2026-12-12 · 吴家村 v2.4 首切审阅

- 从通用工程独立建立主题分支，归档[设计全稿、图册和台账](doc/design/wu-village-v2.4/README.md)，记录[全作需求与验收去向](doc/design/wu-village-v2.4/coverage.md)。
- 提出[吴大爷的晨练](doc/superpowers/specs/2026-12-12-add-wu-village-v24-morning-design.md)和[首切计划草案](doc/superpowers/plans/2026-12-12-add-wu-village-v24-morning.md)，关联 [add-wu-village-v24-morning](openspec/changes/add-wu-village-v24-morning/proposal.md)。尚未接入游戏场景。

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
