# 《像素》文档导航

新加入项目先看[项目简报](00_PROJECT_BRIEF.md)和[当前交接](11_CODEX_HANDOFF.md)。编辑器导入、运行与 CI 的命令在[测试分册](08_TESTING_SPEC.md)。按任务选择下面的入口。

| 文件 | 查阅内容 |
|---|---|
| [00 项目简报](00_PROJECT_BRIEF.md) | 项目定位、引擎与开发框架的发现方式 |
| [01 初步 GDD](01_GAME_DESIGN.md) | [现代都市古文明遗宝三案](01A_都市遗宝三案.md)、[二十版体素美术画册](art/urban-relic/lookbook.html)、早期牧场基线 |
| [02 核心玩法](02_CORE_GAMEPLAY.md) | 取印开渡、真名还契、押品结算与复玩 |
| [03 架构](03_ARCHITECTURE.md) | 入口、玩家、牧场、账本和造化平台桥的依赖关系 |
| [04 模块索引](04_MODULE_INDEX.md) | 实际代码、配置、源资源与维护入口 |
| [05 数据与配置](05_DATA_SCHEMA.md) | 现有项目设置、导入元数据及修改验证 |
| [06 UI 与交互](06_UI_UX_SPEC.md) | 柜台与 HUD、键鼠操作、两种视角与失焦暂停 |
| [07 美术与声音](07_ART_AUDIO_VFX_SPEC.md) | 牧场体素材质与造型、声音提示、图标和字体 |
| [08 测试](08_TESTING_SPEC.md) | 本地命令、失败语义、回归、CI 与实机验收 |
| [09 性能](09_PERFORMANCE_SPEC.md) | 首次可玩后如何建立测量预算 |
| [10 路线图](10_ROADMAP.md) | 里程碑依赖、阶段验收与风险 |
| [11 开发交接](11_CODEX_HANDOFF.md) | 当前可做的工作、关键版本和下一步 |

[初始架构审计](audits/INITIAL_ARCHITECTURE_AUDIT.md)保留变更前的证据。[工程验证模块](modules/PROJECT_VALIDATION.md)解释检查器如何运行。重大决策使用 `adr/`，复杂阶段交接使用 `devhandoff/`，可复用技术调研使用 `research/`；出现实际记录时创建。
