# 00 · 项目简报

《像素》暂定为 3D／2.5D 游戏，维护对象是本仓库中的 Godot 工程。首期交付范围是可复现的工程、公开给仓库协作者的开发规则与可执行检查。正式玩法、发布设备和上线范围均为 TBD。

| 项目 | 实测或约定 |
|---|---|
| 工程环境 | 开发机为 Windows。被检出的标准版 Godot 为 `4.7.2.stable.official.ed1daf0bf`，控制台版和窗口版均在同一安装目录。工程入口文件见[原始配置](../像素/project.godot)。 |
| 运行配置 | 编辑器项目名为“像素”。桌面与移动渲染方法字段均为 gl_compatibility，3D 物理设置为 Jolt Physics。 |
| 语言 | 游戏资源根内尚无 GDScript、C# 或 GDExtension。工程检查使用 PowerShell 7 与一份外置 GDScript；生产语言在首个实现变更中确定。 |
| 仓库 | 默认分支 main。仓库根容纳文档和工具，子目录 像素/ 是资源根。 |

## 两套开发工具

**Superpowers** 通过 Codex 官方市场按开发者安装。本机核验版本 7.0.1，技能位于插件清单声明的 `skills/`。新开发机在市场选 Superpowers，也可在有该市场的 CLI 执行 `codex plugin add superpowers@openai-curated-remote`。用 `codex plugin list --json` 核对已安装且启用。项目仓库只保存协作约定。[Superpowers 官方安装说明](https://github.com/obra/superpowers#codex-app)

**OpenSpec** 固定为 2.2.0。保持 Node.js 至少 22.20.0，本次在 24.19.0 上验证。可用 `npm exec --yes --package=@fission-ai/openspec@2.2.0 -- openspec --version` 运行固定版本，或对同一包版本使用独立 npm 前缀并调用其中的 openspec。下面文档里的 `openspec` 都指该版本。首次初始化命令为 `openspec init . --tools codex --scope project --profile core --language 简体中文`。克隆后可直接使用已提交的[项目 Skills](../.agents/skills)及[配置](../openspec/config.yaml)。[OpenSpec 官方仓库](https://github.com/Fission-AI/OpenSpec) · [Codex 技能发现规则](https://developers.openai.com/codex/skills/)

本版本生成入口 `openspec` 及 `openspec-propose`、`openspec-explore`、`openspec-apply-change`、`openspec-update-change`、`openspec-sync-specs`、`openspec-archive-change`。Codex 从仓库目录发现这些 Skills，例如 `$openspec-propose`。正式场景对照与 `openspec validate --all --strict` 在本项目的 core 配置中可执行。
