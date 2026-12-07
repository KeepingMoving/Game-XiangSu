# 07 · 美术、音频与特效

岁余旧物铺使用琥珀色柜台与旧照；车站以双轨列车、瓷砖、青铜树和祭坛建立辨识。斜俯镜头下会裁去遮挡屋顶，高墙消隐保留碰撞。初窥、戒备和拒客分别配置根须、路障与出口标志。路灯、指示牌、遗物与敌人预警在熄灯时提供方向和危险信息。程序化美术脚本是本版的可编辑源。[站体搭建](../像素/remnant/world/station.gd) · [装饰](../像素/remnant/world/station_dressing.gd)

[角色与敌人](../像素/remnant/actors/sentinel.gd)由方块部件和动画拼装，[声音](../像素/remnant/actors/sound.gd)由代码生成。实际监听环境中的响度、空间辨识、不同终端的暗部可读性，以及特效 GPU 成本需分别实测。

当前[游戏图标](../像素/remnant/icon.svg)保留可编辑 SVG。中文无衬线与衬线子集字体按 [SIL Open Font License](licenses/remnant-Noto-OFL.txt)随仓库共享。历史 20 版都市遗宝风格图不进入当前试玩资产。

首区用青铜阶台与双火盆、撞入站厅的半节废车、嵌线地砖、碎墙和废线缆构图。饰件按空间分批，门和掩体使用独立的物理碰撞。实际手持镜片投射暖色聚光，薄雾用兼容 WebGL 2 的着色器表现，受遮挡的光束会裁短。程潜、人偶和首领的外形由可编辑的小方块拼成。[站厅陈设](../像素/remnant/world/station_ruins.gd) · [手电组件](../像素/remnant/actors/inspection_lamp.gd)

战术面板使用 ImageGen 制作的[程潜肖像](../像素/remnant/ui/art/cheng_qian.webp)与[装备图集](../像素/remnant/ui/art/loadout.webp)。图集包含左轮、火蜥蜴胸针、镇魂玉和引力罗盘，仓库内的 WebP 由引擎直接导入。摄像机拍摄的三维场景负责游玩画面。
