extends SceneTree

const RULES := "res://pawn/rules/run_state.gd"

var _checks := 0
var _failures := 0


func _initialize() -> void:
	if not ResourceLoader.exists(RULES):
		printerr("FAIL: missing playable run rules: ", RULES)
		quit(1)
		return
	var rules: Script = load(RULES)
	var folder := "user://pawn-test-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		printerr("FAIL: could not create isolated profile fixture")
		quit(1)
		return
	var path := folder.path_join("save.cfg")
	_test_outcomes(rules, path)
	_test_save_failure(rules, folder)
	_expect(DirAccess.remove_absolute(path) == OK, "test profile cleanup")
	_expect(DirAccess.remove_absolute(folder) == OK, "fixture cleanup")
	print("PAWN_RULE_CHECK checks=%d failures=%d" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _test_outcomes(rules: Script, path: String) -> void:
	var run = rules.new()
	_expect(run.load_profile(path), "new profile")
	_expect(run.start_run(73) and run.run_seed == 73, "fixed seed")
	_expect(not run.start_run(74) and run.run_seed == 73, "double start preserves expedition")
	_expect(not run.open_dock() and not run.extract(), "closed dock blocks extraction")
	_expect(not run.fulfill_contract() and not run.unseal_bell(), "missing items block actions")
	_expect(run.take_stamp() and not run.take_stamp(), "one stamp per expedition")
	_expect(run.open_dock() and not run.open_dock(), "dock opens once")
	_expect(run.take_bell() and not run.take_bell() and run.bell_value() == 3, "sealed cargo")
	_expect(run.extract() and run.last_payout == 3 and not run.ever_cleared, "ordinary extraction")
	_expect(not run.extract() and not run.fall() and run.wallet == 3, "settlement is final")
	_expect(run.start_run(73) and not run.has_bell and not run.dock_open, "clean replay")
	_expect(run.find_name() and run.fulfill_contract() and not run.dock_open, "clear before opening dock")
	_expect(not run.fulfill_contract() and not run.extract(), "clear cannot grant a free exit")
	var reopened = rules.new()
	_expect(reopened.load_profile(path) and reopened.ever_cleared and reopened.wallet == 3, "first clear persisted immediately")
	_expect(run.take_bell() and run.unseal_bell() and run.bell_value() == 1, "broken seal reduces price")
	_expect(not run.unseal_bell(), "cannot break the seal twice")
	_expect(run.fall() and not run.has_bell and run.last_payout == 0 and run.wallet == 3, "fall drops cargo")
	_expect(not run.active and not run.fall() and run.ever_cleared, "clear survives death")
	_expect(run.start_run() and run.run_seed >= 0 and not run.contract_done, "new contract with remembered first clear")
	_expect(run.take_stamp() and run.open_dock() and run.find_name() and run.fulfill_contract(), "replay can clear again")
	_expect(run.take_bell() and run.unseal_bell() and run.extract(), "clear followed by extraction")
	_expect(run.wallet == 4 and run.last_payout == 1, "opened cargo retained its lower value")
	_expect(reopened.start_run(12) and reopened.take_stamp() and reopened.open_dock(), "second local run")
	_expect(reopened.take_bell() and reopened.extract() and reopened.wallet == 7, "settlement adds to latest warehouse balance")
	_expect(run.load_profile(path) and run.wallet == 7 and run.ever_cleared, "saved wallet and first clear reload together")
	_expect(run.start_run(2) and run.take_stamp() and run.open_dock() and run.extract() and run.last_payout == 0, "empty extraction allowed")


func _test_save_failure(rules: Script, folder: String) -> void:
	var path := folder.path_join("blocked.cfg")
	var run = rules.new()
	_expect(run.load_profile(path) and run.start_run(1), "failure fixture")
	_expect(run.take_stamp() and run.open_dock() and run.take_bell() and run.find_name(), "carry valuable cargo")
	_expect(DirAccess.make_dir_absolute(path) == OK, "create unwritable destination")
	_expect(not run.fulfill_contract() and not run.ever_cleared and not run.last_error.is_empty(), "failed first-clear save can retry")
	_expect(not run.extract() and run.active and run.has_bell and run.wallet == 0, "failed payout preserves expedition")
	_expect(DirAccess.remove_absolute(path) == OK, "restore writable destination")
	_expect(run.fulfill_contract() and run.extract() and run.wallet == 3, "retry commits exactly once")
	var bad := ConfigFile.new()
	bad.set_value("profile", "version", 999)
	_expect(bad.save(path) == OK, "invalid version fixture")
	_expect(not run.load_profile(path) and not run.start_run(1), "unknown profile version protected")
	var check := ConfigFile.new()
	_expect(check.load(path) == OK and check.get_value("profile", "version") == 999, "unreadable profile remains intact")
	_expect(DirAccess.remove_absolute(path) == OK, "invalid profile cleanup")


func _expect(ok: bool, label: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("FAIL: ", label)
