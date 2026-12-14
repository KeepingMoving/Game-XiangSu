extends "res://room404/rules/anomaly_base.gd"

const Dialogue := preload("res://room404/rules/dialogue.gd")


func on_voxel_shot(tag: String) -> bool:
	# The hand retracts with the bill. Its anchor now belongs to the intact bed.
	if is_resolved:
		return false
	return clear_target(tag, "床底老哥   " + Dialogue.words("debt"))
