extends "res://room404/rules/anomaly_base.gd"


func on_voxel_shot(tag: String) -> bool:
	return clear_target(tag, "材质修复失败，违规家具已移除。")
