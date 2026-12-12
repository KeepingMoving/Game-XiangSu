# Proposal

## Why

新玩家能不能从一只猫伸出的爪子，看懂扛着三吨钢卷的吴大爷要自己扶什么？用一段可重玩的村口晨练，检验玩家能否凭动作发现办法，并从交差那句话认出大爷记得自己。

## What Changes

- 以 [v2.4 三份原件](../../../doc/design/wu-village-v2.4/README.md) 为依据，从通用基线首次接通 Windows 离线键鼠、第三人称 3D 体素街口。可在广场立刻走动，绕过邀请、先摸签或先搬卷都有效。
- 覆盖 `q01_grandpa_coil` 的五个对白节点、三种照顾猫的动作、拒绝后再来、槐树一次领签与锹、手摇卷进圈和插楔。保留错误尝试、现场纠正、记忆回话、落盘后单次交差和再次游玩。
- 以真实入口、图像与声音、存读中断、帧时间和盲玩记录验收。M1 只发签，三种施放和第二解测评进 M2。后续主线、全村与全境见[需求去向](../../../doc/design/wu-village-v2.4/coverage.md)。
- C 类变更，用户已确认 A 手摇路线并授权实施。盲玩和正式归档仍待验收。

## Capabilities

### New Capabilities

- `village-morning` 覆盖街口初遇、可逆应邀、真实搬运、记忆、重进和首单结算。

### Modified Capabilities

无。沿用 `project-validation` 的严格入口契约。

## Impact

拟修改 `像素/project.godot` 的默认入口与输入配置，在 `像素/wu_village/` 就近放置场景、规则、数据、视听和测试，默认 CI 接通严格启动。沿用固定引擎、Jolt、Compatibility 与造化插件，保留现有 SDK 配置。没有旧档迁移、联网依赖或工具接口变更。未收到 v2.4 开发包，排演不能视为已有功能。详见[切片审阅稿](../../../doc/superpowers/specs/2026-12-12-add-wu-village-v24-morning-design.md)与[技术设计](design.md)。
