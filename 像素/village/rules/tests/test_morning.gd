extends SceneTree

const DATA_PATH := "res://village/rules/morning_data.tres"
const RUN_PATH := "res://village/rules/morning_run.gd"
const COIL := {"target": "quest_prop_steel_coil", "distance": 4.0, "clear": true}
const ICE := {"item": "old_popsicle"}
var _catalog: Resource
var _factory: GDScript
var _data: Dictionary
var _checks: int = 0
var _failed: int = 0


func _initialize() -> void:
	if not ResourceLoader.exists(DATA_PATH) or not ResourceLoader.exists(RUN_PATH):
		printerr("FAIL morning_rules: missing morning data or playable rule entry")
		quit(1)
		return
	_catalog = load(DATA_PATH)
	_factory = load(RUN_PATH)
	_data = _catalog.load_checked()
	if not _data.ok:
		printerr("FAIL morning_rules: ", _data.reason)
		quit(1)
		return
	_test_bad_tables_fail_at_load()
	_test_three_replies_and_turn_in_once()
	_test_bad_facts_do_not_move_coil()
	_test_popsicle_used_once()
	_test_forty_switches_form_of_address()
	if _failed == 0:
		print("PASS morning_rules checks=", _checks)
	else:
		printerr("FAIL morning_rules ", _failed, "/", _checks)
	quit(0 if _failed == 0 else 1)


func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		printerr("FAIL: ", label)
		_failed += 1


func _test_bad_tables_fail_at_load() -> void:
	var tables: Dictionary = {}
	for key: String in ["morning", "npcs", "quests", "items", "abilities", "trash_bins"]:
		tables[key] = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % key))
	var malformed: Dictionary = tables.duplicate(true)
	malformed.quests[0].options[1].bonus_item = "missing"
	_bad_data(malformed, "quests.json", "bonus_item")
	malformed.quests[0].options[1].bonus_item = 1
	_bad_data(malformed, "quests.json", "bonus_item")
	malformed = tables.duplicate(true)
	malformed.quests[0].options.pop_back()
	_bad_data(malformed, "quests.json", "options")
	malformed = tables.duplicate(true)
	malformed.items.append(malformed.items[0])
	_bad_data(malformed, "items.json", "id")
	malformed = tables.duplicate(true)
	malformed.morning.hold_seconds = 0
	_bad_data(malformed, "morning.json", "hold_seconds")
	malformed = tables.duplicate(true)
	malformed.quests[0].rewards.reputation = 1.25
	_bad_data(malformed, "quests.json", "reputation")
	malformed = tables.duplicate(true)
	malformed.trash_bins[0].loot = "unknown_drop"
	_bad_data(malformed, "trash_bins.json", "loot")
	malformed = tables.duplicate(true)
	malformed.quests[0].rewards.unlock_flags = ["side_quests"]
	_bad_data(malformed, "quests.json", "unlock_flags")
	malformed = tables.duplicate(true)
	malformed.abilities[0].target = "missing_prop"
	_bad_data(malformed, "abilities.json", "target")
	malformed = tables.duplicate(true)
	malformed.morning.patrol_pause = 0.5
	_bad_data(malformed, "morning.json", "patrol_pause")
	malformed = tables.duplicate(true)
	malformed.quests[0].options[1].text = malformed.quests[0].options[0].text
	_bad_data(malformed, "quests.json", "text")


func _bad_data(tables: Dictionary, file: String, key: String) -> void:
	var result: Dictionary = _catalog.check_tables(tables)
	_expect(not result.ok and file in result.reason and key in result.reason, file + " / " + key)


func _reject(run: RefCounted, action: StringName, facts: Dictionary = {}) -> void:
	var previous: Dictionary = run.snapshot()
	var result: Dictionary = run.submit(action, facts)
	_expect(not result.ok and not result.reason.is_empty(), "reject " + action)
	_expect(result.events.is_empty() and previous == run.snapshot(), "no side effects " + action)


func _test_three_replies_and_turn_in_once() -> void:
	for i: int in range(3):
		var run: RefCounted = _factory.new(_data)
		var state: Dictionary = run.snapshot()
		_expect(state.step == "reply" and state.affinity == 10 and state.reputation == 0, "fresh run")
		_expect(state.choice == 0 and state.bin == "untouched" and state.items.is_empty(), "fresh inventory")
		_reject(run, &"draw")
		_reject(run, &"reply", {"choice": 4})
		_reject(run, &"reply", {"choice": 0})
		_reject(run, &"pack", COIL)
		var result: Dictionary = run.submit(&"reply", {"choice": i + 1})
		_expect(result.ok and "reply" in result.events and result.state.step == "draw", "reply")
		_expect(result.state.affinity == [12, 15, 11][i] and result.state.choice == i + 1, "reply affinity")
		_expect(result.state.items.get("old_popsicle", 0) == [0, 1, 0][i], "popsicle reward")
		_expect(result.state.reputation == 0, "asking is not a payment")
		_reject(run, &"reply", {"choice": 2})
		result.state.items.clear()
		result.state.items["tamper"] = 10
		_expect(not run.snapshot().items.has("tamper"), "no alias into session")
		result = run.submit(&"draw")
		_expect(result.state.ability == "snake_skin_bag" and result.state.items.rusty_shovel == 1, "free draw")
		_reject(run, &"draw")
		_expect(run.submit(&"pack", COIL).state.step == "place", "carry")
		_reject(run, &"pack", COIL)
		_reject(run, &"turn_in")
		_reject(run, &"place", {"on_mat": false})
		_reject(run, &"place", {"on_mat": 1})
		result = run.submit(&"place", {"on_mat": true})
		_expect(result.state.step == "turn_in" and result.state.reputation == 0, "place without payment")
		_reject(run, &"place", {"on_mat": true})
		result = run.submit(&"turn_in")
		_expect(result.state.step == "complete" and result.state.reputation == 30, "payment once")
		_expect(result.state.affinity == [32, 35, 31][i], "turn-in affinity")
		_expect("trash_rummaging" in result.state.unlocks and "side_quests" in result.state.unlocks, "unlocks")
		_reject(run, &"turn_in")


func _test_bad_facts_do_not_move_coil() -> void:
	var run: RefCounted = _factory.new(_data)
	run.submit(&"reply", {"choice": 2})
	run.submit(&"draw")
	_reject(run, &"pack")
	for invalid: Dictionary in [
		{"distance": 4.01}, {"distance": -1.0}, {"distance": NAN}, {"target": ""}, {"clear": false},
		{"target": null}, {"target": 42}, {"clear": 1}, {"distance": "3.0"},
	]:
		_reject(run, &"pack", COIL.merged(invalid, true))
	_expect(run.snapshot().step == "pack", "coil stays in ditch")
	_reject(run, &"gift", ICE)
	_reject(run, &"eat", {"item": "rusty_shovel"})
	_reject(run, &"unknown")


func _test_popsicle_used_once() -> void:
	var run: RefCounted = _factory.new(_data)
	run.submit(&"reply", {"choice": 2})
	var result: Dictionary = run.submit(&"eat", ICE)
	_expect(result.ok and result.state.ate and "stamina_refilled" in result.events, "eat refills sprint")
	_expect(result.state.affinity == 15 and not result.state.items.has("old_popsicle"), "consume popsicle")
	run.submit(&"draw")
	run.submit(&"pack", COIL)
	run.submit(&"place", {"on_mat": true})
	run.submit(&"turn_in")
	_reject(run, &"gift", ICE)
	_reject(run, &"eat", ICE)


func _test_forty_switches_form_of_address() -> void:
	for start: int in [14, 15]:
		var data: Dictionary = _data.duplicate(true)
		data.npc.initial_affinity = start
		var run: RefCounted = _factory.new(data)
		run.submit(&"reply", {"choice": 2})
		run.submit(&"draw")
		run.submit(&"pack", COIL)
		run.submit(&"place", {"on_mat": true})
		var state: Dictionary = run.submit(&"turn_in").state
		_expect(state.title == ("外乡小伙" if start == 14 else "小吴"), "relationship threshold")
