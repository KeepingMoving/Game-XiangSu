extends SceneTree

const PROFILE_SCRIPT := "res://wu_village/profile/village_profile.gd"

var _checks := 0
var _failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var test_dir := OS.get_environment("TEMP")
	if test_dir.is_empty():
		test_dir = OS.get_environment("TMPDIR")
	if test_dir.is_empty():
		test_dir = "/tmp"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--profile-test-dir="):
			test_dir = argument.trim_prefix("--profile-test-dir=")
	_check(DirAccess.dir_exists_absolute(test_dir), "profile test directory must exist")
	_check(ResourceLoader.exists(PROFILE_SCRIPT), "profile service can be loaded")
	if _failures > 0:
		_finish()
		return

	var profile_script: GDScript = load(PROFILE_SCRIPT)
	var prefix := test_dir.path_join("wu_village_profile_test_%d_%d" % [
		OS.get_process_id(), Time.get_ticks_usec(),
	])
	var reload_path := prefix + "_reload.json"
	var corrupt_path := prefix + "_corrupt.json"
	var backup_path := prefix + "_backup.json"
	var unknown_path := prefix + "_unknown.json"
	_test_reload(profile_script, reload_path)
	_test_corrupt(profile_script, corrupt_path)
	_test_backup(profile_script, backup_path)
	_test_unknown_version(profile_script, unknown_path)
	_test_memory_only(profile_script)
	for path in [reload_path, corrupt_path, backup_path, unknown_path]:
		for suffix in ["", ".tmp", ".bak"]:
			var test_file: String = path + suffix
			if FileAccess.file_exists(test_file):
				DirAccess.remove_absolute(test_file)
	_finish()


func _test_reload(profile_script: GDScript, path: String) -> void:
	var profile = profile_script.new(path)
	_check(not profile.muted and is_equal_approx(profile.sensitivity, 1.0),
		"new profile uses the game's default preferences")
	_check(profile.rules.is_empty() and profile.incidents.is_empty() and profile.endings.is_empty(),
		"new profile has no discoveries")
	_check(is_equal_approx(profile.volume, 1.0) and not profile.fullscreen and not profile.reduced_motion,
		"new profile starts at full volume in windowed mode with motion enabled")
	profile.set_preferences(true, 3.0, -0.5, true, true)
	_check(is_equal_approx(profile_script.new(path).sensitivity, 2.0),
		"preference change saves immediately and clamps to the upper bound")
	_check(is_zero_approx(profile_script.new(path).volume), "volume clamps to zero")
	profile.set_preferences(true, 1.0, 0.35)
	profile.set_preferences(true, 0.2)
	profile.remember_rule(&"R01")
	profile.remember_rule(&"R02")
	profile.remember_rule(&"R01")
	profile.remember_incident(&"E04")
	profile.remember_incident(&"E04")
	profile.remember_ending(&"left_village")
	profile.remember_ending(&"left_village")
	profile.remember_rule(&"")
	profile.rules.clear()

	var reloaded = profile_script.new(path)
	_check(reloaded.muted and is_equal_approx(reloaded.sensitivity, 0.5),
		"new instance restores mute with the lower sensitivity bound")
	_check(is_equal_approx(reloaded.volume, 0.35) and reloaded.fullscreen and reloaded.reduced_motion,
		"omitted optional preferences preserve volume, display, and motion across instances")
	_check(reloaded.rules == [&"R01", &"R02"] and profile.rules == [&"R01", &"R02"],
		"rule order is preserved and repeats, empty IDs, and snapshot mutations are ignored")
	_check(reloaded.incidents == [&"E04"], "an incident is remembered once across instances")
	_check(reloaded.endings == [&"left_village"], "an ending is remembered once across instances")
	_check(not reloaded.market_pass and reloaded.vouchers == 0 and not reloaded.buy_market_pass(),
			"an existing archive can start the village jobs without a ticket")
	_check(reloaded.reward_village_job(&"west_field") and not reloaded.reward_village_job(&"west_field")
			and not reloaded.reward_village_job(&"missing_job"), "only known completed jobs pay once")
	var cashier = profile_script.new(path)
	_check(cashier.vouchers == 1 and cashier.buy_market_pass() and not cashier.buy_market_pass(),
			"earned vouchers reload and the first purchase spends exactly one")
	var returning = profile_script.new(path)
	_check(returning.market_pass and returning.vouchers == 0 and not returning.reward_village_job(&"west_field")
			and returning.endings == reloaded.endings, "the pass, claimed job and previous archive survive relaunch")


func _test_corrupt(profile_script: GDScript, path: String) -> void:
	_check(_write_fixture(path, "{broken"), "write corrupt profile fixture")
	var profile = profile_script.new(path)
	_check(not profile.muted and is_equal_approx(profile.sensitivity, 1.0),
		"malformed profile uses default preferences")
	_check(profile.rules.is_empty() and profile.incidents.is_empty() and profile.endings.is_empty(),
		"malformed profile uses an empty archive")
	profile.remember_incident(&"E06")
	_check(profile_script.new(path).incidents == [&"E06"], "a valid save replaces a corrupt profile")


func _test_backup(profile_script: GDScript, path: String) -> void:
	var profile = profile_script.new(path)
	profile.remember_rule(&"R02")
	profile.remember_incident(&"E06")
	_check(_write_fixture(path, "{broken"), "damage primary profile with a previous valid save")
	var recovered = profile_script.new(path)
	_check(recovered.rules == [&"R02"], "invalid primary profile falls back to the prior valid save")
	recovered.remember_ending(&"stayed")
	var reloaded = profile_script.new(path)
	_check(reloaded.rules == [&"R02"] and reloaded.endings == [&"stayed"],
		"a profile recovered from backup can save and reload again")


func _test_unknown_version(profile_script: GDScript, path: String) -> void:
	_check(_write_fixture(path, '{"version":999,"muted":true,"rules":["R07"]}'),
		"write profile in an unknown format version")
	var profile = profile_script.new(path)
	_check(not profile.muted and profile.rules.is_empty(), "unrecognized version uses profile defaults")


func _test_memory_only(profile_script: GDScript) -> void:
	var profile = profile_script.new("")
	profile.set_preferences(true, 1.5, 1.4)
	_check(is_equal_approx(profile.volume, 1.0), "volume clamps to one")
	profile.set_preferences(true, 1.5, 0.6)
	profile.set_preferences(false, NAN, INF)
	profile.remember_incident(&"E05")
	_check(not profile.muted and is_equal_approx(profile.sensitivity, 1.5)
		and profile.incidents == [&"E05"], "memory-only profile stores state and ignores non-finite sensitivity")
	_check(is_equal_approx(profile.volume, 0.6), "non-finite volume keeps the current preference")
	_check(profile_script.new("").incidents.is_empty(), "memory-only profiles are independent")


func _write_fixture(path: String, contents: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	return file != null and file.store_string(contents)


func _check(value: bool, message: String) -> void:
	_checks += 1
	if not value:
		_failures += 1
		printerr("FAIL ", message)


func _finish() -> void:
	print("WU_VILLAGE PROFILE: %d assertions, %d failures" % [_checks, _failures])
	quit(1 if _failures else 0)
