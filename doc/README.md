# 《像素》文档导航

当前试玩版的设计依据是[《尘渊行者》GDD v0.3](尘渊行者_GDD_v0.3_3D.md)。新加入项目先看[项目简报](00_PROJECT_BRIEF.md)和[当前交接](11_CODEX_HANDOFF.md)。编辑器导入、运行与 CI 的命令在[测试分册](08_TESTING_SPEC.md)。按任务选择下面的入口。

| 文件 | 查阅内容 |
|---|---|
| [00 项目简报](00_PROJECT_BRIEF.md) | 项目定位、引擎与开发框架的发现方式 |
| [01 游戏设计](01_GAME_DESIGN.md) | 本轮试玩的产品边界和后续候选内容 |
| [02 核心玩法](02_CORE_GAMEPLAY.md) | 拾遗阁、现场搜打、两条撤离路线与结算 |
| [03 架构](03_ARCHITECTURE.md) | 当前资源依赖图、未来依赖方向与组装边界 |
| [04 模块索引](04_MODULE_INDEX.md) | 实际代码、配置、源资源与维护入口 |
| [05 数据与配置](05_DATA_SCHEMA.md) | 现有项目设置、导入元数据及修改验证 |
| [06 UI 与交互](06_UI_UX_SPEC.md) | 当前键鼠操作、相机及菜单 |
| [07 美术与声音](07_ART_AUDIO_VFX_SPEC.md) | 图标来源、导入设置、未来素材交付规则 |
| [08 测试](08_TESTING_SPEC.md) | 本地命令、失败语义、回归、CI 与实机验收 |
| [09 性能](09_PERFORMANCE_SPEC.md) | 首次可玩后如何建立测量预算 |
| [10 路线图](10_ROADMAP.md) | 里程碑依赖、阶段验收与风险 |
| [11 开发交接](11_CODEX_HANDOFF.md) | 当前可做的工作、关键版本和下一步 |

[初始架构审计](audits/INITIAL_ARCHITECTURE_AUDIT.md)保留变更前的证据。[工程验证模块](modules/PROJECT_VALIDATION.md)解释检查器如何运行。重大决策使用 `adr/`，复杂阶段交接使用 `devhandoff/`，可复用技术调研使用 `research/`；出现实际记录时创建。
