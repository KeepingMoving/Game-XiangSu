extends "res://room404/rules/anomaly_base.gd"


func prompt(tag: String, _power: bool) -> String:
	return "赛博上香 %d/3" % count if tag == anchor and not is_resolved else ""


func on_anchor_interacted(_tag: String) -> Effect:
	count += 1
	is_resolved = count == 3
	return Effect.INCENSE
