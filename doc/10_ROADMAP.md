# 10 · 分阶段路线

| 阶段 | 状态 | 范围与验收 |
|---|---|---|
| 工程基线 | Implemented | main@5b8e2b3，通用检查、造化平台与导入能力。 |
| 晨练 S | Implemented | [方案 B](superpowers/specs/2026-12-12-add-wu-village-morning-design.md) 获用户确认。Windows 单人键鼠，从牌坊走到广场，交差后可选翻桶、赠礼和重开。固定保底，独立验收，不等于完整 M1。 |
| 试玩走读 | In Progress | 记录未读攻略者找路、收放、观察转身与理解两种数值的过程。先看是否需要指路，是否愿意改变时机重玩。难度、美术、声音和节奏单列。 |
| M1–M5 及扩区 | Planned | [逐项对照表](design/wu-village-v4.1/coverage.md)保留 GDD 各节、两个尺度的地图和后续分期。先补齐 M1，后续范围随实测结果分变更确认。 |

[检查和回滚](08_TESTING_SPEC.md)按独立提交进行，撤回默认入口时一并撤回对应 CI 限定。升级引擎、破坏性接口或持久化迁移先按 D 类给出 ADR 与回退。
