# 00 · 项目简报

《像素》为 3D 体素游戏工程，维护对象是本仓库中的 Godot 工程。工程基线包括协作规则、固定引擎和可执行检查。默认体验为 [v5 老槐庄三桌送餐](design/wu-village-v5/README.md)。原村庄和「第七只猫」以[吴家村 v2.4](design/wu-village-v2.4/README.md)为准，先做 PC 离线单机。[晨练提案](../openspec/changes/add-wu-village-v24-morning/proposal.md)已选 A，Windows 首个可玩版本见[操作说明](06_UI_UX_SPEC.md)。

| 项目 | 实测或约定 |
|---|---|
| 工程环境 | 开发机为 Windows。被检出的标准版 Godot 为 `4.7.2.stable.official.ed1daf0bf`，控制台版和窗口版均在同一安装目录。工程入口文件见[原始配置](../像素/project.godot)。 |
| 运行配置 | 编辑器项目名为“像素”。桌面与移动渲染方法字段均为 gl_compatibility，3D 物理设置为 Jolt Physics。 |
| 语言 | 造化 Godot 插件使用 GDScript 和 JavaScript。工程检查使用 PowerShell 7 与一份外置 GDScript，玩法使用 GDScript 与原生 SceneTree 回归。 |
| 仓库 | 默认分支 main。仓库根容纳文档和工具，子目录 像素/ 是资源根。 |

## 两套开发工具

**Superpowers** 通过 Codex 官方市场按开发者安装。本机核验版本 7.0.1，15 个 Skill 位于插件安装目录 `superpowers/<版本>/skills/`，由插件清单声明。新开发机在市场选 Superpowers，也可在有该市场的 CLI 执行 `codex plugin add superpowers@openai-curated-remote`。用 `codex plugin list --json` 核对已安装且启用。项目仓库只保存协作约定。[Superpowers 官方安装说明](https://github.com/obra/superpowers#codex-app)

**OpenSpec** 固定为 2.2.0。保持 Node.js 至少 22.20.0，本次在 24.19.0 上验证。可用 `npm exec --yes --package=@fission-ai/openspec@2.2.0 -- openspec --version` 运行固定版本，或对同一包版本使用独立 npm 前缀并调用其中的 openspec。下面文档里的 `openspec` 都指该版本。首次初始化命令为 `openspec init . --tools codex --scope project --profile core --language 简体中文`。克隆后可直接使用已提交的[项目 Skills](../.agents/skills)及[配置](../openspec/config.yaml)。[OpenSpec 官方仓库](https://github.com/Fission-AI/OpenSpec) · [Codex 技能发现规则](https://developers.openai.com/codex/skills/)

在本仓库启动 Codex 后，可按名称选用工具。实测 Codex 的 `skills/list` 在本仓库发现并启用全部 7 个 OpenSpec 项目技能。通用入口为 `openspec`，`openspec-explore` 调研边界，`openspec-propose` 建提案，`openspec-update-change` 更新变更，`openspec-apply-change` 实施，`openspec-sync-specs` 同步正式规范，`openspec-archive-change` 归档。原文由 OpenSpec 的 core 配置生成。[项目级 Skills](../.agents/skills)

| 工作 | 按需选用的 Superpowers Skill |
|---|---|
| 比较设计、细化实施 | `brainstorming`、`writing-plans` |
| 执行已审阅的计划 | `executing-plans` 在当前会话实施，`subagent-driven-development` 用于已选择分工的任务，`using-git-worktrees` 用于需要隔离的开发 |
| 证明行为、复现缺陷 | `test-driven-development`、`systematic-debugging` |
| 独立审查、处理意见 | `requesting-code-review`、`receiving-code-review` |
| 核实结果、结束开发分支 | `verification-before-completion`、`finishing-a-development-branch` |

## 新功能、跨模块变更和重大调整如何协作

1. 从根规则、适用的局部规则和相关模块文档进入，确认现有实现及可复用部分。在仓库根运行 `openspec list --json` 查看活动变更。
2. 用 `brainstorming` 明确目标、影响、兼容性和可行方案。涉及重大调整时，先按根规则评估备选方案、分期实施和回退，形成 ADR。
3. 选定一个 Change ID，以 `openspec-propose` 建立该编号的提案。提案写清目标与边界，活动变更放在 `openspec/changes/<id>/`。提案阶段只产出规划材料。
4. 在变更的 `specs/` 写可观察行为和验收场景。`design.md` 交代技术决策。需要独立 Superpowers 设计稿时，按项目文档约定提交到 `doc/superpowers/specs/YYYY-MM-DD-<id>-design.md`，两个文件互引，写清方案的提出者和确认情况。按 Skill 完成方案选择、适用的审查及设计稿确认。
5. 设计稿获批后接入 `writing-plans`，在 `doc/superpowers/plans/YYYY-MM-DD-<id>.md` 记录改动文件、实施步骤和验证命令。计划链接设计稿和 `tasks.md` 任务编号。OpenSpec 维护变更级完成状态，计划记录每项任务内部步骤。将计划交给用户审阅，并确认适用的执行方式。
6. 用户明确开始实施后，进入 `openspec-apply-change`，按选定方式逐项实现。独立逻辑先写失败用例。只在相应任务通过其验证后更新变更任务状态。
7. 执行关联测试、必要的实际体验和代码审查。复现审查意见涉及的行为，修复后重跑并记录结果。
8. 逐条把验收场景与命令输出、测试或人工记录对照，再执行 `openspec validate <id> --strict`。该命令检查规范结构，行为符合性由逐场景证据支持。
9. 通过验收后，由归档 Skill 展示增量及同步选项，按用户选择同步并复核正式规范，再归档到 `openspec/changes/archive/`。运行 `openspec validate --all --strict`。链接活动路径的文档在归档时更新。
10. 更新受影响的项目分册、交接及 CHANGELOG，记录仍待实测的事项。后续会话从交接和 `openspec list --json` 恢复，进行中的任务用 `openspec status --change <id>` 查询。
11. 检查实际差异和暂存区，把各独立可验收的修改按 Conventional Commits 提交。设计稿或中间可验收成果可在对应步骤单独提交。
12. 按分支策略推送，核对远端提交号和对应 CI。遇阻时记录本地提交、实际失败原因和剩余工作。

简单文案、配置、局部修复与行为不变的重构按根规则选择所需步骤。首次初始化的实际执行与历史证据见[架构审计](audits/INITIAL_ARCHITECTURE_AUDIT.md)。
