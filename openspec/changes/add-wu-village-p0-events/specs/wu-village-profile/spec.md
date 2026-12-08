## ADDED Requirements

### Requirement: 跨局村民档案
系统 SHALL 保存偏好、已见规则、已见事故与结局，不恢复未完成局。

#### Scenario: 退出再开
- **WHEN** 修改设置、发现规则及事故、完成一局并退出
- **THEN** 重进可查看保留数据，新局重新开始

#### Scenario: 档案无效
- **WHEN** 档案不存在或无法识别
- **THEN** 使用默认设置并继续启动
