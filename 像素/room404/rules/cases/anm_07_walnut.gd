extends "res://room404/rules/anomaly_base.gd"


func prompt(tag: String, _power: bool) -> String:
	return "敲两下提醒 %d/2" % count if tag == anchor and not is_resolved else ""


func on_anchor_interacted(_tag: String) -> Effect:
	count += 1
	is_resolved = count == 2
	return Effect.KNOCK
