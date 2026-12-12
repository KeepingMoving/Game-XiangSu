extends SceneTree

const ROOT := "res://wu_village/morning/"
var failures := 0


func _initialize() -> void:
	if not FileAccess.file_exists(ROOT + "morning_content.gd"):
		push_error("Missing morning morning_content implementation")
		quit(1)
		return
	if _run() and failures == 0:
		print("PASS morning content")
		quit(0)
	else:
		quit(1)


func _check(condition: bool, reason: String) -> void:
	if not condition:
		failures += 1
		push_error(reason)


func _run() -> bool:
	var content = load(ROOT + "morning_content.gd").new()
	if content.load_checked() != OK:
		push_error(content.message)
		return false
	var source: Dictionary = content.data
	var total := 0
	for node in source.nodes.values():
		total += node.choices.size()
	_check(total == 16 and source.nodes.size() == 5, "missing choice or node")
	_check(source.nodes.q01_end.recall.size() == 2, "missing recall")
	for field in ["next", "id", "alt", "reply", "tone"]:
		var bad := source.duplicate(true)
		bad.nodes.q01.choices[0][field] = {
			"next": "@accept:q02", "id": "count_cats", "alt": "", "reply": " ", "tone": "void"
		}[field]
		_check(content.validate(bad) != OK and field in content.message, "bad q01." + field)
	var wrong := source.duplicate(true)
	wrong.nodes.job1.choices[0].next = "@end"
	wrong.nodes.job1.choices[1].next = "@end"
	_check(content.validate(wrong) != OK, "invitation has no acceptance route")
	var missing := source.duplicate(true)
	missing.nodes.erase("door")
	_check(content.validate(missing) != OK, "unresolved target")
	var unknown := source.duplicate(true)
	unknown.nodes.q01_end.recall[0].flag = "not_a_choice"
	_check(content.validate(unknown) != OK, "unknown memory")
	for value in ["1", 1.5, -1, 0, 2]:
		var uneven := source.duplicate(true)
		uneven.starters[0].weight = value
		_check(content.validate(uneven) != OK, "invalid weight " + str(value))
	for value in [null, -1, "30", 1.2]:
		var prize := source.duplicate(true)
		prize.reward.reputation = value
		_check(content.validate(prize) != OK, "invalid prize")
	return true
