# 10 · 分阶段路线

| 阶段 | 状态 | 进入条件 | 验收与回滚边界 |
|---|---|---|---|
| 工程基线 | Implemented | 确认实际仓库与 Godot 源文件 | 从干净检出完成导入和资源检查，错误可观测，规范可严格校验。工程治理和原始资源可分别按提交回退。 |
| 首个可玩切片的设计 | Implemented | 方案 B 已获实施确认 | [评审稿](design/wu-village-v1.3/first-playable-review.md)记录行为映射和后续阶段。 |
| 首个实际主场景 | Implemented | 从配置的默认入口创建一局 | CI 使用严格入口，Windows 已有可启动预览。[证据](devhandoff/wu-village-first-playable-preview.md) |
| 村中生活 0.2.0 | In Progress | 原试玩和新规则回归均通过 | Windows 版已交付小卖部、搬货、村务与大黄友善路线。待 Android 真机验收。[版本交接](devhandoff/wu-village-local-life.md) |
| 双端切片与后续扩展 | In Progress | Windows 预览已交，Android 预览已导出 | Android 真机验收，随后补完图鉴、其余事件及终局等里程碑。 |
| 正式村庄 0.3.0 | Implemented | 用户认可午后街口并授权推广 | 六处地标进入正式游戏和普通双端包，Windows 实测。Android 真机与后续剧情各自跟踪。[运行图与证据](audits/WU_VILLAGE_PRODUCTION.md) |

第一个主场景、角色交互、资源格式或运行平台发生重大变化时，按[协作规则](../AGENTS.md)评估是否需要 ADR。活动任务清单只在对应 OpenSpec 变更维护。
