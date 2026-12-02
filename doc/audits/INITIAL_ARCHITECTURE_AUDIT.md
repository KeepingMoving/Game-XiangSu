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
| 配置与渲染 | [project.godot 第 9–30 行](../../像素/project.godot#L9)声明格式 5、项目名、4.7 与 GL Compatibility、canvas_items / expand、Jolt、桌面及移动 gl_compatibility。Windows RenderingDevice 设置单列为 d3d12。初始 headless 样本未采集 GPU 后端或帧时，图形编辑器的后续观测见本页末节。 |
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
| A2 | P1 · 已验证产品阻塞 | [project.godot 的 application 段](../../像素/project.godot#L11)没有 main_scene，默认启动确实出错。影响 F5、玩家启动及真实 Smoke Test。 | 入口待第一项获批玩法建立。[检查驱动](../../tools/check_project.ps1#L63)复现缺项。验收需严格启动通过并实际完成一次约定交互。 |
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
