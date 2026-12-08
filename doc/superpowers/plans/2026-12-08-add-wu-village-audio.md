# 吴家村 0.5 视听计划

[OpenSpec](../../../openspec/changes/add-wu-village-audio/specs/wu-village-audio/spec.md) · [任务状态](../../../openspec/changes/add-wu-village-audio/tasks.md)

1. 用 M3 回归底座添加失败测试，区分两条时钟通知、普通回执、静音与字幕冻结。在真实事件入口观察新提示到达。
2. 在专用音频目录实现并复现短音效、风声循环以及声音清单。世界声音组件仅消费资源、角色位置与游戏状态。逐项检验音量、暂停、焦点、夜间和重新进入。
3. 在会话时钟提交停运通知。HUD 新增非交互广播部件，与普通回执独立计时。旧事件条件、移动和档案字段保持原义。
4. 核对实际 Windows 录音和图形窗口，运行规则、旧玩法、新流程与触控；导出两平台，在 Windows 解压包验证正常入口与结局再开。
5. 素材来路、启动方式、Change ID、签名验证与 Android 真机待项随独立提交交接。
