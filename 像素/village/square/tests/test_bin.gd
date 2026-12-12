extends SceneTree

const WITNESS_PATH := "res://village/square/witness.gd"
const HOLD_PATH := "res://village/square/rummage.gd"
var _checks: int = 0
var _failed: int = 0


func _initialize() -> void:
	if not ResourceLoader.exists(WITNESS_PATH) or not ResourceLoader.exists(HOLD_PATH):
		printerr("FAIL bin: missing visibility and hold rules")
		quit(1)
		return
	var data: Dictionary = load("res://village/rules/morning_data.tres").load_checked()
	var sight: GDScript = load(WITNESS_PATH)
	var hold: RefCounted = load(HOLD_PATH).new(data.tuning.hold_seconds)
	for row: Array in [
		[12.0, 0.35, true, true], [12.01, 1.0, true, false], [12.0, 0.349, true, false],
		[3.5, -1.0, true, true], [3.51, -1.0, true, false], [3.5, 1.0, false, false],
		[0.0, 0.0, true, true], [2.0, 1.0, false, false], [-1.0, 1.0, true, false],
	]:
		_expect(sight.sees(row[0], row[1], row[2], data.tuning) == row[3], "sight %s" % [row])
	_expect(not hold.advance_hold(1.19, true), "not yet at 1.2 s")
	_expect(not hold.advance_hold(0.1, false) and hold.progress() == 0.0, "cancel before completion")
	for tick: int in range(72):
		_expect(hold.advance_hold(1.0 / 60, true) == (tick == 71), "fixed tick %d" % tick)
	_expect(hold.progress() == 1.0 and not hold.advance_hold(2.0, true), "held key does not repeat")
	hold.reset()
	_expect(hold.progress() == 0 and not hold.advance_hold(0.6, true), "reset and resume")
	_expect(is_equal_approx(hold.progress(), 0.5), "progress ring")
	for caught: bool in [true, false]:
		_test_witness_at_completion(data, sight, hold, caught)
	if _failed == 0:
		print("PASS bin checks=", _checks)
	else:
		printerr("FAIL bin ", _failed, "/", _checks)
	quit(0 if _failed == 0 else 1)


func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		printerr("FAIL: ", label)
		_failed += 1


func _test_witness_at_completion(data: Dictionary, sight: GDScript, hold: RefCounted, caught: bool) -> void:
	var run: RefCounted = load("res://village/rules/morning_run.gd").new(data)
	_expect(not run.submit(&"rummage", {"witnessed": false}).ok, "locked bin")
	run.submit(&"reply", {"choice": 2})
	run.submit(&"draw")
	run.submit(&"pack", {"target": "quest_prop_steel_coil", "distance": 3.0, "clear": true})
	run.submit(&"place", {"on_mat": true})
	run.submit(&"turn_in")
	var state: Dictionary = run.submit(&"gift", {"item": "old_popsicle"}).state
	_expect(state.affinity == 47 and state.reputation == 30 and state.title == "小吴", "ice gift")
	_expect(not run.submit(&"gift", {"item": "old_popsicle"}).ok, "one gift")
	_expect(not run.submit(&"rummage").ok, "visibility required")
	hold.reset()
	for tick: int in range(2):
		var faces_player: bool = caught if tick == 1 else not caught
		if hold.advance_hold(0.6, true):
			var seen: bool = sight.sees(10.0, 1.0 if faces_player else -1.0, true, data.tuning)
			state = run.submit(&"rummage", {"witnessed": seen}).state
	_expect(state.bin == ("caught" if caught else "safe"), "witness at completion")
	_expect(state.items.get("steel_chunk", 0) == 1, "same loot")
	_expect(state.title == ("外乡小伙" if caught else "小吴"), "post-witness title")
	_expect(state.affinity == (32 if caught else 47), "private penalty")
	_expect(state.reputation == (25 if caught else 30), "public penalty")
	_expect(not run.submit(&"rummage", {"witnessed": false}).ok and run.snapshot() == state, "spent bin")
	state = run.submit(&"gift", {"item": "steel_chunk"}).state
	_expect(state.title == "小吴" and state.affinity == (47 if caught else 62), "steel gift")
	_expect(state.reputation == (25 if caught else 30), "cannot buy back reputation")
	_expect(not state.items.has("steel_chunk") and state.gifts == ["old_popsicle", "steel_chunk"], "gift ledger")
