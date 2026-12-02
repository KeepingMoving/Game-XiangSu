# 工程验证模块

**状态为 Implemented。** 本模块回答指定引擎是否可以导入工程、载入资源及从配置的入口运行。它是仓库开发工具，游戏进程的发布资源根为 `像素/`，验证代码放在其外。

| 所有者 | 输入 | 输出与边界 |
|---|---|---|
| [PowerShell 驱动](../../tools/check_project.ps1) | `-Godot`／`GODOT_BIN`、`-ProjectPath`、可选 `-AllowEmptyProject` 和单步超时 | 校验[引擎版本](../../tools/godot-version.txt)，依次执行导入、资源探针和有入口时的真实启动。错误保留诊断并传播失败。 |
| [Godot 探针](../../tools/check_resources.gd) | ProjectSettings、ResourceLoader 的资源清单 | 在独立 SceneTree 中检查图标纹理、遍历加载资源、解析 PackedScene 主入口。输出资源数、场景数及主场景标志。 |
| [隔离测试](../../tools/test_project_check.ps1) | 临时工程、共享的原始图标 | 每次构造正常／失败状态，通过正式检查入口比对预期；结束后清理本次创建的夹具。 |

调用顺序为 `version → import → resources → main scene`。单个子进程默认最多 120 秒，超时结束本次子进程树。探针以显式结果和退出码标识完成；驱动同时读取标准输出、错误输出和引擎的错误日志行。配置主入口可以是资源路径或引擎可解析的 UID。具体命令见[测试分册](../08_TESTING_SPEC.md)。

每次独立运行重新读取工程；探针只持有本进程的计数器。顺序遍历当前很小的资源树；大型素材加入后先测检查时间和内存峰值，再决定是否分组。涉及 UI、相机或声音的提交需附真实游戏运行记录。扩展本模块时先增加能够复现新边界的夹具，通过相同用户入口验收。[正式验收规范](../../openspec/specs/project-validation/spec.md)
