# 吴家村音效素材

在仓库根目录运行 `python tools/audio/build_wu_village_cues.py`，会重建 Godot 项目中的 10 段 WAV。用 `--output <目录>` 可把试音副本放到其他目录。脚本仅使用 Python 标准库。每个噪声层使用固定种子。同一 Python 环境重复运行可逐字节比较 WAV。

| 文件 | 听感与用法 |
| --- | --- |
| `village_wind.wav` | 草木风声，整段 7.2 秒正向循环 |
| `distant_bird.wav` | 远处三声鸟鸣 |
| `dog_bark.wav` | 两声粗短犬吠 |
| `hen_call.wav` | 四个音节的鸡叫 |
| `gravel_step.wav` | 单步碎石摩擦 |
| `impact.wav` | 低沉冲击与砂砾余响 |
| `rope_warp.wav` | 绳弹与位置切换短声 |
| `sky_waver.wav` | 变天下坠的短鸣 |
| `pa_chime.wav` | 带扬声器短回声的两音广播铃 |
| `tally.wav` | 三颗算盘珠的木质碰撞 |

所有声音由本项目用数学合成原创，来源为同目录的 Python 脚本。风声采用循环插值噪声，动物声采用变频谐波和滤波噪声，事务与异常音效采用分层短包络与衰减振荡。素材全为单声道 22.05 kHz、16 位 PCM，未使用外部采样、录音或配音。调整脚本末尾的 `CUES` 可改变时长和数字峰值，各合成函数内可调音色。
