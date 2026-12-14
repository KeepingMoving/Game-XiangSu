extends "res://room404/rules/anomaly_base.gd"


func on_voxel_shot(tag: String) -> bool:
	return clear_target(tag, "门缝终于安静了。")
