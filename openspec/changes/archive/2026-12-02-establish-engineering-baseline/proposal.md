# Proposal

## Why

初始远端只有项目名与换行配置。本机工程可以导入图标，默认启动时报告缺少主场景。接手者需要能从同一个 Git 版本重现这两个结果，并知道哪些玩法问题仍须立项。

## What Changes

登记现有 Godot 源文件和导入设置，建立版本固定的工程检查、真实启动入口检查及其回归用例。提供审计、开发规则和交接入口，接通 Codex 的需求变更流程。

## Capabilities

### New Capabilities

- `project-validation` 负责从工程文件判断导入、可加载资源和默认主场景的可运行程度。

### Modified Capabilities

无既有正式能力规范。

## Impact

涉及仓库治理、资源导入、开发机与 CI。首个可玩交互、目标设备和生产脚本语言由游戏设计变更决定。
