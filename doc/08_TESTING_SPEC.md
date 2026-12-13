# 08 · 测试与验证

## 天上那桌 · play-wu-village-v5

Godot 4.7.2 本机严格启动经 14 个场景与 107 个资源。[测试工具](../tools/test_morning.ps1)新增[规则](../像素/wu_village/banquet/rules/tests/test_supper.gd)、[挂檐和通行](../像素/wu_village/banquet/setting/tests/test_porch.gd)、[角色](../像素/wu_village/banquet/cast/tests/test_cast.gd)与[首页闭环](../像素/wu_village/banquet/tests/test_banquet.gd)，检查单复数泄漏警告。20 组通过。落点预测对齐实投，独立规则覆盖 12 锅、最高 13 分。出现过开场篱笆、挪叶后短抛、树冠穿镜、屋檐人物被标签遮住与异步材质退出警告，均已复现并复测。

Windows 导出包在隔离测试目录经窗口消息从首页操作，1280×720。走动转身，五处路单，公厨直抛、阿柚接力屋檐、借力停鲸，三手 12 分。换锅买圈剩 10，投塘到 11，挪荷叶送上屋檐到 14。退回首页再进回到第一锅零分。旧晨练另从第三张票进入，退出进程重启后可看到已有位置。手感、难度和六位新玩家的首局数据未测。

## 执行方式

在仓库根使用 PowerShell 7。参数 `-Godot`、环境变量 `GODOT_BIN` 或 PATH 中的 `godot`／`godot4` 可定位编辑器。完整版本须与[固定版本](../tools/godot-version.txt)一致。在 Windows 上优先选发行包的控制台可执行文件。

```powershell
./tools/check_project.ps1
./tools/test_morning.ps1
./tools/test_project_check.ps1
./tools/check_repository.ps1
./tools/test_repository_check.ps1
npm exec --yes --package=@fission-ai/openspec@2.2.0 -- openspec validate --all --strict
```

| 命令或方式 | 实际覆盖与判定 |
|---|---|
| 工程检查加 `-AllowEmptyProject` | 运行 headless 导入，加载项目图标和资源，报告场景数。仅零场景且无主入口时输出 `IMPORT PASSED / SMOKE BLOCKED`。 |
| 默认严格检查 | 缺主场景失败。有入口时通过实际工程默认入口运行最多 10 帧，检查子进程退出码和错误日志。两种模式下已有场景但入口缺失均失败。 |
| Godot 夹具回归 | 16 项跨平台用例覆盖两种空工程模式、遗漏入口、有效入口、无效脚本或图标、真实运行期错误和非零退出。另覆盖 stdout 与 stderr、两层用户配置、平台专属入口与图标、`.gdignore`。Linux 增测主进程退出但子进程仍占用输出管道时的时限。 |
| 仓库检查 | 根据 Git 索引检查被忽略却已跟踪的文件及常见私钥／令牌标记；用 PowerShell 内置 Markdown 解析器读取链接节点，按 Git 索引的精确大小写和本地文件逐一核对目标，并检查暂存差异的空白格式。先按路径暂存新增目标，链接中的页内锚点需另行核对。 |
| 仓库夹具回归 | 临时 Git 仓库的 8 项用例覆盖带标题或空格的路径、引用式链接、行内与围栏代码示例、普通断链及仅大小写不同的断链。 |
| OpenSpec | 严格检查规范格式；逐条场景与运行证据的对照由维护者审查。 |
| 编辑器和实机 | 首个可玩切片需用 F5、实际输入与代表设备检验画面、声音、反馈和重试。记录设备、构建、步骤及可复现结果。 |

本阶段采用 Godot 自身解析器与 ResourceLoader、PowerShell 回归夹具和 [GitHub Actions](../.github/workflows/validate.yml)。同一引擎步骤的时限涵盖进程和管道读取，非零退出或 stderr 中的引擎错误会使检查失败。关闭 stderr 的工程在临时目录生成诊断副本并重新导入，源工程的配置和用户覆盖保留原样。大型工程使用此模式时应预留一份源文件和导入缓存的空间。CI 在 Ubuntu 上校验官方引擎压缩包的 SHA-256，执行相同脚本，并要求导入后工作树可复现。工程缺入口的限制单独在日志和[审计](audits/INITIAL_ARCHITECTURE_AUDIT.md)中披露。

[晨练回归](../tools/test_morning.ps1)在严格导入后逐个启动二十组无窗口 SceneTree 测试，用固定 60 Hz、退出码、脚本错误及泄漏日志判定。覆盖内容、规则、存读、角色、声音、景物、移动、界面、停稳及[主场景闭环](../像素/wu_village/world/tests/test_morning_loop.gd)。场景用例输入按键并跳过部分路程，用临时进度和重建场景测恢复。实机须另从导出包移动、退出进程及重进。

## Windows 桌面导出

在环境变量 `MORNING_OUTPUT` 指向仓库外的现有输出目录且已装匹配模板时，在仓库根运行下面的命令。

```powershell
& $env:GODOT_BIN --headless --path ./像素 --export-release 'Windows Desktop' (Join-Path $env:MORNING_OUTPUT '吴家村.exe')
```

附上引擎、造化与字体许可。用隔离进度从普通 EXE 启动，不给正式进度灌测试数据。[A01–A15 证据对照](audits/WU_VILLAGE_V24_MORNING.md) · [开发机测量](09_PERFORMANCE_SPEC.md)。

[界面测试](../像素/wu_village/ui/tests/test_paper.gd)验证焦点和确认。[村道测试](../像素/wu_village/world/tests/test_hamlet.gd)按实际碰撞和铺装查四邻接通路。主场景回归每次从操作页返回、重复确认进村，检查过场入框和唯一实例。固定帧循环主动让出后台加载时间。不要用极短的强制退出帧数判断加载中的资源错误。

[首页](../像素/wu_village/arrival/tests/test_tickets.gd)测动画期间点选与固定热区。[票面](../像素/wu_village/ui/tests/test_imprint.gd)测鼠标微移接管和静止指针。[回执](../像素/wu_village/ui/tests/test_receipt.gd)测八项、长句、滚动与重复提交。[物资账](../像素/wu_village/ui/tests/test_ledger.gd)测空包、三件物资、切分类及跨档刷新。主线回归还验证开账停步、对话提示投影、读档后物品与数量。
