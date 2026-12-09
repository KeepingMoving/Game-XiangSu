# 变更记录

## 2026-12-09 · 吴家村 0.8.0 首日上午

- 正式标题新增“首日上午 · 耕地与钓鱼”。玩家可在西田拿旗、试桩、带巨犁绕苗，再走过北巷去塘边选落点、试漂、换位收线。误收、中退、错过收工和事后回访各自留下田痕或渔获去向。
- 上午局共用原游客与正式地图，使用独立时钟、导引、记录和横屏主副动作。普通下午入口与末班车沿用原有规则。[首日体验与操作](doc/design/wu-village-workshop/first-day.md) · [回归入口](doc/08_TESTING_SPEC.md)

## 2026-12-09 · 首日先耕地，再钓鱼

- 将前十五分钟收成可以接连试玩的两件事。先在西田带巨犁绕苗转弯，再去后山塘岸自己选落点、抛钩、读漂。补入赶晚、错手、交还及现场痕迹的裁决。[双段试玩册](doc/design/wu-village-workshop/playtest/field-and-fishing.pdf) · [设计与观察目标](doc/design/wu-village-workshop/first-day.md)

## 2026-12-09 · 首日纸测的荒诞农活与任务指引

- 西田巨兽的犁跟着界桩走，鸡鸭、看家狗和可选试钓也由玩家的动作决定现场后果。重写玩家卡的入村线索、现场目标、中退和迟到提示，补齐主持裁决。[首日试玩](doc/design/wu-village-workshop/playtest/first-day-player.pdf) · [首日体验稿](doc/design/wu-village-workshop/first-day.md)

## 2026-12-09 · 首日纸上试玩

- 增加能点选或按页码翻阅的[玩家试玩册](doc/design/wu-village-workshop/playtest/first-day-player.pdf)与独立[主持人手卡](doc/design/wu-village-workshop/playtest/host.md)，可从院子、店铺或站台自由开场，走到当晚离村或留宿。

## 2026-12-08 · 首日体验优先

- 收束到第一天的入村、午饭与落脚，给前 15 分钟写出帮忙、路过与迟到的玩法，以及原速和慢钟的对照方法。[首日体验稿](doc/design/wu-village-workshop/first-day.md)

## 2026-12-08 · 吴家村全村生活设定 v2.2

- 为 14 位常住村民、6 位外来者和 6 类动物／水域生命补上日常生活、相互来往与缺席时的行动，绘制 16 处建筑和 7 处公共地点的候选村落图。[人物、地图与全村作息](doc/design/wu-village-workshop/living-village/README.md)

## 2026-12-08 · 吴家村 GDD v2.1 讨论稿

- 基于作者提供的 v2.0 完整稿细化鸡舍、钢卷、追狗和鱼宴，补上跨日反馈、经济算例、旧档编号对照与纸测卡。[完整修订稿](doc/design/wu-village-workshop/GDD_v2.1-review.md)

## 2026-12-08 · 吴家村策划工作流

- 增加创意总监、世界观、人物、喜剧、系统、任务、关卡和独立评审八个项目 Skill，按需接入固定版本的玩法机制库。[岗位与调用方式](doc/design/wu-village-workshop/README.md)
- 九份策划分册区分既有设定、已实现行为和重构候选，包括人物关系图、生活路线、无游客推演和可拒绝的任务样例。[选型与验证记录](doc/design/wu-village-workshop/audit.md)

## 2026-12-08 · 吴家村 0.7.2 界面重绘

- 正式首页采用吴家村木刻风封面，首次焦点落在“进入吴家村”。纸页上保留可读的车费与末班车时间。
- 进村后按下一步行动、钱款时刻、交互与回执组织 HUD。档案分栏列出进度，货架对齐品名和价格，风险操作默认选中安全项。修复键盘调节设置后焦点跳回第一项。[实机与资产来源](doc/audits/WU_VILLAGE_FIELD_GUIDE_UI.md)

## 2026-12-08 · 吴家村 0.7.1 祠堂通行修复

- 祠堂门槛斜面与室内地面接平，角色能正常步行进出。正式地图导航随碰撞重烘，回归覆盖原路出门和会面后恢复镜头。

## 2026-12-08 · 吴家村 0.7.0 全村美术接入正式玩法

- 项目管理器运行、编辑器 F5 和普通双端包进入同一座可探索的村庄。村委站台、甘蔗地、乡居、小卖部、老槐树广场与吴氏祠堂沿用已认可的街口美术。
- 将 0.6.0 的七条村规、九个事故、三类结局与本地档案接回实际地标，纸本 HUD 共用任务导航与语音广播字幕，昼夜照明响应游戏时钟。[实机与交接](doc/audits/WU_VILLAGE_PRODUCTION.md)

## 2026-12-08 · 《吴家村生存指南》0.6.0 结算与 Windows 发布验收

- 离村、滞留、新村民的村务印记和结算统计直接取自本局。新增结算事故页和从事故页重开的入口。
- 从 Windows 可玩入口录制甘蔗地、小卖部和广场，复核三结局截图、两种滞留原因与四个性能场景。[版本交接](doc/devhandoff/wu-village-release.md)

## 2026-12-08 · 《吴家村生存指南》0.5.0 村广播与声场

- 新增白天及夜间的村庄声场，跟随追捕者位置的脚步、鸡与大黄、红绳和异常变天的独立声音。
- 广播字幕与事务回执分开。静音仍可读，四星会面时延后播报停运，返回探索后补上。
- 暂停和恢复沿用局内声音进度。被捕、重开与结束会清掉失效的空间音源。[版本交接](doc/devhandoff/wu-village-audio.md)

## 2026-12-08 · 《吴家村生存指南》0.4.0 村路引导

- 添加由实际关卡构造的北向地图，玩家朝向、六地标和当前事务在游戏里同步更新。
- 买票、追捕、夜间转入村务和已登记货箱会切换目的地。触控里的钱款、圆图和村规／暂停按钮分别摆放。[版本交接](doc/devhandoff/wu-village-navigation.md)

## 2026-12-08 · 《吴家村生存指南》0.3.0 七条村规

- 新增广场红绳、鸡切磋、大黄凝视与出勤、祠堂变天、夜路折返和老祖会面。
- 三件善举办完后可申请入村。普通离村、补救和末班车截止继续生效。
- 设置和已发现内容留在本地村民档案。交付 Windows 试玩，Android ARM64 调试包已导出，真机仍待验。[版本交接](doc/devhandoff/wu-village-p0-events.md)

## 2026-12-08 · 吴家村全村美术中间里程碑（0be8a40）

- 将获认可的午后美术推广至六处地标，项目管理器、编辑器 F5、普通 Windows 和 Android 发行预设共用正式游戏入口。车站中巴、主任、农户、西村农宅、甘蔗地、祠堂、狗窝与广场均可从真实肩后镜头观察。[运行图及资产清单](doc/audits/WU_VILLAGE_PRODUCTION.md)
- 正式地图采用可预烘焙的院坝地面、成组田间作物与果树。小地图显示附近地标。槐树村务牌与正式老槐树对齐，站牌正反均可读，普通成品加入实际进入游戏的防回退检查。[性能实测](doc/09_PERFORMANCE_SPEC.md)

## 2026-12-08 · 重做小卖部街口的午后氛围

- 从服务点走到小卖部，能看到斜向街道营业的蓝棚、分层货架、摇扇的吴姨、树下侧坐的大黄，以及屋脊和电线后的远山。店面、老槐树、游客、大黄、村屋、道路和山体的可编辑模型已更新。
- 铁皮、玻璃、旧木和泥土分别响应侧光。印刷招牌、村规红头纸、灰墙标语和土路细砂可随镜头走近观察。正常试玩入口仍在项目管理器「运行」或编辑器 F5。[本轮实拍及六维差距](doc/audits/WU_VILLAGE_STREET_REVIEW.md)

## 2026-12-08 · 修正 Godot 项目管理器试玩入口

- 项目管理器「运行」和编辑器 F5 直接打开新版小卖部街口，标题画面可见蓝棚、槐树和大黄。旧村可从编辑器单独运行；普通与 Street 导出预设分别保留各自版本。[启动说明](README.md)

## 2026-12-08 · 吴家村小卖部与老槐树视觉切片

- 增设 Windows Street / Android Street 入口，沿用 0.2.0 规则、追捕和输入。加入 8 件可编辑模型、正式 HUD、蓝棚店面和午后街景。交报、离村、重开和原村庄路线已回归。[实机比较与剩余差距](doc/audits/WU_VILLAGE_STREET_REVIEW.md)
- 接入项目美术主控、可重复生成的源资产、顶点色导入器和遮挡回归。Android 真机手感、发热及街口观感待验。[源资产清单](doc/design/wu-village-v1.3/street-assets.md)

## 2026-12-08 · 吴家村美术管线环境与切片审阅

- 核实七项上游工具，实测 Blender MCP、ImageGen 和 Godot MCP，重跑 Windows 基线并留存蓝棚小卖部实机截图。提出六项资产与独立街口验证关卡。[审计与工具实测](doc/audits/WU_VILLAGE_ART_PIPELINE_AUDIT.md) · [可观察验收与计划](doc/superpowers/plans/2026-12-08-establish-wu-village-art-pipeline.md)

## 2026-12-08 · 《吴家村生存指南》0.2.0 村中生活

- 开放小卖部矿泉水、火腿肠和运动饮料，接入独立的拿水记账回执与追捕。
- 新增登记货箱、给大黄加餐、可重复零工和义务劳动。劳动按接单时的欠款逐笔处理。保留送报、偷蔗补救、正常离村和重开。
- Windows 交付 0.2.0 原生包。共享触控通过桌面模拟，Android 真机继续待验。[新版交接](doc/devhandoff/wu-village-local-life.md)

## 2026-12-08 · 《吴家村生存指南》Windows 首次试玩

- 接通送报、购票、甘蔗违规、真实追捕、被抓与逃脱、归还道歉、超时和重开。引入第三人称可探索体素村、四星纸本 HUD、键鼠及横屏触控。Windows x86_64 与 Android ARM64 预览分别导出。Windows 已完成两条可玩路线，Android 等待真机。[启动、截图和验证](doc/devhandoff/wu-village-first-playable-preview.md)

## 2026-12-08 · 归档《吴家村生存指南》设计

- 保存 [GDD v1.3 原包](doc/design/wu-village-v1.3/Wu_Village_GDD_v1.3_Cross_Platform_Pack.zip)及原格式文档和视觉参考，建立 [首个切片评审稿](doc/design/wu-village-v1.3/first-playable-review.md)和 `add-wu-village-first-playable` 提案。当前等待首个切片审阅。

## 2026-12-02 · 安装造化 Godot SDK

- 从造化插件 1.1.155 安装 Zaohua Platform 0.1.0、运行时桥和官方 Web 构建脚本，保留随包的 [MIT 许可证](doc/licenses/zaohua-game-builder-MIT.txt)。
- 在固定版本 Godot 4.7.2 上验证了编辑器导入、导出插件脚本加载和 `/root/Zaohua` 单例就绪。工程仍为零场景，Web 导出与浏览器试玩待首次可玩内容就绪后验证。[交接记录](doc/11_CODEX_HANDOFF.md)

## 2026-12-02 · 修正文档链接检查

- 使用 PowerShell 自带的 Markdown 解析器和 Git 路径索引，识别带空格、标题或引用定义的链接，在 Windows 上拦住大小写不匹配。代码示例中的标记按普通文本处理。
- 新增 [8 项仓库回归](tools/test_repository_check.ps1)并接入现有 CI。本地执行命令与覆盖范围见[测试分册](doc/08_TESTING_SPEC.md)。

## 2026-12-02 · 修正 Godot 工程验证的漏报与误报

- 工程检查按当前平台读取入口和图标，遵循 `.gdignore`，分开处理普通输出和引擎错误。关闭错误输出时，在隔离副本恢复诊断，保留源工程已有的设置覆盖。
- 子进程退出与输出读取共用时限，避免后台程序持有管道时误报成功。跨平台回归从 7 项增至 16 项，Linux 额外检查继承管道的子进程。证据见[独立复审记录](doc/audits/INITIAL_ARCHITECTURE_AUDIT.md)。

## 2026-12-02 · 复核首次任务与开发流程

- [根规则](AGENTS.md)补齐局部规则适用范围、普通重构、命名及禁止行为。[项目简报](doc/00_PROJECT_BRIEF.md)给出 Superpowers 与 OpenSpec 的 12 步协作顺序，明确设计审阅、提案到实施的授权、任务状态归属和验收归档。
- [逐项复核记录](doc/audits/INITIAL_ARCHITECTURE_AUDIT.md)对照五阶段交付和 14 项根规则，记录 Codex 实际发现的技能、历史审阅证据缺口、干净检出和额外的失败路径实测。[交接入口](doc/11_CODEX_HANDOFF.md)已同步。

## 2026-12-02 · 明确工程决策原则

- 根级 [AGENTS.md](AGENTS.md) 补全 15 项工程属性和 11 条设计原则，写明发生取舍时的优先级，以及实时循环按目标设备实测预算评审的要求。逐项核对原始清单，并用仓库检查验证文档链接。

## 2026-12-02 · 首次工程初始化

- 单独登记已有的五个 Godot 工程文件，提交 `5c38c5d`。原始 Git 起点为 `4056564`。确认图标可在干净副本中导入，并记录默认启动缺少主场景。
- 保存图标导入设置，明确缓存、导出物与可编辑素材的 Git 归属。增加版本固定的本地工程检查、七个隔离回归场景与持续集成工作流。
- 建立[项目规则](AGENTS.md)、[编号文档](doc/README.md)、[初始架构审计](doc/audits/INITIAL_ARCHITECTURE_AUDIT.md)和[交接入口](doc/11_CODEX_HANDOFF.md)。OpenSpec 变更 `establish-engineering-baseline` 的正式验收条件归入[工程验证规范](openspec/specs/project-validation/spec.md)。
- 按 Actions 的 PowerShell 包装命令复现并修正了仓库检查返回 1 的问题。未命中凭据后的最后一步实际检查暂存差异格式，成功和失败均保留正确退出状态。
- 补录从 GitHub 干净检出的 Windows 结果、实际编辑器 OpenGL 后端及 Ubuntu CI 运行链接，供下一次接手时核对。
