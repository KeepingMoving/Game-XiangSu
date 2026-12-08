# 策划 Skill 选型与兼容性记录

核查日期为 2026-12-08，项目设计资料基线为 `5cd3c95`。选型依据是能否补足本项目的实际策划工作、产物能否接入[九个分册及分工](README.md)，以及在离线游戏、Godot 和双端约束下是否值得维护。固定提交链接用于复核；后续更新时重新核对许可证、文件差异、工具调用和下面的纸测。

## 七个上游项目

| 仓库及许可 | 实读内容、依赖与取舍 |
|---|---|
| **Donchitos / Claude-Code-Game-Studios** · [MIT](https://github.com/Donchitos/Claude-Code-Game-Studios/blob/abc0de79d6ceb0b5d7aa693945849b3937afbe6a/LICENSE) | [创意总监](https://github.com/Donchitos/Claude-Code-Game-Studios/blob/abc0de79d6ceb0b5d7aa693945849b3937afbe6a/.claude/agents/creative-director.md)处理愿景冲突，[世界观角色](https://github.com/Donchitos/Claude-Code-Game-Studios/blob/abc0de79d6ceb0b5d7aa693945849b3937afbe6a/.claude/agents/world-builder.md)检查玩家能接触到哪些设定。[创意发散](https://github.com/Donchitos/Claude-Code-Game-Studios/blob/abc0de79d6ceb0b5d7aa693945849b3937afbe6a/.claude/skills/brainstorm/SKILL.md)和[设计评审](https://github.com/Donchitos/Claude-Code-Game-Studios/blob/abc0de79d6ceb0b5d7aa693945849b3937afbe6a/.claude/skills/design-review/SKILL.md)给出岗位交接思路。原 Agent 指定模型、工具、记忆等宿主字段，评审用 Claude Agent、AskUserQuestion、路径变量和 Bash hook。本项目重写为三案比较、分册交接、独立代理读稿和用户裁决；只安装项目版本。 |
| **qiuaoru-coder / game-design-agent-skills** · [MIT](https://github.com/qiuaoru-coder/game-design-agent-skills/blob/29e8c759ca26c6bd4f337744b647dc728bf322b6/LICENSE) | 安装 [gameplay-mechanism-designer](https://github.com/qiuaoru-coder/game-design-agent-skills/tree/29e8c759ca26c6bd4f337744b647dc728bf322b6/gameplay-mechanism-designer)。283 条机制可按状态域、作用位置和因果链检索，适合总监或系统策划卡在同一种解法时调用。Markdown、TSV 与 Codex UI 元数据，检索可用 rg，运行无需服务或游戏引擎。[现实校验](https://github.com/qiuaoru-coder/game-design-agent-skills/tree/29e8c759ca26c6bd4f337744b647dc728bf322b6/game-design-reality-check)和[目标审查](https://github.com/qiuaoru-coder/game-design-agent-skills/tree/29e8c759ca26c6bd4f337744b647dc728bf322b6/game-gmt-review)与项目评审重叠，留在上游。机制资料原作者为六边形老闪（张鹏）；维护者在[第三方说明](https://github.com/qiuaoru-coder/game-design-agent-skills/blob/29e8c759ca26c6bd4f337744b647dc728bf322b6/THIRD_PARTY_NOTICES.md)中记录了授权，随包保留原署名。 |
| **myshenoy / skills-open-source** · [MIT，Matt Struble](https://github.com/myshenoy/skills-open-source/blob/0c321175433804913ef8d2909924601924771864/LICENSE) | 这是 mattstruble/skills 的派生库。[人物自主性](https://github.com/myshenoy/skills-open-source/blob/0c321175433804913ef8d2909924601924771864/game-narrative/references/npc-agency.md)问居民有无独立议程及拒绝理由；[机制设计](https://github.com/myshenoy/skills-open-source/blob/0c321175433804913ef8d2909924601924771864/game-design/SKILL.md)区分规则深度与复杂度。[关卡 Skill](https://github.com/myshenoy/skills-open-source/blob/0c321175433804913ef8d2909924601924771864/level-design/SKILL.md)侧重动作／射击遭遇。Markdown 与相对参考可读，原文会转交其它泛用 Skill。项目人物岗用居民自己的义务和知情范围推演，关卡岗从店铺开闭、生活动线和相遇位置切入。 |
| **rondorkerin / gamestack** · [MIT](https://github.com/rondorkerin/gamestack/blob/0419358df31455e63820bdd89f3c5b446665f604/LICENSE) | [涌现设计检查表](https://github.com/rondorkerin/gamestack/blob/0419358df31455e63820bdd89f3c5b446665f604/plugins/gamestack/skills/systemic-emergent-design/CHECKLIST.md)可按需参照，用于检查规则组合与可感知反馈。[流程总控](https://github.com/rondorkerin/gamestack/blob/0419358df31455e63820bdd89f3c5b446665f604/plugins/gamestack/skills/game-design-process/SKILL.md)依赖 shell、Claude 插件根目录、引擎路由和自有文档树。本项目使用现有 Godot 证据与工作台，保留检查表链接。 |
| **jamescockburn47 / game-development-skills** · [固定提交树，未找到明确许可](https://github.com/jamescockburn47/game-development-skills/tree/cf5aaa146f18b325dbea4226bf91af43783f9012) | [证据驱动策划](https://github.com/jamescockburn47/game-development-skills/blob/cf5aaa146f18b325dbea4226bf91af43783f9012/skills/evidence-led-game-development/SKILL.md)优先验证最大不确定性，[开放世界流程](https://github.com/jamescockburn47/game-development-skills/blob/cf5aaa146f18b325dbea4226bf91af43783f9012/skills/open-world-game-development/SKILL.md)检查玩家离开再返回的世界状态。工具含 Python 离线 HTML 审批流程。固定树缺少明确再分发授权，仅读和链接。 |
| **ncdlek / game-dev-agent-skills** · [MIT](https://github.com/ncdlek/game-dev-agent-skills/blob/20d63af5f6374f9b7d5a41caf501d8d443c9b100/LICENSE) | [任务架构](https://github.com/ncdlek/game-dev-agent-skills/blob/20d63af5f6374f9b7d5a41caf501d8d443c9b100/skills/game-quest-narrative-architect/SKILL.md)检查角色缺席、时序颠倒与分支汇合后的差别。[验证器](https://github.com/ncdlek/game-dev-agent-skills/blob/20d63af5f6374f9b7d5a41caf501d8d443c9b100/skills/game-quest-narrative-architect/scripts/validate_quest_graph.py)依赖 Python 与专用任务 JSON，[AI 设计岗](https://github.com/ncdlek/game-dev-agent-skills/blob/20d63af5f6374f9b7d5a41caf501d8d443c9b100/skills/game-ai-behavior-architect/SKILL.md)面向战斗 AI。项目任务岗用同初态推演检查合流差异，直接消费现有分册。 |
| **danjdewhurst / story-skills** · [MIT](https://github.com/danjdewhurst/story-skills/blob/5176568c8e49c3b6c83f21ee1e6983970f6023ad/LICENSE) | 有 [Codex 插件清单](https://github.com/danjdewhurst/story-skills/blob/5176568c8e49c3b6c83f21ee1e6983970f6023ad/.codex-plugin/plugin.json)。[人物管理](https://github.com/danjdewhurst/story-skills/blob/5176568c8e49c3b6c83f21ee1e6983970f6023ad/skills/character-management/SKILL.md)追踪双向关系与每个人知道的事，[互动小说](https://github.com/danjdewhurst/story-skills/blob/5176568c8e49c3b6c83f21ee1e6983970f6023ad/skills/interactive-fiction/SKILL.md)处理分支与回合。章节、story.md 和维护约定服务于小说，附带 CLI 使用 Node 18+。项目人物与任务岗用事件、时窗和目击关系表达同类问题。 |

## Codex 兼容性

| 检验 | 观察结果 |
|---|---|
| 入口与格式 | 八个项目岗位分别用 skill-creator 初始化，带中文界面和显式调用示例。对八个岗位与上游机制工具逐个执行 skill-creator 的 `scripts/quick_validate.py`，9/9 通过。PyYAML 只供校验用。 |
| 本机真实发现 | 用当前项目绝对路径向本机 Codex app-server 发出 `skills/list`（强制重新加载），九项均返回 `scope=repo`、`enabled=true`，路径均在本项目 `.agents/skills/`。在此项目的下一轮对话可以直接输入 `$wu-village-creative-director` 等名称。 |
| 上游文件完整性 | 将 11 个技能文件以及根 LICENSE、THIRD_PARTY_NOTICES.md 与固定提交的 Git blob 逐个比对，13/13 一致。八个本地岗位以项目内 Markdown 运作，没有 Claude hook 或上游 CLI 的运行依赖。 |

## 行为试跑

**五岗交接。** 独立代理实际读取世界观、人物、喜剧、系统与关卡五个 Skill，用 v0.1「长凳上的湿账页」推演游客办完事回来撞见大爷挡风。它找出了两个会让分支失真的问题：合起湿纸原本已经腾出座位，收纸与回田若同时结算也会使回田分支消失。v0.2 增补“叠印后重新揭开摊满”的可见动作，并明确大爷先决定是否回田、吴姨后收纸。核对实现后修正了 E05 的天色描述和普通业务面板的时钟边界。树下长凳与切磋告示在地面约相距 0.73 米，手机选纸的误触风险仍待实测。[事件修订](events.md) · [日程](schedules.md) · [长凳锚点](../../../像素/wu_village/art_review/street_world.tscn) · [告示锚点](../../../像素/wu_village/production/production_world.tscn)

**从委托到送审。** 另一位代理使用创意总监、任务编剧与机制工具检索 H259 和 H271，提出让居民先腾出手、改变谁收到哪句话、异步保管茶具三个方向；冻结 A 案，含缺席、帮助两端、拒绝、半途松手五条路线。[送审稿与推演](trial.md)

**独立评审结论：A 修改后复审。** 未参与起草的第三位代理读取原委托、冻结 v0.1、独立评审 Skill 与现有规则。它保留了两人都想替邻居省一趟的动机，也认可三个方向分别改变时间、知情者和物件归属。以下问题仍在送审稿上开放，用户尚未作产品选择。

| 影响与可复现场景 | 最小修改与复验条件 |
|---|---|
| 阻塞：17:06 扶桌约六个有效秒，17:07 桌已扎好，吴姨要到 17:09 才出发。游客再次点桌，或转身跑去帮另一端，主持人需要现场决定哪次作数 | 只补阵风和承诺的结束条件，不增加新系统。让两名主持人从同一初态分别推演同端重复、松手再帮、换端帮忙，比较出发时间、承诺人与器物所在位置 |
| 阻塞：17:14 吴姨若已到田头，持报游客仍能到柜台。现有柜台把吴姨同时作为说话人、收报人和卖货人 | 给临时离柜安排一个玩家看得见、能兑现的收报或接待方式。给原试验加一张持报游客卡，检查两个地点看见的人和报酬结算次数。[柜台实现](../../../像素/wu_village/ui/local_life_panels.gd) |
| 复玩与吴家村特色偏弱：两个成功分支最后都喝同一壶茶；出发到抵达约 30 个有效游戏秒，跟着走的人缺少新选择 | 让喝茶地点改变一件与守田或柜台交账有关的后续事务。遮去姓名和对白，再请观察者解释为什么愿意换一头帮 |

棋盘可先验证角色位置、携带物与失约后果。两条实际路线的通行时间、玩家能否看懂角色意图、双端是否顺手、真人觉得好不好笑仍须后续试玩。这次验收覆盖 Skill 的发现、调用和纸面产物，游戏版本仍沿用 0.7.2。
