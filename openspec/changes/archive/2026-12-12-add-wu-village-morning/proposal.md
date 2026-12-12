# Proposal

## Why

玩家能否把吴大爷眼中的日常小事当成自己的笑话，还愿意为他怎么看自己再玩一次？在扩建 68 栋楼之前，先用一卷三吨的晨练器材和一只垃圾桶检验这个问题。

## What Changes

- 提议在通用基线上新增 Windows 键鼠第三人称体素试玩，从南牌坊走到老槐树，把钢卷送回吴大爷身边，交差后可直接结束或试一次翻桶。
- 提供三种接话、一次明示保底的免费首抽、蛇皮袋收放、回赠冰棍、目击与改口、结算和干净重开。选项的台词、好感、物品和口碑分别可查。
- 用真实游戏镜头检验 210 m 引导、近景准星、钢卷和村民朝向、结果可读性及帧时间。保留原地图尺度。首切只验这一段，其他任务和完整 M1–M5 [分期验收](../../../../doc/design/wu-village-v4.1/coverage.md)。
- 方案 B 与首抽保底于 2026-12-12 获用户确认，按同一编号实施。未申请修改存档、公共接口、引擎版本或造化插件。

## Capabilities

### New Capabilities

- `wu-village-morning`：初到老村的晨练委托、吴大爷对玩家的即时反应与可重复的体验终点。

### Modified Capabilities

无。现有 `project-validation` 的启动语义保持不变。

## Impact

计划影响 `像素/project.godot`、`res://village/`、`res://data/`、Windows 导出预设、默认入口 CI 与玩法回归。使用工程已有工具，玩法不依赖平台服务。关联[审阅稿](../../../../doc/superpowers/specs/2026-12-12-add-wu-village-morning-design.md)、[技术设计](design.md)、[验收增量](specs/wu-village-morning/spec.md)、[任务](tasks.md)和[计划草案](../../../../doc/superpowers/plans/2026-12-12-add-wu-village-morning.md)。试玩从 [Morning](../../../../像素/village/morning.tscn) 启动。
