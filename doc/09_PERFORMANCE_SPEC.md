# 09 · 性能测量

## 午后氛围精修 · Windows

Godot 4.7.2 Compatibility，RTX 4060 Laptop GPU，驱动 566.26，VSync 开启。最终资源从标题进入，核实窗口和实际帧缓冲均为 1920×1080，在店前持续转镜并触发甘蔗追捕。连续记录 `frame_post_draw` 的墙钟间隔，追捕仅计入 CHASE 阶段。同机开着两个 Godot 项目管理器，31 次进程快照中有 5 次还观察到短时 Godot 进程组。原始结果位于本次交付的 `outputs/performance/street-1080.log` 和 `graphics-processes.log`。[采样脚本](../像素/wu_village/art_review/tests/sample_street.gd)

| 场景 | 秒／帧数 | 平均 FPS | P50 / P95 / P99（ms） | 绘制调用中位数 | Godot 静态内存峰值 |
|---|---:|---:|---:|---:|---:|
| 店前转镜 | 30.002 / 4,937 | 164.55 | 6.060 / 6.239 / 8.134 | 154 | 104.08 MiB |
| 有效追捕 | 30.634 / 5,025 | 164.03 | 6.061 / 6.248 / 10.466 | 167 | 104.77 MiB |

两个采样场景的 P99 均在本机 60 FPS 的 16.67 ms 预算内。Android 的持续帧时间与发热待真机验证。

## 首轮街口视觉切片 · Windows

Godot 4.7.2，Compatibility，RTX 4060 Laptop GPU，NVIDIA 566.26，VSync 开启。窗口与读回像素均为 1920×1080；采样器用真实 `frame_post_draw` 回调间隔，按墙钟运行。街口持续转镜，追捕由原甘蔗事件触发，仅累计处于 CHASE 的时间。29 次进程快照中没有其他 Godot、Blender 或 FFmpeg 图形作业。原始数据见交付目录 `performance/isolated/street-1080.log` 和 `graphics-processes.log`。[采样脚本](../像素/wu_village/art_review/tests/sample_street.gd)

| 场景 | 秒／帧数 | 平均 FPS | P50 / P95 / P99（ms） | 绘制调用中位数 | Godot 静态内存峰值 |
|---|---:|---:|---:|---:|---:|
| 店前转镜 | 30.013 / 4,931 | 164.29 | 6.060 / 6.229 / 9.782 | 132 | 119.15 MiB |
| 有效追捕 | 30.667 / 5,017 | 163.60 | 6.060 / 6.280 / 12.107 | 133 | 119.84 MiB |

在本机已导入的源码工程上，另以 60 FPS 上限测试五个新引擎进程，启动至 W 首次产生实际位移为 1.281–2.644 秒，中位 2.408 秒。五次正常完成送报、购票和离村后，点击“再试一次”至移动为 33.295–33.354 ms，中位 33.329 ms。系统保留文件缓存。原始结果在 `performance/street-transitions.json`。帧间隔和 Godot 静态内存各有独立口径，CPU/GPU 分项耗时、显存及 Android 15 分钟热稳态仍待采。

吴家村沿用 GDD 的目标，Windows 60 FPS，Android 30 FPS。Windows 已在 1600 × 900、Compatibility 与 RTX 4060 Laptop GPU 下采集正常村庄和追逃的呈现帧间隔。帧间隔见[试玩交接](devhandoff/wu-village-first-playable-preview.md)。Android 真机的帧时间、内存及发热仍待采。当前地形网格不投射阴影，建筑与树投影。

首个可玩切片确定后，在同一设备、分辨率、图形后端、构建类型及场景输入下采样。记录预热和采样区间、CPU 与 GPU 帧时间的中位数和 P95/P99、物理步、Draw Calls、内存峰值及场景切换耗时。记录最繁忙帧的 Profiler 调用栈或 Monitors 指标；输入与音频延迟用实际输入和输出验证。

以目标帧率换算理论预算。举例，60 FPS 对应约 16.67 ms／帧；正式预算由目标设备的可重复记录确定。优化前后复用同一组条件，并复查物理和输入结果。对象池、LOD、批处理和异步加载各自以测量中定位的瓶颈立项。
