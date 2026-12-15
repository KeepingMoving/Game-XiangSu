# 404 室监控档案实施计划

执行 [add-room404-game 第九组](tasks.md)，范围为 room404-zaohua，使用仓库锁定的 Godot 与脚本测试。两幅用户参考图决定画面与节奏。危险提示只能在选择之后出现。

## 关键风险
1. 禁忌的暗示从颜色、位置、焦点或读屏泄露。比较同一路径真假、三行样式、首帧与揭示帧。
2. 临界时限、关窗、重按和失焦让结局重入。冻结后注入动作与时钟，断言时间及档案数不动。
3. 截到黑屏或旧访客。实际渲染对比选前像素，复查重签、旋转和重复结算。
4. 随机访客不齐导致无法退租。第七夜留出八户核对分机，未接完、挂断及重号不计入。
5. 静音、过场跳过或旧版存档会重复落印或误解锁。验证分路、成就去重及旧检查点。

## 9.1 规则
先运行 tests/cctv.tscn 覆盖未接线时的失败。实现 autoload/EndingDatabase.gd 与 GlobalState.trigger_ending(ending_id, in_game_time)，RuleNotebook 管理档案。scripts/peephole_dialog.gd 和 scripts/lease/appliances.gd 处理回应和电话，离开四台视线即归零。逐条核对六个真实行为和重签后的可用状态。

## 9.2 询问
tests/captions.tscn 保持八人、三变体、各画幅和重读测试。scripts/ui/interview.gd 沿用原眼和按键，新增回应选择。scripts/main.gd 映射按键，并在网页加载阶段建立不提交动作的排印预览。字型子集以 Adobe 官方简中 OTF 生成，核对用字和许可。

## 9.3 监控
tests/cctv_inputs.tscn 从视口发事件，核对截图、重试和按钮。scripts/ui/hud.gd 管理快照并挂载 scenes/ui/EndingScreen.tscn，scripts/ui/EndingScreen.gd 负责排版，着色器处理显像。验证过载、离场、中断与盖章音效，并在手账、查房和拨号视图核对入口。

## 9.4 验证
运行 tools/room404/verify_lease.ps1 -Graphics、openspec validate add-room404-game --strict、干净导入及桌面、Web 导出检查。在仓库外留存截图、片段与测量，交接列明设备边界。复验中补充整页字号、切页松手、正常与中断时的焦点丢失、显像管实射线、开门前进度和冷启动 Web 音轨。按实测证据关闭任务，实体设备和发行复核仍归原有任务。
