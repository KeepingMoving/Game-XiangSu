# 02 · 核心玩法

**Planned**　[首个循环与试玩问题](superpowers/specs/2026-12-12-add-wu-village-v24-morning-design.md)已拟定，待用户确认。 当前执行路径止于编辑器导入。项目没有主场景、游戏循环、角色、规则脚本或可操作物体。现在能复现的入口行为见[基线审计](audits/INITIAL_ARCHITECTURE_AUDIT.md)。

首个闭环经确认后，本页维护一次实际游玩的顺序。每一步分别标明玩家输入、读取的状态、改变状态的所有者以及能观察到的反馈。一次结束或重试应能回到约定的起点，并有相应的场景测试。胜负、计分和持久化仅在该闭环确有需要时成为规则。

首个场景的提交需设置 `application/run/main_scene`，并用[严格启动命令](08_TESTING_SPEC.md)检查直接运行。
