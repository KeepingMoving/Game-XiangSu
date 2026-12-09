# 吴家村策划工作台

[先耕地，再钓鱼 · 本轮可点选试玩册](playtest/field-and-fishing.pdf) · [文字试玩](playtest/field-and-fishing.md#f01) · [主持人手卡](playtest/host.md#two-jobs)

本轮从西田的红布桩开始。玩家帮吴大爷带巨犁绕开蔗苗，再沿院口外的北岔到塘岸，向吴建国借竿。先测玩家能否读出犁尖与浮漂、在失手时换个做法。整日版另供自由探索。[两段操作与备选方案](first-day.md) · [整日试玩册](playtest/first-day-player.pdf)

**当前先做第一天。** 从[首日与前 15 分钟体验稿](first-day.md)进入，先验证一个新玩家能不能主动做出选择、看到村民如何回应，并在午后找到想再去的地方。全村档案供查人、查路、查因果。

本轮要回答一个具体问题：游客没来，村民今天原本要办什么事？游客来了，又能亲手把哪件事改变？这里保存核心玩法重构的备选设计、证据与纸面试验。GDD v1.3 仍是已有设计基线，新的事情先记在相关分册。经用户选择后，再把影响的正式设定或行为需求逐项同步。

**阅读这轮作者稿时先选版本。** [GDD v2.1 讨论稿](GDD_v2.1-review.md)直接细化作者提供的 v2.0，包含奶奶喂鸡、二爷领钢卷、土狗偷蔗和鱼塘开席。下面九册保留对现行游戏的盘点与较早的纸测样例。人物、村规和地图的旧编号与 v2 有重叠，跨版本引用须按人物或地点含义核对。

## 从一次委托开始

要从一户人家的生活出发，可读[v2.2 全村生活设定与村落图](living-village/README.md)。它接续作者稿的人名和地点，把平常日、上学、赶集、打烊与中途改道落实到每个人，再用同一天的三个游客视角检查结果。

可以直接对 Codex 说：“用 `$wu-village-creative-director` 比较三种让玩家愿意重访小卖部的玩法。村民有自己的事要办，先做纸面推演。” 如果已经定位到一个问题，例如吴姨拒绝收礼后该做什么，直接找人物策划即可。

| 这次需要解决什么 | 主责 Skill | 写入或交付 |
|---|---|---|
| 核心特色、重大取舍、需要哪些人一起做 | [wu-village-creative-director](../../../.agents/skills/wu-village-creative-director/SKILL.md) | 三个方向、保留与放弃的体验、建议先试的一项 |
| 村里为什么这样生活，异常为什么有例外 | [wu-village-worldbuilder](../../../.agents/skills/wu-village-worldbuilder/SKILL.md) | [世界观圣经](world.md)、[村规](rules.md) |
| 人物在意谁，今天打算去哪，为什么会拒绝 | [wu-village-character-designer](../../../.agents/skills/wu-village-character-designer/SKILL.md) | [NPC 人物档案](characters.md)、[社会关系图](relationships.md)、[日程表](schedules.md) |
| 哪个误会能从行动看懂，谁会把它越帮越忙 | [wu-village-comedy-designer](../../../.agents/skills/wu-village-comedy-designer/SKILL.md) | [喜剧设计圣经](comedy.md)中的铺垫、升级与收场 |
| 谁知道什么，需求、关系和账目如何改变下一步 | [wu-village-system-designer](../../../.agents/skills/wu-village-system-designer/SKILL.md) | 在所涉关系、日程或事件条目附状态转换和无玩家推演 |
| 一个委托怎样错过、干预、反悔和收束 | [wu-village-quest-designer](../../../.agents/skills/wu-village-quest-designer/SKILL.md) | [任务事件库](events.md)里的多条可操作路径与余波 |
| 站在哪里看得见，又从哪里插得上手 | [wu-village-level-designer](../../../.agents/skills/wu-village-level-designer/SKILL.md) | [建筑档案](buildings.md)、[村庄地图](map.md) |
| 这个想法具体在哪里无聊、穿帮或做不起 | [wu-village-design-reviewer](../../../.agents/skills/wu-village-design-reviewer/SKILL.md) | 独立意见、严重度、最小改动与复验条件 |

需要发散新动词时，由主责岗位调用 [gameplay-mechanism-designer](../../../.agents/skills/gameplay-mechanism-designer/SKILL.md)。例如用“改变谁知道一件事”和“改变谁有权使用地方”生成两个不同方向。沿上游说明检索机制表，返回可能改变当前玩家决定的条目，再由项目岗位按本工作台的生活逻辑筛选。涉及视觉制作另接[现有美术主控](../../../.agents/skills/wu-village-art-pipeline/SKILL.md)。

## 动笔前核对哪一种证据

| 问题 | 本轮起点 | 核对入口 |
|---|---|---|
| 哪些是既定设定 | 第三人称、高细节真实几何体素、ART-MASTER-001、Godot、Windows 键鼠与 Android 横屏触控、离线游玩。GDD §4.2 的异常有因果、可预警且可补救 | [GDD v1.3 §1–4、§13–14](../wu-village-v1.3/GDD_v1.3.md)、[视觉母版](../wu-village-v1.3/reference/ART_MASTER_001.png) |
| 现有玩家能做什么 | 正式村庄有六处地标、七条村规、九个 P0 事故、三类结局。已有送报、购物、喂大黄和欠款补救。分辨本局现金、善举与跨局收集档案 | [正式规范](../../../openspec/specs/wu-village-production-world/spec.md)、[单局规则](../../../像素/wu_village/session/village_run.gd)、[正式场景](../../../像素/wu_village/world/village.tscn)、[交付回归](../../audits/WU_VILLAGE_PRODUCTION.md) |
| 重构要满足什么体验 | 村民有与游客无关的生活、需求、目标、关系与行动。玩家可闲聊、送礼、串门、吃饭、帮助、捣乱、围观、挑衅、调解或拒绝。缺席时事件也发展，村民仍有尊严 | 本轮用户指示。将这些动词逐项与实现核对；具体关系、日程、触发阈值和实现方式均可讨论 |
| 什么仍需决策或实测 | GDD §3 将完整生态和群体日程列在 P2。本轮要求探索自主生活；首个居民、事件规模、是否跨局、对原有离村时限的影响均待选择。手机真机操作和持续表现待验 | [GDD 范围表](../wu-village-v1.3/GDD_v1.3.md)、[版本交接](../../11_CODEX_HANDOFF.md)、[双端验收记录](../../audits/WU_VILLAGE_FIELD_GUIDE_UI.md) |

每条记录分两栏。**设定依据**填“基线／本轮已确认目标／讨论稿／待考”，附原文或用户确认。**实现进度**使用 Implemented、In Progress、Planned 或 TBD，并附场景、规则或测试入口。一次纸面演算只证明该初态能推出写下的结果。旧分册与当前正式入口冲突时，保留两个来源，说明本轮采用哪一个和原因。

## 一项重大创意怎样从提议走到评审

1. **写出体验和边界。** 用一句动词描述游客想做什么、村民同时要办什么。参考《星露谷物语》追问“谁在等他”，参考 GTA 追问“路过时能怎样插手”，参考 RimWorld 追问“哪两个状态相遇才出现故事”，参考 Untitled Goose Game 追问“哪个原本正常的动作在新情境里变得好笑”。最后写出只有放在吴家村才成立的原因。
2. **把至少三个方向放在同一初态下比较。** 每项写荒诞动机、好玩假设、玩家亲手做的事、即时可读反馈、持久影响、额外成本，以及一个最快能让它露馅的试验。若三案都只需接单和交差，就重新发散。主责给推荐理由，未选项保留。
3. **选一案做纸面切片。** 交接时给合作者条目 ID、起始时刻、人物所知、位置和对象占用情况。由世界、人物、喜剧、系统、任务、关卡中的相关岗位补齐因果。分别走一遍游客缺席、介入、拒绝或中途改变做法。每一步记下谁推动、什么改变、谁能看到、下一步还剩什么选择。把键鼠与手机输入、读图、触达及时间成本列入纸测。真人觉得好玩仍需试玩证明。
4. **冻结草案并独立送审。** 传入版本、原委托、候选文本、相关基线和成本假设。由另一位未参与该草案的评审者走读，只回传发现和复验条件。可用另一个 Codex 代理或新的独立对话；无法分离作者时标“作者自查，待独立评审”。原作者下一版逐条回应。阻塞项保留退回状态。
5. **记录裁决与影响。** 在负责该条目的分册登记“候选 ID / 版本 / 用户选择或原话 / 日期 / 影响的设定与正式规格 / 仍缺的验证”。沿用旧人物、地标和事件 ID，候选使用独立标识。评审通过可进入下一轮试验。正式设定的替换及后续游戏开发分别由用户确认并沿仓库流程开展。

## 下一次打开项目

先定一个生活矛盾，用事件库的样例表并排推演三个方向，再决定首个切片。各分册只维护自己的事实，其他分册引用其条目。复核或升级第三方资料时，见[七库取舍、兼容性与试跑记录](audit.md)。
