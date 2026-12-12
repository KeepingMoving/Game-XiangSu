extends SceneTree

const ROOT := "res://wu_village/morning/"
var failures := 0


func _initialize() -> void:
	if not FileAccess.file_exists(ROOT + "quest.gd"):
		push_error("Missing morning quest implementation")
		quit(1)
		return
	if _run() and failures == 0:
		print("PASS morning quest")
		quit(0)
	else:
		quit(1)


func _check(condition: bool, reason: String) -> void:
	if not condition:
		failures += 1
		push_error(reason)


var quest: RefCounted
var state: Dictionary


func _act(action: String, extra: Dictionary = {}, valid := true) -> void:
	var intent := extra.merged({"type": action})
	var before := state.duplicate(true)
	var result: Dictionary = quest.propose(state, intent)
	_check(before == state, "proposal changed input")
	_check(result.ok == valid, "%s failed at %s" % [intent, state.mode])
	if result.ok:
		state = result.state


func _accept() -> void:
	if not state.fallen:
		_act("fall")
	_act("talk")
	_act("choose", {"index": 1})
	_act("next")


func _park() -> void:
	if not state.fallen:
		_act("fall")
	_act("align")
	_act("roll", {"notch": 2}, false)
	_act("roll", {"notch": 1, "event_id": "first"})
	_act("roll", {"notch": 2, "event_id": "first"}, false)
	_act("roll", {"notch": 2})
	_act("roll", {"notch": 3})
	_act("wedge", {"inside": false, "still_seconds": 2.0}, false)
	_act("wedge", {"inside": true, "still_seconds": 0.99}, false)
	_act("wedge", {"inside": true, "still_seconds": 1.0})
	_check(state.parked, "wedge missing")


func _settle() -> void:
	_act("choose", {"index": 2})
	_check(state.mode == "preview" and state.phase == "ready", "settled before confirmation")
	_act("back")
	_check(not state.flags.has("tofu"), "cancel recorded")
	_act("choose", {"index": 2})
	_act("confirm")
	_check("豆腐脑" in state.reply, "missing answer")
	_act("confirm", {}, false)
	_act("next")
	_check(state.mode == "receipt", "missing receipt")
	_act("next")
	_act("talk")
	_check(state.mode == "receipt", "revisit")
	_act("next")


func _all_answers() -> bool:
	# Reach each node through actual choices, then verify every displayed answer.
	for node in ["q01", "door", "weight", "job1", "q01_end"]:
		state = quest.begin(node, 11)
		if node == "q01_end":
			_accept()
			_park()
			_act("claim")
		elif node == "job1":
			_act("fall")
		_act("talk")
		if node in ["door", "weight"]:
			_act("choose", {"index": 0 if node == "door" else 2})
			_act("next")
		_check(state.node == node, "unreachable " + node)
		var base := state.duplicate(true)
		for i in (4 if node == "q01" else 3):
			var original := ""
			for alternate in [false, true]:
				state = base.duplicate(true)
				if alternate:
					_act("alt")
				var said: String = quest.view(state).choices[i]
				_act("choose", {"index": i})
				if node == "q01_end":
					_act("confirm")
				_check(state.selected == said and state.reply != "", "missing answer")
				if alternate:
					_check(state.reply == original, "wording changed meaning")
				original = state.reply
	return true


func _run() -> bool:
	var content = load(ROOT + "morning_content.gd").new()
	if content.load_checked() != OK:
		return false
	quest = load(ROOT + "quest.gd").new(content.data)
	_check(_all_answers(), "incomplete dialogue traversal")
	state = quest.begin("dedup", 42)
	var result: Dictionary = quest.propose(state, {"type": "fall"})
	state = result.state
	_act("claim", {"event_id": result.event.event_id}, false)
	state = quest.begin("wrong_target", 41)
	_act("claim", {"target_id": "delivery_coil"}, false)
	var draws := {}
	for seed_value in 50:
		state = quest.begin("new", seed_value)
		_act("claim")
		draws[state.starter] = true
		_act("claim", {}, false)
		_check(state.shovel == 1, "duplicate shovel")
	_check(draws.size() == 3, "unreachable starter")
	for order in ["abc", "acb", "bac", "bca", "cab", "cba"]:
		state = quest.begin(order, 7)
		_act("claim", {"run_id": "old"}, false)
		_act("cast", {}, false)
		_act("roll", {"notch": 1}, false)
		for i in 3:
			match order[i]:
				"a": _accept()
				"b": _act("claim")
				"c": _park()
			_check((state.phase == "ready") == (i == 2), "early turn-in " + order)
		_act("talk")
		_check("一只手" in quest.view(state).prompt, "invented memory")
		_settle()
		_check(state.reputation == 30 and state.affinity == 20 and state.shovel == 1, "duplicate award")
	for start_choice in 4:
		state = quest.begin("start", 8)
		_act("talk")
		var first: Array = quest.view(state).choices
		for i in 3:
			_act("alt")
		_check(quest.view(state).choices != first and state.flags.is_empty(), "alternate changed facts")
		_act("choose", {"index": start_choice})
		var answer: String = state.reply
		_act("choose", {"index": 2}, false)
		_check(answer == state.reply, "rapid double answer")
		_act("next")
		if start_choice == 3:
			_check(state.phase == "available" and state.mode == "world", "silent accept")
			continue
		if start_choice == 1:
			_act("back")
			_act("talk")
			_act("choose", {"index": 2})
			_act("next")
		_act("choose", {"index": 0})
		_act("next")
		_act("choose", {"index": 2})
		_act("next")
		_check(state.phase == "available" and state.reputation == 0, "defer issued reward")
		_accept()
		_park()
		_act("claim")
		_act("talk")
		if start_choice in [1, 2]:
			_check("画还没干" in quest.view(state).prompt, "weight recall priority")
		_settle()
		_check(state.ice_pop == (1 if start_choice == 1 else 0), "wrong once bonus")
		_check(state.reputation == [30, 32, 31][start_choice], "wrong tone payout")
	for initial in [-100, 99]:
		state = quest.begin("limits", 13)
		state.affinity = initial
		_act("door")
		_act("next")
		_act("choose", {"index": 2})
		_act("next")
		_act("choose", {"index": 0})
		_act("next")
		_act("claim")
		_park()
		_act("talk")
		_check("七只" in quest.view(state).prompt, "lost cat memory")
		_settle()
		_check(state.affinity == (-65 if initial < 0 else 100), "affinity bonus or cap")
	return true
