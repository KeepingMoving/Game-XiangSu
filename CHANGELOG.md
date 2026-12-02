# 变更记录

## 2026-12-02 · 首次工程初始化

- 单独登记已有的五个 Godot 工程文件，提交 `5c38c5d`。原始 Git 起点为 `4056564`。确认图标可在干净副本中导入，并记录默认启动缺少主场景。
- 保存图标导入设置，明确缓存、导出物与可编辑素材的 Git 归属。增加版本固定的本地工程检查、七个隔离回归场景与持续集成工作流。
- 建立[项目规则](AGENTS.md)、[编号文档](doc/README.md)、[初始架构审计](doc/audits/INITIAL_ARCHITECTURE_AUDIT.md)和[交接入口](doc/11_CODEX_HANDOFF.md)。OpenSpec 变更 `establish-engineering-baseline` 的正式验收条件归入[工程验证规范](openspec/specs/project-validation/spec.md)。
- 按 Actions 的 PowerShell 包装命令复现并修正了仓库检查返回 1 的问题。未命中凭据后的最后一步实际检查暂存差异格式，成功和失败均保留正确退出状态。
- 补录从 GitHub 干净检出的 Windows 结果、实际编辑器 OpenGL 后端及 Ubuntu CI 运行链接，供下一次接手时核对。
