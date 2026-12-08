# 《像素》文档导航

吴家村正式版 0.7.2 的首页、HUD、商店和结算使用同套纸本界面。[新旧实机对照、素材与操作](audits/WU_VILLAGE_FIELD_GUIDE_UI.md) · [正式村庄实拍与验收](audits/WU_VILLAGE_PRODUCTION.md) · [午后街口同机位对照](audits/WU_VILLAGE_STREET_REVIEW.md) · [基础模型与 HUD 再生产](design/wu-village-v1.3/street-assets.md)

新加入项目先看[项目简报](00_PROJECT_BRIEF.md)和[当前交接](11_CODEX_HANDOFF.md)。编辑器导入、运行与 CI 的命令在[测试分册](08_TESTING_SPEC.md)。按任务选择下面的入口。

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

## 《吴家村生存指南》

- [核心重构策划工作台](design/wu-village-workshop/README.md)收录八个项目岗位和九份策划分册。选型依据、许可证、Codex 发现与独立评审记录见[技能核查](design/wu-village-workshop/audit.md)。
- [美术管线工具审计与当前实机图](audits/WU_VILLAGE_ART_PIPELINE_AUDIT.md) · [街口视觉切片评审](../openspec/changes/establish-wu-village-art-pipeline/design.md) · [实施计划](superpowers/plans/2026-12-08-establish-wu-village-art-pipeline.md)

- [GDD v1.3 原始 ZIP](design/wu-village-v1.3/Wu_Village_GDD_v1.3_Cross_Platform_Pack.zip) · [原版 Markdown](design/wu-village-v1.3/GDD_v1.3.md) · [ART-MASTER-001 视觉母版](design/wu-village-v1.3/reference/ART_MASTER_001.png)
- [首个可玩切片评审稿](design/wu-village-v1.3/first-playable-review.md)包括试玩流程、GDD 需求映射及里程碑。
- [首个 Windows 试玩交接](devhandoff/wu-village-first-playable-preview.md)包括启动方法、检查证据与 Android 真机待办。
- [吴家村 0.2.0 村中生活](devhandoff/wu-village-local-life.md)包括小卖部、村务、喂食和版本验证。
- [吴家村 0.3.0 七条村规](devhandoff/wu-village-p0-events.md)包括新事件、三种结局、跨局档案与 Windows 验证。
- [吴家村 0.4.0 村路引导](devhandoff/wu-village-navigation.md)包括北向地图、事务目的地和多画布验收。
- [吴家村 0.5.0 村广播与声场](devhandoff/wu-village-audio.md)包括广播时机、素材、声音设置及实机混音。
- [吴家村 0.6.0 结算与 Windows 发布验收](devhandoff/wu-village-release.md)包括结局数据、代表片段与实时渲染采样。

[初始架构审计](audits/INITIAL_ARCHITECTURE_AUDIT.md)保留变更前的证据。[工程验证模块](modules/PROJECT_VALIDATION.md)解释检查器如何运行。重大决策使用 `adr/`，复杂阶段交接使用 `devhandoff/`，可复用技术调研使用 `research/`；出现实际记录时创建。
