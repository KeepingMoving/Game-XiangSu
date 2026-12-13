extends "res://room404/rules/anomaly_base.gd"


func on_voxel_shot(tag: String) -> bool:
	return clear_target(tag, "镜子碎了。镜框背后还贴着一张加班表。")
