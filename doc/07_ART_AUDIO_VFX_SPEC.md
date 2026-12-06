# 07 · 美术、音频与特效

当前试玩采用下述造型和音效。下一轮讨论的木刻体素方向包含一张概念图、三个观看距离的造型约定和可读性验证方法。[GDD 方向讨论稿](01_GAME_DESIGN.md)

独目牧场采用立体方块构成海岛、巨人、羊、行商、借光灯和货物。关卡生成脚本与角色部件是造型的可编辑源。新增障碍或地标时，分别检查第一人称近看、第三人称遮挡和柜台远景下的轮廓。[牧场造型](../像素/pawn/world/pasture_art.gd) · [角色部件](../像素/pawn/actors/voxel_parts.gd)

拾取、举灯、盖印、鸣铃和受伤使用合成短音，石羊的提示音由其所在位置发出。与地形颜色、石羊动作、画面文字一同验证提示是否可读、可听。[交互提示音](../像素/pawn/ui/counter_chime.gd)

项目图标采用 128 × 128 的典当行方印 SVG，并将导入设置随 Git 保存。[图标](../像素/pawn/ui/pawn_seal.svg) · [导入设置](../像素/pawn/ui/pawn_seal.svg.import) · [界面字体许可证](licenses/pawn-Noto-OFL.txt)

重新分发 Web 导出包时，将项目的两份许可证一同放入 `dist/licenses/`。本机预览包已附两份原文。[字体 OFL](licenses/pawn-Noto-OFL.txt) · [造化 SDK MIT](licenses/zaohua-game-builder-MIT.txt)
