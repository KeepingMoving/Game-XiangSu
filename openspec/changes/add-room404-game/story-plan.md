# 蓝色复写纸 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**目标**　让 04 号在一间 8 米见方的出租屋里，靠七天的生活和证据争回押金与他人的姓名。
**架构**　沿用 room404-zaohua 的场景对象和表现接口，独立实现剧情判定与存档，旧租约保留入口。角色可独立验收，故事、场景接线和版本验证由主开发者连续完成。
**技术**　Godot 4.7.2 Compatibility，GDScript，Windows、横屏 Web 与 Android。
**规范**　[故事变更](specs/room404/spec.md)，[设计](design.md)和用户的 300_gdd.md 布局对齐终稿。

## Global Constraints

只在当前 feat/room404-lease-v5 工作。保留旧存档、第一人称、四格持物、门内空间。禁止提交临时文件、个人路径或凭据。只改各自路径，同目录包含 .gd.uid。测试产物放指定 E 盘任务目录。使用隔离存档。

## Review Focus

- 镜面的清晰度和反转、侧面发型及错手。近远处、低画质和有无持物对照。
- 存档读写和中断，跨夜线索不能回退或赠送。
- 倒计时、触控误点、禁忌前泄露与投机重入。
- 正常调查能走完主线，门后未核对的证据不计入。
- 结局判定和隐藏成就对多周目的隔离。打包后验证资源齐全。

---

### Task 1: 04 号的立体角色与镜面

在 room404-zaohua/scripts/apartment/looking_glass.gd 和同目录 tenant_model.gd 实现一套可复用的有设计感的精细 3D 主角。独立实测入口 tests/tenant.tscn 与 tests/tenant.gd。其余文件由主开发者负责。主角是原创的二十多岁中国男性，求职青年，清俊、英气、修长结实，黑发蓬松偏分碎刘海，深棕色有神双眼与自然眉骨，利落下颌，高鼻梁，干净无须无眼镜，深青短夹克、象牙色衬衫、一颗白线缝好的浅纽扣。保留游戏体素质感和立体侧脸，不能只换一张平面图。头可转，保留手腕与持物，实时镜面保留单层渲染和低画质。新造型亦用于主场景镜面，控制绘制次数。主开发者另做 2D 肖像和剧情。提供一个可在其它 3D 舞台调用的静态工厂 build(parent: Node3D, mat: ShaderMaterial, fade: GradientTexture2D) -> Dictionary，返回 person、head、wrist，均为 Node3D，朝 +Z，脚底为原点，未加镜面专用层或灯光。
- [x] 先写镜中人物聚焦测试，断言层、握持、头身存在及镜头刷新，再运行以记录缺失。
- [x] 实现模型与镜面接线，拍摄有图形 Godot 正面、侧面及室内镜中截图，多轮调整，检查运行日志与持物。用本项目实际 Godot 运行 res://tests/tenant.tscn，退出码 0。
- [x] 按路径检查改动和记录结果，由主开发者统一提交。

### Task 2: 七夜账目和剧情

- [x] 先在 tests/story.gd 与 tests/story.tscn 用七夜输入断言开局 240 分、未接通不算证词、24 轮盘问、广告 119 秒与沉默 3 秒、双签和四种证人人数边界，验证旧实现缺失。
- [x] 在 scripts/story/ 建立会话、来访树、调查、终审、按夜内容和存储。输入为物件或选项 id、真实 dt，输出为世界状态、台词、下一交互和结算。手账的伪字不可变更原件。
- [x] Godot --headless 运行 res://tests/story.tscn，覆盖六条完整路线和二十成就，检查旧档未变并提交。

### Task 3: 游戏内演出和双端入口

- [x] 写 tests/story_stage.tscn 及脚本从真实入口驱动新入住、射线、触控二次确认、片头、冻结和终审，先验证旧版不能满足。
- [x] 在 scenes/ 和 scripts/story/ 组装，接用房间、模型、声部、门外演员、结算与控制器。保留旧租约兼容。画面用思源宋体与无框排版，剧情独立中文子集，三处玩家可见肖像。实景呈现盖布、杯子、暗砖、烟灰和三联。
- [x] 运行图形进程，检查 65 秒、0.6 秒、05:45、06:55 和 07:00，以及宽窄屏和首尾字幕。核对日志和实拍后提交。

### Task 4: 交付

- [ ] 为新场景补 tools/room404/ 成品和回归检查，与旧套件一起跑。复核字体、授权、无凭据与打包后的入口。
- [ ] 在 doc/audits/、README 与 CHANGELOG 登记实际结果、未测设备、制作与复测方式，验证 openspec validate --all --strict 和 Git 范围。
- [ ] 按路径提交，正常推送指定分支并核实远端 SHA 和检查项。
