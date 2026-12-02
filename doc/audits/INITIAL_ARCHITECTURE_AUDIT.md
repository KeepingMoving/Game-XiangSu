# 《像素》初始架构审计

审计日期为 2026-12-02。检查对象是 KeepingMoving/Game-XiangSu 的 Windows 工作副本，起始 HEAD 与远端 main 均为 `40565646bb07f01d2c7f5acdc116e2f88f9b5974`。审计先读取本机未跟踪的源文件，在独立副本运行原始工程，然后才引入治理文件。

## 基线文件与历史

```text
Game-XiangSu/
├── .gitattributes     Git 已跟踪
├── README.md          两行项目名和说明
├── doc/               本机空目录
└── 像素/              本机已有，初始远端未登记
    ├── .editorconfig
    ├── .gitattributes
    ├── .gitignore
    ├── icon.svg       995 字节，最大的原始工程文件
    └── project.godot
```

`git status --short --branch --untracked-files=all` 显示上述五个未跟踪文件，`git ls-tree -r -l HEAD` 只列出根 .gitattributes 和 README.md。`git log -5 --oneline` 仅有 Initial commit，`git branch -avv` 与 `git ls-remote --symref origin HEAD refs/heads/main` 指向 main。经项目所有者确认，五个工作文件原样单独登记于 `5c38c5d98f69636b55b0ee8972fcb588d016c99b`，推送后已核对远端 SHA。工程规则、Godot 插件、第三方运行依赖、资源锁定清单、CI 和测试均未出现在起点版本。

## 模块、状态与实际依赖

```mermaid
flowchart LR
    Editor[Godot 编辑器] --> C[像素/project.godot]
    C -->|application/config/icon| I[res://icon.svg]
    I --> T[纹理导入器]
    T --> M[icon.svg.import]
    T --> B[.godot/imported 缓存]
    Run[默认运行] --> S{配置了 main_scene}
    S -->|初始值为空| E[报告缺主场景]
```

| 检查对象 | 证据与结论 |
|---|---|
| 配置与渲染 | [project.godot 第 9–30 行](../../像素/project.godot#L9)声明格式 5、项目名、4.7 与 GL Compatibility、canvas_items / expand、Jolt、桌面及移动 gl_compatibility。Windows RenderingDevice 设置单列为 d3d12。初始 headless 样本未采集 GPU 后端或帧时，图形编辑器的后续观测见下文“交付复验”。 |
| 场景与脚本 | 遍历原始资源根只找到表中的五个文件；.tscn、.scn、.gd、.cs、.tres、GDExtension 和 addons 均为零。配置中没有 run/main_scene、autoload、editor_plugins 或自定义 input 段。生产开发语言待定。 |
| 游戏循环与状态 | 没有可实例化场景、游戏状态或玩家输入处理者。无生产函数、Autoload、事件连接、异步任务及跨场景数据流可供追踪。目前唯一可验证的资源生命周期是图标从原稿、导入设置到可载入纹理的过程。 |
| 代码质量 | 原始工程无生产代码。代码重复、巨型函数、循环依赖、全局可变状态及高频硬编码均无实现样本。物理、音频、场景切换和性能评价留到第一个可运行切片。 |
| 资源治理 | 原有[工程忽略规则](../../像素/.gitignore)涵盖 .godot/ 和工程内 android/。原始工作集无大型二进制、签名材料或 LFS 配置。原图标依赖从属资源的路径可直接检查。 |
| 测试、可观测性 | 原始仓库无测试脚本、CI 或测试历史。编辑器导入和默认运行用了同一引擎，结果不同，见下表。 |

## 实际命令与输出

复现时在 PowerShell 7 中用 `$env:GODOT_BIN` 指向官方 Windows 控制台版，`$baseline` 指向只含五个原始文件的副本。导入与启动分别留存标准输出；此处保留能区分结果的原文。初次启动工作与工程调整隔离。

| 命令 | 观测 |
|---|---|
| `& $env:GODOT_BIN --version` | `4.7.2.stable.official.ed1daf0bf` |
| `& $env:GODOT_BIN --headless --path $baseline --import` | 退出 0。日志包含 `reimport \| icon.svg`、`[ DONE ] reimport`，产生 icon.svg.import 和缓存纹理。 |
| `& $env:GODOT_BIN --headless --path $baseline --quit-after 5` | 输出 `Error: Can't run project: no main scene defined in the project.`。本机进程随后持续等待，由审计终止此次副本的进程。观察到的 -1 是终止后的状态。 |
| `./tools/check_project.ps1 -AllowEmptyProject` | 加入治理工具后输出 `PROJECT_CHECK scenes=0 resources=1 main=0`，随后报告 `IMPORT PASSED / SMOKE BLOCKED`。 |
| `./tools/check_project.ps1` | 原工程严格检查返回 `MISSING_MAIN_SCENE`，检查器在启动子进程前明确发现缺项。 |
| `./tools/test_project_check.ps1` | 输出 `PASS 7 project validation cases`。有效入口的正例来自测试夹具。语法错误、运行期错误和失效图标均在相应步骤触发失败。 |

## 发现与优先级

P0 表示数据安全或交付灾难，P1 阻塞当前关键路径，P2 影响复现及维护，P3 是后续触发条件。审计范围内未发现 P0。

| 编号 | 等级／性质 | 证据和影响 | 处置及退出条件 |
|---|---|---|---|
| A1 | P1 · 已验证基线缺口 | 远端初始树只有两个文件，新克隆无法导入本机工程。 | 已在独立提交登记原始源文件，保留远端历史。新检出须能重新导入图标。 |
| A2 | P1 · 已验证产品阻塞 | [project.godot 的 application 段](../../像素/project.godot#L11)没有 main_scene，默认启动确实出错。影响 F5、玩家启动及真实 Smoke Test。 | 入口待第一项获批玩法建立。[检查驱动](../../tools/check_project.ps1)以 `MISSING_MAIN_SCENE` 复现缺项。验收需严格启动通过并实际完成一次约定交互。 |
| A3 | P2 · 已验证验证缺口 | 起点没有检查器。Godot 夹具还复现了运行时输出 ERROR 但进程自然退出 0 的情况，单看退出码会漏报。 | 驱动函数 [Invoke-Engine](../../tools/check_project.ps1#L23)同时读取诊断、退出码和超时；[夹具](../../tools/test_project_check.ps1)验证该失败可被拦住。 |
| A4 | P3 · 条件风险 | 工程 .gitignore 第 3 行忽略整个 android/。如以后维护自定义 Android 模板，其源码可能被忽略。 | 开始自定义 Android 导出时再按实际文件缩小规则并在干净检出测试。 |
| A5 | P3 · 工程建议 | 有效功能负载、目标设备和交互规格均为空，缺乏建立性能预算和选择玩法框架的依据。 | 在首个切片上记录设备、帧时间和输入效果后决定是否增加依赖。 |

## 目标架构、阶段和回退

保留原有资源根。首个玩法由入口场景组合输入、规则和表现，规则持有自己的状态；细节及依赖方向见[总体架构](../03_ARCHITECTURE.md)。工程检查与生产程序分属仓库级工具和资源根。本轮增加的命令与回归具体验收见[测试分册](../08_TESTING_SPEC.md)。

1. **工程复现。** 固定引擎、保留 UID／导入设置、建立本地和 CI 检查；以干净检出、正式规范及失败夹具为验收。配置兼容性按原始五文件比较。
2. **首个可玩入口。** 产品确认目标和输入后，新变更登记单场景验收，配置主入口并移除 CI 空工程选项。在编辑器、严格入口和实际输入三种条件下通过。
3. **实机与扩展。** 在代表设备测得帧时间、场景切换并记录输入和视听表现。只按已出现的职责边界拆分模块，兼容性或公共接口发生改变时先做 ADR 和回归。

工程治理可用普通回退提交单独撤回。若要回到未经治理的资源树，可在独立工作目录检出 `5c38c5d` 并重新导入；不要在含未提交工作的目录中覆盖文件。本轮没有存档或网络格式迁移。适用下一阶段的验收条件见[路线图](../10_ROADMAP.md)。

## 交付复验

工程实现与 CI 修复汇合在 `16837e69251035a848bdbae10899ed6a4bcdbeba`。从 GitHub 的 main 全新克隆，首次导入后工作树干净。Windows 实测 7 项工程夹具通过，89 个本地文档链接可解析，规范严格校验为 1 passed、0 failed。另用临时 Git 仓库验证断链、误跟踪的日志和合成私钥标记均被拒绝。

在隔离工程副本执行 `& $env:GODOT_BIN --editor --path $copy --quit-after 30`（本次使用窗口版）。编辑器正常退出，图形日志记录 `OpenGL API 3.3.0 NVIDIA 566.26 - Compatibility`，设备为 NVIDIA GeForce RTX 4060 Laptop GPU。此记录覆盖编辑器图形初始化。游戏画面、音频、操作手感和帧时间仍待首个主场景。

Ubuntu 24.04 的推送工作流成功完成了引擎下载校验、导入、夹具、正式规范和干净工作树检查。[GitHub Actions 验收记录](https://github.com/KeepingMoving/Game-XiangSu/actions/runs/46852364170)

## 按首次任务复核（2026-12-02）

本节区分首次交付的记录、后续补齐的规范和仍需产品条件的验收。复核起点为远端 main 的 `901b919`。本机使用 PowerShell 7，从该提交全新克隆到独立目录。当前树和可见 Git 历史均只找到根 AGENTS.md，未发现历史 CLAUDE.md 或 CODEX.md。

| 首次任务阶段 | 已核对的交付和证据 | 适用范围及剩余条件 |
|---|---|---|
| 一、现状和运行基线（§01、05） | 本页保留原始树、配置与依赖图、完整引擎版本、导入和启动命令、故障文件、优先级及回滚方案。原始五文件另存于 `5c38c5d`。 | 已复现图标导入及默认启动受阻。原项目无场景、脚本、Autoload、玩法事件和测试历史可供执行。 |
| 二、工程规范（§02–04、07–11、16–17） | 根规则列出 15 项属性、11 条原则、决策优先级及实时性能取舍。这次补全局部规则继承、行为不变的重构、设计和计划审阅、按编号串联的协作流程及禁止行为。[根规则](../../AGENTS.md) · [工具和协同流程](../00_PROJECT_BRIEF.md) | 框架可被 Codex 发现。首次设计及计划的用户审阅缺少可追溯记录，详见下文。 |
| 三、文档和路线（§05–08、15） | 文档导航可到达 00–11 分册、工程验证模块、审计和交接。路线图给出下一阶段的进入、验收及回滚条件。[文档导航](../README.md) · [工程验证模块](../modules/PROJECT_VALIDATION.md) · [路线图](../10_ROADMAP.md) | 已有模块按实际接口建档。首个玩法、目标设备与性能预算为 TBD，未产生需要单独编写的 ADR。 |
| 四、工具和质量门禁（§12、14） | 仓库内有资源归属和换行规则、固定版本、headless 导入、资源载入、严格启动、夹具与可执行的 GitHub Actions。[验证命令](../08_TESTING_SPEC.md) · [工作流](../../.github/workflows/validate.yml) | 原始最大素材为 995 字节的 SVG，尚无引入 LFS 的实际需求。生产脚本出现后再评估玩法单测与独立 lint 工具。 |
| 五、验收、版本及交接（§13、15–16、18） | 原始文件、治理、CI 修复和验收分次提交。复核点从 GitHub 干净克隆，在 Windows 实际跑过导入、严格入口和 7 项回归，运行后工作树干净。对应提交的 Linux CI 成功。[复核起点工作流](https://github.com/KeepingMoving/Game-XiangSu/actions/runs/46855525586) · [交接入口](../11_CODEX_HANDOFF.md) | 生产严格启动为 Blocked。可运行的正例来自隔离夹具。画面、手感、音频和真机帧时需首个可玩场景及目标设备。 |

**第 03 节的 14 项核对位置。** 根规则开头及“工作入口和信息归属”涵盖 1–3（目标、Godot 运行、目录与索引）。“工程属性与决策原则”和“设计、代码与资源”涵盖 4–6（模块依赖、Godot 约定、命名质量）。“按影响选择流程”涵盖 7–9（两框架协作、功能、缺陷与重构）。“验证、版本和交接”及“完成标准与禁止行为”涵盖 10–14（测试与性能、Git、文档交接、完成标准、禁止行为）。本次逐项核对了规则覆盖。代码是否遵守这些规则，须在各项变更中评审。

**第 04 节的安装与发现。** `codex plugin list --json` 显示 Superpowers 7.0.1 已安装且启用，Codex 的 `plugin/read` 返回 15 个 Skill，需求点名的 11 个全部存在。`openspec --version` 返回 2.2.0。在本仓库查询 Codex 的 `skills/list`，7 个 OpenSpec Skill 均为 `repo` 且已启用。仓库共享的是 OpenSpec 生成的项目级技能。两类 Skill 有不同发现入口，复核按名称和作用域分别核对。首次编号 `establish-engineering-baseline` 的 7 项归档任务全部勾选，正式规范含 2 条要求、5 个场景，`openspec list --json` 返回零个活动变更，`openspec validate --all --strict` 结果为 1 passed、0 failed。[归档任务](../../openspec/changes/archive/2026-12-02-establish-engineering-baseline/tasks.md) · [正式规范](../../openspec/specs/project-validation/spec.md)

**历史流程缺口。** 首次交付留存了 OpenSpec 提案、技术设计、增量规范、任务和 CI 结果。能核实的单独用户授权是将五个原始文件原样纳入 Git。首次 Superpowers 设计稿、实施计划交由用户审阅的独立记录，以及提案与正式进入实施之间的单独确认记录，均未找到。后续复核只证明复核当时的结果。今后按项目简报记录适用的审阅与实施决定，并由任务编号关联测试证据。

**正式场景的补充实测。** 在上述干净检出的隔离工程中，已有场景但缺入口在默认严格模式下返回 `MISSING_MAIN_SCENE`，与 7 项回归中初始化模式的失败对应。把夹具的默认场景改成在 `_ready()` 里调用 `get_tree().quit(17)`，检查器报告 `main scene failed (exit 17)`。让该回调等待 20 秒并设置 `-TimeoutSeconds 8`，检查器在入口阶段报告 `main scene timed out after 8 seconds.`。这些用例复核了校验程序对非零退出和超时的处理。

### 对原验证工具的独立代码复审

审查起点为 `901b919`。原有 7 个夹具通过后，独立复审又通过受控输入复现下列缺陷。流程文件的补充提交为 `6ffbe4f`。以下记录属于本轮修复。

| 优先级 | 修复前的可复现结果 | 修复与回归 |
|---|---|---|
| P1 · 主场景错误漏报 | 关闭 `application/run/disable_stderr` 对应的输出通道后，场景调用 `push_error()`、引擎退出 0，严格检查误报成功。关闭 stdout 又会使正常工程缺少探针结果。 | 探针恢复自己的输出。需要捕获被屏蔽的错误时，在独立副本启用诊断并从引擎配置的主入口启动，检查原始配置哈希。正常 stdout 打印以 `ERROR:` 开头的文本也有通过用例。[驱动 Invoke-Engine](../../tools/check_project.ps1) · [资源探针](../../tools/check_resources.gd) |
| P2 · 平台设置 | 只设 `run/main_scene.windows` 的工程可由 Godot 正常启动，旧探针却报缺入口。仅指定平台图标也会误报。 | 探针读取生效的特性覆盖，分别用仅在 debug 构建生效的主场景和图标验证。[回归夹具](../../tools/test_project_check.ps1) |
| P2 · 导入范围 | 在目录内放置 `.gdignore` 和语法错误的草稿脚本，原生导入与启动成功，旧探针误载草稿。 | 递归扫描遵循目录标记，正常场景的错误脚本仍须触发失败。[资源扫描](../../tools/check_resources.gd) |
| P2 · 管道超时 | Windows 受控子进程在父进程退出后保留输出管道，2 秒时限耗时 7.618 秒且误报成功。 | 进程、stdout 及 stderr 共用单步时限。相同夹具在 2.46 秒报告超时。Linux 专属用例在主场景启动实际辅助进程。[驱动与时限](../../tools/check_project.ps1) |
| P2 · 文档链接 | 原检查器漏掉带标题、空格的断链，把代码示例识别为链接，且在 Windows 上接受大小写错误的路径。 | 用 PowerShell 自带的 Markdown 语法树读取真实链接，按 Git 索引及实际文件核对大小写。8 个隔离 Git 用例同时在本地与 CI 执行。[链接检查](../../tools/check_repository.ps1) · [仓库夹具](../../tools/test_repository_check.ps1) |

修复后，由独立审查者用 Windows 官方引擎重跑 16 项 Godot 回归，并从正常 LF 检出和模拟 CRLF 检出分别跑过 8 项仓库回归。两层覆盖选择了正确主场景，源工程三个配置文件的 SHA-256 保持一致。上述五项复核均通过。引擎修复提交 `9f7b9a8` 的 Ubuntu 工作流也已完成，包含 Linux 专属的辅助进程管道用例。[Ubuntu 验收记录](https://github.com/KeepingMoving/Game-XiangSu/actions/runs/46863667500)
