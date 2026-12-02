# 08 · 测试与验证

在仓库根使用 PowerShell 7。参数 `-Godot`、环境变量 `GODOT_BIN` 或 PATH 中的 `godot`／`godot4` 可定位编辑器。完整版本须与[固定版本](../tools/godot-version.txt)一致。在 Windows 上优先选发行包的控制台可执行文件。

```powershell
./tools/check_project.ps1 -AllowEmptyProject
./tools/check_project.ps1
./tools/test_project_check.ps1
./tools/check_repository.ps1
npm exec --yes --package=@fission-ai/openspec@2.2.0 -- openspec validate --all --strict
```

| 命令或方式 | 实际覆盖与判定 |
|---|---|
| 工程检查加 `-AllowEmptyProject` | 运行 headless 导入，加载项目图标和资源，报告场景数。仅零场景且无主入口时输出 `IMPORT PASSED / SMOKE BLOCKED`。 |
| 默认严格检查 | 缺主场景失败。有入口时通过实际工程默认入口运行最多 10 帧，检查子进程退出码和错误日志。两种模式下已有场景但入口缺失均失败。 |
| 夹具回归 | 在系统临时目录建立独立工程，覆盖严格空工程、显式空工程、已有场景却无入口、有效入口、错误脚本、启动时报错、图标缺失。验证预期错误内容。 |
| 仓库检查 | 根据 Git 索引检查被忽略却已跟踪的文件及常见私钥／令牌标记；检查维护文档的本地相对文件链接和暂存差异的空白格式。先精确暂存才能对新文件执行索引检查。 |
| OpenSpec | 严格检查规范格式；逐条场景与运行证据的对照由维护者审查。 |
| 编辑器和实机 | 首个可玩切片需用 F5、实际输入与代表设备检验画面、声音、反馈和重试。记录设备、构建、步骤及可复现结果。 |

本阶段采用 Godot 自身解析器与 ResourceLoader、PowerShell 回归夹具和 [GitHub Actions](../.github/workflows/validate.yml)。引擎步骤超时、非零退出或明确错误日志都使检查失败。CI 在 Ubuntu 上校验官方引擎压缩包的 SHA-256，执行相同脚本，并要求导入后工作树可复现。工程缺入口的限制单独在日志和[审计](audits/INITIAL_ARCHITECTURE_AUDIT.md)中披露。

项目当前没有独立的生产规则单元。第一条规则出现时先写期望失败的单元测试；多模块、资源生命周期与 Bug 进入集成、场景和回归测试。届时按现有语言和规模评估一个框架（如 GUT 或 GdUnit4），再确定 lint 工具和范围。图像、声音及帧时间需另行实测。
