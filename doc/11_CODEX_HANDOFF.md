# 11 · 开发交接

## 2026-12-12 · 吴家村 v2.4，等待首次实施确认

[首切审阅稿](superpowers/specs/2026-12-12-add-wu-village-v24-morning-design.md) · [需求与里程碑](design/wu-village-v2.4/coverage.md) · [验收场景](../openspec/changes/add-wu-village-v24-morning/specs/village-morning/spec.md) · [实施计划草案](superpowers/plans/2026-12-12-add-wu-village-v24-morning.md)

- 分支 `feat/wu-village-v24` 从 `main@5b8e2b301d9e5d6cdf51d3033d0ae62e707776c3` 独立建立。[三份原件](design/wu-village-v2.4/README.md)的归档提交为 `607835a45b0dea6000c1c330a726be50df77586d`。用 `git log -1 --format=%H -- openspec/changes/add-wu-village-v24-morning/proposal.md` 定位审阅稿。先查当前分支和暂存区，保留其他工作区改动。
- C 类活动变更 [add-wu-village-v24-morning](../openspec/changes/add-wu-village-v24-morning/proposal.md)。[技术设计](../openspec/changes/add-wu-village-v24-morning/design.md)和[任务](../openspec/changes/add-wu-village-v24-morning/tasks.md)暂拟手摇路线，用户尚未选定。独立走读补充了 A11 双记忆路线。计划与范围按本次要求合并送审。收到明确实施确认后再进入同编号实施流程，第一步核对是否补交 v2.4 模块源，准备五节点内容回归。
- 未收到文中提到的同版开发包，禁止将旧版排演、旧存档或任务捷径引入。若没有补包，按全稿和台账提取最小集，暂拟字段见技术设计。P2/P3 精确折线仍待源表或重新勘测。
- PowerShell 7 在仓库根用固定 GODOT_BIN 跑 `./tools/check_project.ps1 -AllowEmptyProject`，已实测导入 0 场景、4 资源，`SMOKE BLOCKED: MISSING_MAIN_SCENE`。OpenSpec 2.2.0 单项与全量严格检查通过，仓库检查通过并核对 177 条本地文档链接。没有游戏启动文件、运行截图、存档实测、帧时间或新人数据。主入口接通后移除 CI 空工程参数，按[测试分册](08_TESTING_SPEC.md)与计划实际走完。
- 预计用 Godot F5 和 Windows 普通导出包验证左肩后街口，核心操作 WASD、鼠标、E、G、Tab、空格、Esc。实现状态以证据为准。推送后用 `git ls-remote origin refs/heads/feat/wu-village-v24` 与本地分支核对。现有工作流仅自动响应 main 推送与 PR，也可按分支手动调度。

## 2026-12-02 · 通用工程基线记录

以下保留基线建成时的结论。工作从[协作规则](../AGENTS.md)进入。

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
