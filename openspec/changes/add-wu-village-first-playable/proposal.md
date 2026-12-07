# Proposal

## Why

《吴家村生存指南》需要用同一局里的守规路线与可补救的违规路线，验证玩家能否看懂规则、主动试探、从反馈理解后果并愿意重开。当前通用工程已经可以导入，首个玩家入口及玩法尚待实现。

## What Changes

- 接通原生单机主入口。玩家从村委服务点/车站出发，可到小卖部送报赚车费，购票、乘车离开并再次开始。
- 开放甘蔗地的明确违规选择，加入可逃脱的吴大爷追捕、独立欠款、事故回执及归还甘蔗道歉。截止时间与乘车资格有可见反馈。
- 用真实体素街口、暖色光照及纸本像素 HUD 验证识别、交互和反馈。Windows 键鼠与 Android 横屏触控共用同一村庄与规则。
- 完整村庄、余下事件和三类结局的去向记录在[首个切片评审稿](../../../doc/design/wu-village-v1.3/first-playable-review.md)；本变更覆盖首个可玩切片。

## Capabilities

### New Capabilities

- `wu-village-run` — 单局起点、委托与经济、甘蔗事故及追捕、车站结算、重开。
- `wu-village-controls` — 第三人称世界操作、两端输入、界面门控和焦点恢复。

### Modified Capabilities

无。使用既有 `project-validation` 规范验证配置后的主入口。

## Impact

变更触及 Godot 主入口、村庄场景、输入和相机、单局规则、HUD 与运行资源、原生导出预设及相关回归。沿用固定引擎、Compatibility、GDScript 和现有工程检查。当前阶段为方案审阅。
