extends SceneTree

const ROOT := "res://wu_village/morning/"
var failures := 0


func _initialize() -> void:
	if not FileAccess.file_exists(ROOT + "session.gd"):
		push_error("Missing morning session implementation")
		quit(1)
		return
	if _run() and failures == 0:
		print("PASS morning store")
		quit(0)
	else:
		quit(1)


func _check(condition: bool, reason: String) -> void:
	if not condition:
		failures += 1
		push_error(reason)


var path := ""
var session: RefCounted
var emissions := 0


func _send(intent: Dictionary) -> void:
	_check(session.submit(intent) == OK, str(intent) + ": " + session.message)


func _resume() -> void:
	var old: Dictionary = session.state.duplicate(true)
	session = load(ROOT + "session.gd").new(path)
	_check(session.start(0, false) == OK and old == session.state, "restart changed state")


func _fail_write(intent: Dictionary) -> void:
	# A directory in place of the pending file forces an actual open failure.
	var blocker := path.path_join("slot0.sav.pending")
	_check(DirAccess.make_dir_absolute(blocker) == OK, "cannot create fixture")
	var prior: Dictionary = session.state.duplicate(true)
	var previous := emissions
	_check(session.submit(intent) != OK, "unwritable accepted")
	_check(session.state == prior and emissions == previous, "published uncommitted result")
	_check(DirAccess.remove_absolute(blocker) == OK, "fixture path not released")
	_resume()


func _write(filename: String, value: String) -> void:
	var file := FileAccess.open(path.path_join(filename), FileAccess.WRITE)
	file.store_string(value)
	file.close()


func _run() -> bool:
	var temp := OS.get_environment("TEMP")
	if temp == "":
		temp = OS.get_environment("TMPDIR")
	if temp == "":
		temp = "/tmp"
	path = temp.path_join("wu_morning_test_" + Crypto.new().generate_random_bytes(8).hex_encode())
	session = load(ROOT + "session.gd").new(path)
	_check(session.start(0, false) != OK, "continue empty slot")
	_check(session.start(0, true) == OK, "new game")
	session.committed.connect(func(_event: Dictionary) -> void: emissions += 1)
	_fail_write({"type": "claim"})
	_send({"type": "claim", "position": [2.0, 0.0, -5.0]})
	_resume()
	_check(not session.state.starter.is_empty() and session.state.shovel == 1, "missing starter")
	_check(session.submit({"type": "claim"}) != OK, "second draw")
	_send({"type": "door"})
	_resume()
	_check("七只" in session.view().reply, "resume original reply")
	for intent in [
		{"type": "next"}, {"type": "choose", "index": 1}, {"type": "next"},
		{"type": "choose", "index": 0}, {"type": "next"},
		{"type": "align"}, {"type": "roll", "notch": 1}, {"type": "roll", "notch": 2}
	]:
		_send(intent)
	_resume()
	_send({"type": "roll", "notch": 3})
	_send({"type": "wedge", "inside": true, "still_seconds": 1.0})
	_resume()
	_send({"type": "talk"})
	_send({"type": "choose", "index": 2})
	session.committed.connect(func(_event: Dictionary) -> void: emissions += 1)
	_fail_write({"type": "confirm"})
	_send({"type": "confirm"})
	_resume()
	_check("豆腐脑" in session.view().reply, "settlement reply")
	_check(session.submit({"type": "confirm"}) != OK and session.state.reputation == 32, "duplicate settlement")
	_send({"type": "next"})
	_send({"type": "next"})
	var first: String = session.state.run_id
	_check(session.start(1, true) == OK and session.state.run_id != first, "same game id")
	_check(session.state.phase == "available" and session.list_slots()[0].phase == "completed", "slot leak")
	_check(session.start(0, false) == OK and session.state.run_id == first, "wrong restored slot")
	_write("slot0.sav", "damaged")
	_check(session.list_slots()[0].backup and session.start(0, false) == OK, "no fallback")
	_check(session.message != "" and session.state.mode == "receipt", "silent fallback")
	_write("slot0.sav.bak", "damaged backup")
	_check(session.start(0, false) != OK and not session.list_slots()[0].valid, "both corrupt")
	_check(FileAccess.get_file_as_string(path.path_join("slot0.sav")) == "damaged", "corrupt data destroyed")
	_write("slot1.sav", "WU_MORNING/99\n")
	_check(session.start(1, false) != OK, "accepted incompatible version")
	# A non-empty destination directory prevents the final rename.
	var blocked_slot := path.path_join("slot1.sav")
	_check(DirAccess.remove_absolute(blocked_slot) == OK, "release slot fixture")
	_check(DirAccess.make_dir_absolute(blocked_slot) == OK, "prepare rename failure")
	_write("slot1.sav/guard", "fixture")
	var preserved: Dictionary = session.state.duplicate(true)
	_check(session.start(1, true) != OK and session.state == preserved, "failed replacement promoted")
	DirAccess.remove_absolute(blocked_slot.path_join("guard"))
	DirAccess.remove_absolute(blocked_slot)
	for file in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	_check(DirAccess.remove_absolute(path) == OK, "test cleanup")
	return true
