# 《像素》文档导航

**当前开发**　[v7 原件](design/wu-village-v7/README.md) · [老槐庄 P1 设计](superpowers/specs/2026-12-13-advance-wu-village-v7-design.md) · [计划](superpowers/plans/2026-12-13-advance-wu-village-v7.md) · [验收](../openspec/changes/advance-wu-village-v7/specs/village-life/spec.md)

**v5 练习**　[吴家村 v5 原件、三桌玩法与后续范围](design/wu-village-v5/README.md) · [玩法验收](../openspec/changes/play-wu-village-v5/specs/banquet/spec.md) · [操作](06_UI_UX_SPEC.md) · [运行记录](08_TESTING_SPEC.md)

新加入项目先看[项目简报](00_PROJECT_BRIEF.md)和[当前交接](11_CODEX_HANDOFF.md)。编辑器导入、运行与 CI 的命令在[测试分册](08_TESTING_SPEC.md)。按任务选择下面的入口。

旧版晨练与村庄底图见[《欢迎来到吴家村》v2.4 原件与校验值](design/wu-village-v2.4/README.md) · [设计全稿](design/wu-village-v2.4/吴家村_AI协作设计全稿_v2.4.md) · [全境图册](design/wu-village-v2.4/吴家村_全境图册与GDD_v2.4%20%281%29.pdf) · [建筑与游线台账](design/wu-village-v2.4/吴家村_建筑与游线台账_v2.4.xlsx)。

**乡村票据版**　[界面设计参考](design/wu-village-v2.4/吴家村_体素游戏UI设计与提示词.md) · [操作](06_UI_UX_SPEC.md) · [验收记录](audits/WU_VILLAGE_V24_PRINT_UI.md)

**老槐庄到访**　[主页与建筑验收](audits/WU_VILLAGE_V24_ARRIVAL.md) · [建模与界面来源](07_ART_AUDIO_VFX_SPEC.md) · **先看村口晨练**　[按键与菜单](06_UI_UX_SPEC.md) · [Windows 实测](audits/WU_VILLAGE_V24_MORNING.md) ·　[首切审阅稿](superpowers/specs/2026-12-12-add-wu-village-v24-morning-design.md) · [需求与里程碑](design/wu-village-v2.4/coverage.md) · [验收场景](../openspec/changes/add-wu-village-v24-morning/specs/village-morning/spec.md) · [实施计划](superpowers/plans/2026-12-12-add-wu-village-v24-morning.md)

| 文件 | 查阅内容 |
|---|---|
| [00 项目简报](00_PROJECT_BRIEF.md) | 项目定位、引擎与开发框架的发现方式 |
| [01 游戏设计](01_GAME_DESIGN.md) | 已确认的产品边界与首个玩法提案需要回答的问题 |
| [02 核心玩法](02_CORE_GAMEPLAY.md) | 游戏循环的实现状态和首个可玩闭环的描述方式 |
| [03 架构](03_ARCHITECTURE.md) | 当前资源依赖图、未来依赖方向与组装边界 |
| [04 模块索引](04_MODULE_INDEX.md) | 实际代码、配置、源资源与维护入口 |
| [05 数据与配置](05_DATA_SCHEMA.md) | 现有项目设置、导入元数据及修改验证 |
| [06 UI 与交互](06_UI_UX_SPEC.md) | 已有缩放选项、输入和相机的待决条件 |
| [07 美术与声音](07_ART_AUDIO_VFX_SPEC.md) | 图标来源、导入设置、未来素材交付规则 |
| [08 测试](08_TESTING_SPEC.md) | 本地命令、失败语义、回归、CI 与实机验收 |
| [09 性能](09_PERFORMANCE_SPEC.md) | 首次可玩后如何建立测量预算 |
| [10 路线图](10_ROADMAP.md) | 里程碑依赖、阶段验收与风险 |
| [11 开发交接](11_CODEX_HANDOFF.md) | 当前可做的工作、关键版本和下一步 |

[初始架构审计](audits/INITIAL_ARCHITECTURE_AUDIT.md)保留变更前的证据。[工程验证模块](modules/PROJECT_VALIDATION.md)解释检查器如何运行。重大决策使用 `adr/`，复杂阶段交接使用 `devhandoff/`，可复用技术调研使用 `research/`；出现实际记录时创建。
