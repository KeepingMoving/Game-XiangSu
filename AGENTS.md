# 《像素》工程协作规则

目标是让人类开发者与 Codex 能在 Godot 编辑器和干净检出上共同开发、验证和交接这款 3D／2.5D 游戏。开始任务先读本文件及目标目录内适用的 AGENTS.md，再沿[文档导航](doc/README.md)读取有关分册。跨会话进度看[交接入口](doc/11_CODEX_HANDOFF.md)。

## 工作入口和信息归属

- Git 根位于本文件所在目录。Godot 的 `res://` 对应 [像素/](像素/project.godot)。引擎完整版本见[版本文件](tools/godot-version.txt)。设置 `GODOT_BIN`，用 `& $env:GODOT_BIN --editor --path ./像素` 打开工程，按[测试分册](doc/08_TESTING_SPEC.md)选择导入或启动检查。
- `doc/` 写设计意图、技术职责、测试入口与交接。游戏代码与资源描述真实实现，测试及实测结果证明行为。正式需求和验收归 `openspec/specs/`，活动变更归 `openspec/changes/<id>/`，历史归 `openspec/changes/archive/`；[CHANGELOG](CHANGELOG.md)记录重要变化，Git 保存实际差异。
- 设计和实现冲突时列出证据，按最近确认的需求协调。功能状态用 Implemented、In Progress、Planned、TBD。只给实际复杂且具专属约束的模块增设局部规则。

## 工程属性与决策原则

所有代码、架构设计和工程决策都要考虑以下属性。**任何局部功能都必须维护项目整体架构和长期可维护性。**

| 工程属性 | 开发与评审时如何判断 |
|---|---|
| 高内聚（High Cohesion） | 同一规则、状态及其修改逻辑集中在负责它的模块。 |
| 低耦合（Low Coupling） | 调用方只依赖所需的公开接口，模块内部变化尽量不波及其他功能。 |
| 模块化（Modularity） | 每个模块有明确的职责、输入、输出和允许的依赖方向。 |
| 可维护性（Maintainability） | 人能从入口找到实现、理解关键约束并定位故障。 |
| 可扩展性（Extensibility） | 增加同类内容时，优先沿已有配置、场景或组件扩展。 |
| 可测试性（Testability） | 核心规则能独立设置初始状态、施加输入并断言结果。 |
| 可复用性（Reusability） | 新增实现前先查找已有组件、资源和工具，核对其行为是否适用。 |
| 可靠性（Reliability） | 关键操作在约定条件下稳定产生预期结果，用回归用例守住已验证行为。 |
| 健壮性（Robustness） | 明确无效输入、失效引用、重复事件和中断时的结果与恢复边界。 |
| 性能（Performance） | 用目标设备上有代表性的场景检验帧时间、输入响应和资源加载预算。 |
| 效率（Efficiency） | 检查高频路径中的重复计算、分配和加载，用实测资源消耗判断优化收益。 |
| 一致性（Consistency） | 遵循已确认的架构、命名、数据和工作流程，影响其他模块的变化同步设计与测试。 |
| 可追溯性（Traceability） | 从变更记录或提交能找到修改原因、受影响的实现、适用规范和验证结果。 |
| 可观测性（Observability） | 关键状态和错误能定位到操作、阶段或资源，日志量与排查需要相称。 |
| 编辑器友好（Editor Friendliness） | 策划、美术和开发者能在 Godot 场景、Resource 或 Inspector 中找到、理解并调整适合开放的参数。 |

通常按 **正确性 → 稳定性 → 架构一致性 → 可维护性 → 可扩展性 → 合理的性能优化** 取舍。实时游戏循环与性能敏感模块结合目标设备的实际预算、最繁忙帧和测量结果权衡，记录取舍对行为和维护成本的影响。[性能测量](doc/09_PERFORMANCE_SPEC.md)

- **SOLID、关注点分离（Separation of Concerns）、单一职责（Single Responsibility）**。按变化原因划分职责，接口只暴露调用者所需能力，替换实现时保持行为契约。
- **DRY、单一事实来源（Single Source of Truth）**。同一条规则或参数由一个明确的所有者维护，其他模块复用实现或读取配置。
- **KISS、YAGNI**。选择能满足当前验收条件的简单实现。引入设计模式或抽象时应能指出它解决的具体问题，避免机械套用和过度设计。
- **组合优于继承（Composition over Inheritance）**。优先组合 Godot 场景、节点与 Resource，保留职责清晰、确有共同契约的继承关系。
- **尽早失败（Fail Fast）、面向可测试性设计（Design for Testability）**。在输入、配置和依赖边界尽早报告明确错误，为正常和失败路径保留可独立验证的入口。
- **渐进式开发（Incremental Development）**。把改动组织成能分别验证、审查和回退的小步。

## 设计、代码与资源

- 入口组装模块并持有其生命周期。纯规则只依赖输入与领域数据，UI 通过公开接口提交意图和读取结果，动画、音效和特效消费已确定的结果。外部服务按需由入口注入。新增依赖先核对[架构](doc/03_ARCHITECTURE.md)和[模块索引](doc/04_MODULE_INDEX.md)。
- 场景、脚本、测试和专用 Resource 按功能就近放置。有实际复用者再抽取共享组件。优先组合、Inspector 参数与具名配置；公共接口约定输入、输出、错误和状态所有者。拆分以职责和可测性为依据。
- 沿用实际技术栈。GDScript 脚本和函数用 snake_case，类和节点用 PascalCase，常量用 UPPER_SNAKE_CASE，信号用描述已发生事件的名称。优先显式类型。物理决策按固定步处理，视觉更新按渲染帧处理；新 3D 功能先记录坐标、单位、相机、输入和碰撞层。
- 明确信号连接、Timer、Tween、异步操作的所有者、取消与释放时机。只有跨场景生命周期经过论证才设 Autoload。拒绝无依据的循环依赖、万能 Manager 和掩盖依赖的全局事件总线。
- 保留可编辑源资源、UID、必要的 .import、共享预设和许可证。移动资源后用引擎载入验证引用。大体积工作产物放本机指定的仓库外工作盘；个人路径、凭据、缓存和导出包留在本机。

## 按影响选择流程

| 类别 | 适用与交付 |
|---|---|
| A 局部改动 | 查影响 → 修改 → 最小验证 → 记录并提交。文案、颜色、局部参数可用此路径。 |
| B 缺陷 | 用 systematic-debugging 复现并定位根因，先写会失败的回归，再做最小修复并验证邻近行为。正式行为变化时更新 OpenSpec。 |
| C 新功能或跨模块 | 先用 brainstorming 明确目标和取舍；以一个 OpenSpec ID 维护 proposal、specs、design、tasks。用 writing-plans / executing-plans 细化和执行，适合独立验证的逻辑用 TDD。实现后审查、对照场景、严格校验、归档和交接。 |
| D 重大调整 | 引擎升级、公共接口或数据破坏性变更、目录迁移和核心重构先在 doc/adr/ 比较方案、兼容性、分期回归和回滚，经确认后实施。 |

Superpowers 负责工程方法。按任务调用 requesting-code-review、receiving-code-review 和 verification-before-completion；隔离、分工和收尾才使用 worktrees、subagent-driven-development 或 finishing-a-development-branch。OpenSpec 负责可追溯的行为和验收，实际 Skill 名称及安装方式见[项目简报](doc/00_PROJECT_BRIEF.md)。Skill 需要独立设计或计划文件时放在 `doc/`，标出同一 Change ID 并从变更中链接，详细内容只维护一处。保留第三方 Skill 原文。

## 验证、版本和交接

1. 开工检查分支、远端、最近提交和暂存区；先识别他人改动。按指标定位性能问题，记录设备、场景、输入、帧时间与采样方法。画面、手感和音频需要实际设备验收。
2. 独立可验收的改动使用 `<type>(<scope>): <description>`，类型取 feat、fix、refactor、perf、test、docs、style、chore、ci、build。复杂提交正文写原因、验证和兼容性。按路径暂存，查看实际 diff 及暂存差异，运行 `git diff --check` 与 `git diff --cached --check`。
3. 低风险变更按现有分支策略正常推送；重大变更或分支受保护时走主题分支和 PR。远端领先先获取并评估，保留历史。推送后核对远端完整 SHA，查询对应 CI。
4. **完成标准**为需求满足、相关场景和资源检查成功、回归与审查有证据、严重错误已处理、分册和 CHANGELOG 同步、适用的 OpenSpec 已验证归档、提交与推送可追溯。中文交付报告按目标、文件、架构、测试、文档、GitHub、已知问题七项说明。未测项、已有失败和推送阻碍逐项注明，阶段性交接写入[交接入口](doc/11_CODEX_HANDOFF.md)。
5. 禁止越权重写、强推、覆盖用户改动、无关重构、擅改公共接口或资源 UID、重复引入框架、放宽断言、隐藏错误、编造结果或用需求文档迁就错误实现。
