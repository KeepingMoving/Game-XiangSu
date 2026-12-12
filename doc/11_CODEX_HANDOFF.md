# 11 · 开发交接

## 2026-12-12 · 《欢迎来到吴家村》晨练试玩 0.1.0

- 从通用 `main@5b8e2b301d9e5d6cdf51d3033d0ae62e707776c3` 建立 [feat/wu-village-voxel-world](https://github.com/KeepingMoving/Game-XiangSu/tree/feat/wu-village-voxel-world)。保留原工作区和所有其他分支。请在这个分支打开[工程](../像素/project.godot)。固定 Godot 4.7.2.stable.official.ed1daf0bf，按 F5。已有其他工作的检出不要直接切换。
- 版本链为 `7d98dc5` [原稿和两图](design/wu-village-v4.1/README.md)、`5892f0a` [方案与计划](superpowers/plans/2026-12-12-add-wu-village-morning.md)、`9b2c154` 数据规则、`cdaa73c` 晨练主场景与八组回归、`639a4f8f1ba71a45661d84417b4a50cf54f8eed0` Windows 导出。验收记录提交 `4308d10`。用 `git log -1 --format=%H -- openspec/specs/wu-village-morning/spec.md` 查归档提交。构建提交已核对 GitHub SHA。该分支 push 无 Actions 运行记录，工作流配置为 main 推送、PR 或手动触发。
- 用户已确认方案 B 与首次保底。晨练切片可玩，完整 M1–M5 和扩区为 Planned。变更 [add-wu-village-morning](../openspec/changes/archive/2026-12-12-add-wu-village-morning/tasks.md)，按[验收记录](audits/WU_VILLAGE_MORNING.md)复核 7 项要求与 13 个场景。独立走读和回归已完成。按用户选择同步了[正式规范](../openspec/specs/wu-village-morning/spec.md)，变更已归档。下一步收集真人试玩反馈并据此安排 M1。未做 D 类变更。
- [控制与重试](06_UI_UX_SPEC.md) · [模块](04_MODULE_INDEX.md) · [数据](05_DATA_SCHEMA.md) · [检查命令](08_TESTING_SPEC.md) · [性能](09_PERFORMANCE_SPEC.md)。严格检查加载 6 场景 49 资源。16 项工程、8 项仓库夹具及八组晨练通过。游戏窗口从南牌坊连续走到结算再重开，成品读回 6 张表，与源码相符。1080p 重开附近一帧 82.87 ms，先复测再决定优化。
- 本机工作盘任务 `2026-12-12/wu-village-v41`。隔离检出在 `work/Game-XiangSu`，启动 `outputs/WuVillage-0.1.0/WuVillage.exe`，旁边保留同名 PCK。交付 ZIP、操作卡、24 张真实运行截图与原始帧记录均在 outputs 下。详细操作见上述分册。包无签名，无持久存档。未做 Web、移动端或低配机验证。
- [需求与后续里程碑](design/wu-village-v4.1/coverage.md)逐项保留原 GDD 的去向。重点留意初次找路、袋子和垫子的辨识、能否自己发现转身机会及个人好感与村里口碑的差异。真人初玩时长、手感、美术、音量和难度仍待验。

## 工程基线历史

截至 2026-12-02，维护目标为《像素》3D／2.5D 项目的工程基线。工作从[协作规则](../AGENTS.md)进入；只修改当前任务关联的目录。生产入口、控制方式及首个玩法仍待确认。

| 接手问题 | 当前答案 |
|---|---|
| 从哪里打开 | 用固定版本的 Godot 导入 [像素/project.godot](../像素/project.godot)。 |
| 造化 SDK 装到哪一步 | 工程已启用 Zaohua Platform 0.1.0。Godot 4.7.2 已通过编辑器导入和运行时单例检查。浏览器试玩仍需主场景、Web 导出预设及实际构建验证。[模块与版本](04_MODULE_INDEX.md) |
| 哪些已经跑过 | GitHub 干净检出在 Windows 上完成导入、图标加载和严格缺入口检查。工程验证已扩展至 16 项跨平台 Godot 回归，涵盖平台配置、静音和失败路径，另有 8 项仓库链接回归。图形编辑器已在 OpenGL Compatibility 下正常启动退出。真实游戏默认启动仍受缺主场景阻塞。 |
| 哪些有待验收 | 首个可玩流程、画面、相机、输入、音频及目标硬件性能，等待正式设计和场景。 |
| 哪里记录行为 | [正式工程检查规范](../openspec/specs/project-validation/spec.md)。变更 ID 为 `establish-engineering-baseline`，按 ID 从[归档目录](../openspec/changes/archive)查 proposal、design、tasks 和验收增量。 |
| 如何定位提交 | 起点 `4056564`，原始五文件基线 `5c38c5d`。治理基线 `c9e6f26`，退出码修复 `16837e6`，跨平台验收记录 `8e8e219`，工程属性、原则与决策顺序 `901b919`，双框架协作及首次任务复核 `6ffbe4f`，Godot 验证修复 `9f7b9a8`。[首次工程基线的远端验收](https://github.com/KeepingMoving/Game-XiangSu/actions/runs/46852364170) |
| 下一项决策 | 确定目标设备、3D／2.5D 视角及玩家第一次输入后的可见反馈。给出一个可以从初始状态复现的结束／重试条件，再创建第一项玩法变更。 |

根规则及两套开发框架的复核、首次任务五阶段的验收依据和历史流程缺口，都在[初始审计与逐项复核](audits/INITIAL_ARCHITECTURE_AUDIT.md)。后续 C／D 类任务按[项目简报中的协作顺序](00_PROJECT_BRIEF.md)关联设计、提案、计划与测试。[路线图](10_ROADMAP.md)记录阶段验收，[测试分册](08_TESTING_SPEC.md)列出可复制命令。
