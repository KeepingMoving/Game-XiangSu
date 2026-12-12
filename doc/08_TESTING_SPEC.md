# 08 · 测试与验证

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

## 吴大爷的晨练

[八组回归](../tools/test_morning.ps1)与 CI 使用相同入口。单独运行时将表内相对路径拼到 `res://village/`，示例 `& $env:GODOT_BIN --headless --path ./像素 --script res://village/world/tests/test_axis.gd`。每组都要看退出码、错误和末尾 PASS，提前退出即使返回 0 也不能算通过。

| 入口 | 要求 |
|---|---|
| rules/tests/test_morning.gd | B–D 数据缺失、前置、三选、物品与好感、重复结算 |
| square/tests/test_bin.gd | E 距离、点积边界、计时与中断 |
| world/tests/test_axis.gd | A、C、G 出生、朝向、速度、遮挡、地标、准星、落卷间隙和镜头 |
| morning/tests/test_errand.gd | B–D 键鼠、取消、交差、赠礼与双击 |
| tests/test_replay.gd | E–F 三条结局、71 帧取消、实际目击、清按键、结算重开及对象释放 |
| world/art/test_scenery.gd、actors/tests/test_actor_art.gd、actors/tests/test_feedback.gd | 地景与必经路、角色、道具、反馈生命周期 |

### 默认入口和发布回读

主场景按 F5。另从项目根运行 `& $env:GODOT_BIN --headless --path ./像素 --export-release "Windows Desktop" "$out/WuVillage.exe"`。将输出目录设在仓库外，配套同版本导出模板。保留同名 PCK。在无工程源文件的目录运行 EXE，按[操作说明](06_UI_UX_SPEC.md)完成一次，再从奖状直接结束、重开、退出重进。切换焦点确认松键和面板恢复。当前无存档。

外部自动走读仅用于隔离的测试副本。在其 project.godot 或 EXE 同级放临时 override.cfg，写入 `[autoload]` 段和 `PlayRoute="绝对路径/tools/test_morning_route.gd"`。设环境变量 MORNING_QA_DIR 为已建证据目录，MORNING_QA_MODE 取 skip（问价直接结束）、safe、caught 或 bench。启动普通主场景。[驱动](../tools/test_morning_route.gd)从输入事件按键、移动视角和点击，不设置玩家坐标、巡逻进度或奖励。只在副本用这个覆盖文件，不随包发放。确认 route.log 末尾的 PASS 与包内六张表散列，另查引擎输出、界面、重开和退出。bench 不用固定帧率，详见[性能](09_PERFORMANCE_SPEC.md)。场景边界测试可摆放对象，证据须与全程步行分列。
