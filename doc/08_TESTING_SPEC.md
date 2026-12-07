# 08 · 测试与验证

在仓库根使用 PowerShell 7。参数 `-Godot`、环境变量 `GODOT_BIN` 或 PATH 中的 `godot`／`godot4` 可定位编辑器。完整版本须与[固定版本](../tools/godot-version.txt)一致。在 Windows 上优先选发行包的控制台可执行文件。

```powershell
./tools/check_project.ps1
./tools/test_project_check.ps1
& $env:GODOT_BIN --headless --fixed-fps 60 --path ./像素 --script res://remnant/rules/test_rules.gd
& $env:GODOT_BIN --headless --fixed-fps 60 --path ./像素 --script res://remnant/actors/tests/check_combat.gd
& $env:GODOT_BIN --headless --fixed-fps 60 --path ./像素 --script res://remnant/tests/test_playthrough.gd
& $env:GODOT_BIN --headless --fixed-fps 60 --path ./像素 --script res://remnant/world/test_station_paths.gd
./tools/check_repository.ps1
./tools/test_repository_check.ps1
npm exec --yes --package=@fission-ai/openspec@2.2.0 -- openspec validate --all --strict
```

| 命令或方式 | 实际覆盖与判定 |
|---|---|
| 历史基线与空工程夹具选项 `-AllowEmptyProject` | 运行 headless 导入，加载项目图标和资源，报告场景数。仅零场景且无主入口时输出 `IMPORT PASSED / SMOKE BLOCKED`。 |
| 默认严格检查 | 缺主场景失败。有入口时通过实际工程默认入口运行最多 10 帧，检查子进程退出码和错误日志。两种模式下已有场景但入口缺失均失败。 |
| Godot 夹具回归 | 16 项跨平台用例覆盖两种空工程模式、遗漏入口、有效入口、无效脚本或图标、真实运行期错误和非零退出。另覆盖 stdout 与 stderr、两层用户配置、平台专属入口与图标、`.gdignore`。Linux 增测主进程退出但子进程仍占用输出管道时的时限。 |
| 仓库检查 | 根据 Git 索引检查被忽略却已跟踪的文件及常见私钥／令牌标记；用 PowerShell 内置 Markdown 解析器读取链接节点，按 Git 索引的精确大小写和本地文件逐一核对目标，并检查暂存差异的空白格式。先按路径暂存新增目标，链接中的页内锚点需另行核对。 |
| 仓库夹具回归 | 临时 Git 仓库的 8 项用例覆盖带标题或空格的路径、引用式链接、行内与围栏代码示例、普通断链及仅大小写不同的断链。 |
| [行动规则](../像素/remnant/rules/test_rules.gd) | 覆盖四种结算、三次资格、日期及归器、两种普通出口、断点续局、行囊、奇物、死亡遗物包、批注与演练隔离。隔离存档可以通过 `REMNANT_TEST_TEMP` 指定已有目录。 |
| [战斗夹具](../像素/remnant/actors/tests/check_combat.gd) | 使用 3D 角色和物理世界校验实际射线、相机、充能攻击、盾面、声音和祭司阶段信号。 |
| [主场景双路线](../像素/remnant/tests/test_playthrough.gd) | 从主场景进入实际首关，按三次配置检查任务物、普通出口、祭司与镇魂柱逃生。自动定位和加速计时仅证明交互可用。 |
| OpenSpec | 严格检查规范格式；逐条场景与运行证据的对照由维护者审查。 |
| 编辑器和实机 | 首个可玩切片需用 F5、实际输入与代表设备检验画面、声音、反馈和重试。记录设备、构建、步骤及可复现结果。 |

本阶段采用 Godot 自身解析器与 ResourceLoader、PowerShell 回归夹具和 [GitHub Actions](../.github/workflows/validate.yml)。同一引擎步骤的时限涵盖进程和管道读取，非零退出或 stderr 中的引擎错误会使检查失败。关闭 stderr 的工程在临时目录生成诊断副本并重新导入，源工程的配置和用户覆盖保留原样。大型工程使用此模式时应预留一份源文件和导入缓存的空间。CI 在 Ubuntu 上校验官方引擎压缩包的 SHA-256，执行相同脚本，并要求导入后工作树可复现。2026-12-02 初始基线的缺入口记录保留在[历史审计](audits/INITIAL_ARCHITECTURE_AUDIT.md)。

2026-12-07 在 Godot 4.7.2 运行四组 v1.1 回归。规则 135 项，战斗 44 项，主场景 133 项，地图连通 999 项，均为零失败。地图测试遍历 27 组配置，测得最长逃生网格路径 74 米。实场夹具覆盖普通撤离、封印逃生、中断恢复、零生命旧档结算和西侧捷径计数，三档普通出口均以角色胶囊实际走入触发区，网格长度用于复核路线布局。

同日用桌面 Edge 158 通过旧物铺、黑猫和城区沙盘进入正式首探，发送移动、指针瞄准、射击、交互、手电、账册、背包和暂停输入。刷新后从同源旧物铺继续，恢复到上次现场检查点。最终包复核第二回「戒备」，刷新前后倒计时均为 24:49、左轮均为 5/30，玩家仍在已取过物资的维修箱旁。浏览器检查未记录控制台错误或失败的资源请求。加载及采样条件见[性能测量](09_PERFORMANCE_SPEC.md)。

[三档地图与连通检查](../像素/remnant/world/test_station_paths.gd)应独立于可交互目标与规则单测运行。真人验收记录首轮路线理解、死亡原因复述、首封耗时和对下一档变化的观察，目标见[首关 LDD v1.1](design/levels/文明典当行_第一关青铜诡面站_LDD_v1.1.md)。

操作美术更新再次运行四组回归，依次通过 135 项规则、64 项战斗与输入、141 项主场景流程、999 项地图连通检查。新增覆盖方向键、屏幕方向信号释放、窗口失焦、55° 旧偏好重载、手电遮挡和远距反光。浏览器另外使用真实按住与释放事件走动，暂停后读取检查点坐标和行动计时，避免把人物待机或镜头平移当作位移。
