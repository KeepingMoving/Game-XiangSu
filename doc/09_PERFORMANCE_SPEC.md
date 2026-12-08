# 09 · 性能测量

吴家村沿用 GDD 的目标，Windows 60 FPS，Android 30 FPS。Windows 已在 1600 × 900、Compatibility 与 RTX 4060 Laptop GPU 下采集正常村庄和追逃的呈现帧间隔。帧间隔见[试玩交接](devhandoff/wu-village-first-playable-preview.md)。Android 真机的帧时间、内存及发热仍待采。当前地形网格不投射阴影，建筑与树投影。

首个可玩切片确定后，在同一设备、分辨率、图形后端、构建类型及场景输入下采样。记录预热和采样区间、CPU 与 GPU 帧时间的中位数和 P95/P99、物理步、Draw Calls、内存峰值及场景切换耗时。记录最繁忙帧的 Profiler 调用栈或 Monitors 指标；输入与音频延迟用实际输入和输出验证。

以目标帧率换算理论预算。举例，60 FPS 对应约 16.67 ms／帧；正式预算由目标设备的可重复记录确定。优化前后复用同一组条件，并复查物理和输入结果。对象池、LOD、批处理和异步加载各自以测量中定位的瓶颈立项。
