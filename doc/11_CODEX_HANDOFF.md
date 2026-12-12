# 11 · 开发交接

## 2026-12-12 · 《欢迎来到吴家村》v4.1 提案

- 分支 `feat/wu-village-voxel-world`，从已核实的 `main@5b8e2b301d9e5d6cdf51d3033d0ae62e707776c3` 建立。原件和地图提交 `7d98dc55ba06923b89053f8099b0a030b4e2e2e8`。用 `git log -1 --format=%H -- openspec/changes/add-wu-village-morning/proposal.md` 查提案提交。已有检出的未提交修改须独立保留。
- [原件](design/wu-village-v4.1/README.md) · [审阅稿](superpowers/specs/2026-12-12-add-wu-village-morning-design.md) · [全量去向](design/wu-village-v4.1/coverage.md) · [实施草案](superpowers/plans/2026-12-12-add-wu-village-morning.md) · [任务与阶段测试](../openspec/changes/add-wu-village-morning/tasks.md)。以本次资料为设计依据，保留造化和通用检查工具。
- 设计 In Progress，游戏 Planned。活动变更 `add-wu-village-morning`，在干净检出的分支根运行 `openspec status --change add-wu-village-morning`。独立走读后已将送冰棍安排在吴大爷动身之前。需用户确认 B 范围、首抽保底和开始实施。尚无生产代码、玩法回归结果、运行截图或试玩包。
- 固定 Godot 4.7.2，PowerShell 7 在本分支根用 `./tools/check_project.ps1 -AllowEmptyProject` 验证了 0 场景、4 资源，导入通过，启动因缺入口受阻。三份附件 SHA-256 和 Git 字节一致，已运行 `openspec validate add-wu-village-morning --strict`。有入口后改跑严格检查，用 F5 和 Windows 成品测试，保留手感、可读性、时长与性能的真人记录。
- 下一步按用户审阅意见更新同编号计划，获准后进入实施。原工程入口仍是 [像素/project.godot](../像素/project.godot)。临时检出和输出沿用指定工作盘任务 `2026-12-12/wu-village-v41` 下的 `work` 和 `outputs`，项目以原仓库主题分支为准。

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
