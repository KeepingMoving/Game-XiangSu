# 10 · 分阶段路线

| 阶段 | 状态 | 进入条件 | 验收与回滚边界 |
|---|---|---|---|
| 工程基线 | Implemented | 确认实际仓库与 Godot 源文件 | 从干净检出完成导入和资源检查，错误可观测，规范可严格校验。工程治理和原始资源可分别按提交回退。 |
| 首个可玩切片的设计 | Implemented | 方案 B 已获实施确认 | [评审稿](design/wu-village-v1.3/first-playable-review.md)记录行为映射和后续阶段。 |
| 首个实际主场景 | Implemented | 从配置的默认入口创建一局 | CI 使用严格入口，Windows 已有可启动预览。[证据](devhandoff/wu-village-first-playable-preview.md) |
| 村中生活 0.2.0 | In Progress | 原试玩和新规则回归均通过 | Windows 版已交付小卖部、搬货、村务与大黄友善路线。待 Android 真机验收。[版本交接](devhandoff/wu-village-local-life.md) |
| 七条村规 0.3.0 | In Progress | 九个 P0 事故入口、三种结局及重开已在 Windows 和规则层验证 | [交接](devhandoff/wu-village-p0-events.md)。Android 真机待验。 |
| 村路引导 0.4.0 | In Progress | Windows 主入口已有六地标与即时事务指引 | 复核 GDD VIS-05、VIS-06、VIS-13。移动端真机待验。[交接](devhandoff/wu-village-navigation.md) |
| 村广播与声场 0.5.0 | In Progress | Windows 主入口具备可区分的世界音效与静音可读广播 | Android 设备的音量和焦点仍待验。[交接](devhandoff/wu-village-audio.md) |
| 结算与 Windows 发布验收 0.6.0 | In Progress | 三结局与事故页、三段录制、1080p 四场景实测 | [Windows 验收交接](devhandoff/wu-village-release.md)。Android 真机和街口样板评审继续待办。 |
| 全村美术与正式规则 0.7.0 | Implemented | 用户认可午后街口并授权推广至正式游戏 | 六处地标、发行包、原规则与档案。[实拍和交接](audits/WU_VILLAGE_PRODUCTION.md)。Android 真机上单独验收。 |
| 双端发布与打磨 | In Progress | 已推进导航、声音和 Windows 发布验收 | 按 GDD 完成美术评审与真机验收。P1 按原设计优先级推进。 |

第一个主场景、角色交互、资源格式或运行平台发生重大变化时，按[协作规则](../AGENTS.md)评估是否需要 ADR。活动任务清单只在对应 OpenSpec 变更维护。
