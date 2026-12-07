extends SceneTree

const Run = preload("res://remnant/rules/run.gd")
var failures := 0
var checks := 0


func _initialize() -> void:
	_normal_exit()
	_seal_and_replay()
	_failure_and_pressure()
	_inventory()
	_time_and_relic()
	_snapshot_recovery()
	print("REMNANT_RULES checks=%d failures=%d" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _check(condition: bool, what: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL ", what)


func _new_run() -> RefCounted:
	var run = Run.new()
	run.load_profile("")
	run.start_run()
	return run


func _reach_core(run: RefCounted) -> void:
	run.defeat("guard")
	run.interact("blast")
	run.defeat("boss")


func _normal_exit() -> void:
	var run = _new_run()
	run.interact("shaft")
	run.interact("battery1")
	run.interact("battery1")
	run.interact("shaft")
	_check(run.shaft_state == "idle" and run.battery_count() == 1, "T01 distinct batteries required")
	run.interact("curio")
	run.interact("battery2")
	run.interact("shaft")
	_check(run.shaft_state == "running" and run.battery_count() == 0, "T02 activation consumes components")
	run.tick(24.9)
	run.interact("shaft")
	_check(run.active, "T02 countdown cannot be skipped")
	run.tick(0.2)
	_check(run.active and run.shaft_state == "open", "T02 wait opens exit without forcing extraction")
	run.interact("shaft")
	_check(not run.active and run.last_result.survived and not run.profile.closed, "T02 extract without sealing")
	_check(run.profile.stock.size() == 1 and run.profile.crisis == 1, "T02 carried find and city pressure")
	var value: int = int(run.profile.stock[0].value)
	run.appraise()
	run.appraise()
	var money: int = int(run.profile.money)
	run.sell()
	run.sell()
	_check(run.profile.money == money + value and run.profile.stock.is_empty(), "T12 immutable value and sell once")
	run.buy_kit()
	var funds_after_kit: int = int(run.profile.money)
	run.buy_kit()
	_check(int(run.profile.kit) == 1 and int(run.profile.money) == funds_after_kit, "single paid loadout reservation")
	run.start_run()
	_check(run.bonus_kit and int(run.profile.kit) == 0, "loadout consumed once")


func _seal_and_replay() -> void:
	var run = _new_run()
	run.interact("pillar")
	run.interact("blast")
	run.defeat("boss")
	_check(not run.blast_open and not run.boss_dead and not run.sealed, "T03 respect stage order")
	_reach_core(run)
	_check(not run.profile.closed and run.shaft_state == "idle", "T03 boss needs no batteries; kill alone leaves rift open")
	run.interact("sun")
	run.interact("pillar")
	_check(run.profile.closed and run.time_left == 45 and run.profile.merit == 1, "T03 seal before evacuation")
	var balance: int = int(run.profile.money)
	run.interact("pillar")
	run.interact("curio")
	_check(run.bag.size() == 1 and int(run.profile.money) == balance, "seal cannot duplicate reward or unlock more looting")
	run.interact("shaft")
	_check(run.active, "collapse forbids ordinary exit")
	run.interact("lift")
	_check(run.last_result.survived and run.last_result.sealed and run.profile.stock.size() == 1, "T05 emergency exit and physical boss loot")
	run.appraise()
	run.exhibit()
	run.sell()
	_check(run.profile.display.size() == 1 and run.profile.stock.is_empty() and int(run.profile.money) == balance, "T12 exhibit excludes sale")
	_check(not run.start_run(), "T13 closed formal rift rejects new deployment")
	var state: Dictionary = run.profile.duplicate(true)
	_check(run.start_run(true), "T13 explicit replay")
	_reach_core(run)
	run.interact("sun")
	run.interact("pillar")
	run.interact("lift")
	_check(run.profile == state and int(run.last_result.reward) == 0, "T13 replay cannot change field progress or inventory")


func _failure_and_pressure() -> void:
	var run = _new_run()
	_reach_core(run)
	run.fail()
	_check(not run.profile.closed and not run.last_result.sealed and int(run.profile.crisis) == 1, "T04 boss death without seal")
	run.start_run()
	run.interact("curio")
	run.toggle_safe(run.bag[0].id)
	run.interact("pack")
	run.fail()
	_check(run.last_result.kept.size() == 1 and run.last_result.lost.size() == 1, "T07 safe box vs regular losses")
	run.start_run()
	run.tick(1081)
	_check(run.profile.crisis == 3 and not run.active, "T08 three unsealed actions cause backflow")
	run.profile.money = 0
	run.buy_kit()
	_check(run.start_run() and not run.bonus_kit, "T14 free field kit permits recovery")
	_reach_core(run)
	run.interact("sun")
	run.tick(1079)
	run.interact("pillar")
	run.tick(2)
	_check(run.active and is_equal_approx(run.time_left, 43.0), "T06 crisis remediation and independent collapse timer")
	run.tick(43)
	_check(run.profile.closed and run.profile.crisis == 0 and not run.last_result.survived and run.last_result.lost.size() == 1, "T06 city retained despite collapse failure")


func _inventory() -> void:
	var run = _new_run()
	run.interact("chest")
	_check(run.bag.is_empty(), "T10 optional vault begins locked")
	run.interact("key")
	run.interact("lock")
	run.interact("chest")
	run.interact("curio")
	run.interact("pack")
	run.interact("battery1")
	run.interact("battery2")
	var commodity: String = run.bag[0].id
	run.toggle_safe(commodity)
	run.discard(run.bag[3].id)
	_check(run.safe_used() == 0 and run.battery_count() == 2 and run.grid_used() == 7, "large pieces and components cannot bypass storage")
	_reach_core(run)
	run.interact("sun")
	_check(run.bag.size() == 5, "six ordinary cargo slots protected from overflow")
	run.toggle_safe(run.bag[1].id)
	run.toggle_safe(run.bag[2].id)
	run.interact("sun")
	_check(run.grid_used() == 8 and run.safe_used() == 2 and run.weight() > 8, "two dark slots free space for larger find")
	run.toggle_safe(run.bag[1].id)
	_check(run.safe_used() == 2, "no moving out of dark slot into full bag")


func _time_and_relic() -> void:
	var run = _new_run()
	run.tick(119.9)
	_check(not run.pulse_dark, "T09 safe before first pulse")
	run.tick(0.2)
	_check(run.pulse_dark, "T09 first pulse at 120s")
	run.defeat("guard")
	run.interact("blast")
	run.set_boss_rage()
	run.tick(20)
	_check(not run.pulse_dark and run.boss_dark, "T09 permanent boss darkness overrides pulse recovery")
	var charge: int = run.relic_charges
	run.burn()
	run.burn("lock")
	_check(run.lock_open and run.relic_charges == charge - 2, "T11 flame and lock draw from same charges")
	run.burn("lock")
	_check(run.relic_charges == charge - 2, "T11 no charge spent on an open lock")
	run.fail()
	run.toggle_brooch()
	run.start_run()
	run.burn("lock")
	_check(not run.lock_open and run.relic_charges == 0, "T10 optional relic can stay at home")
	run.interact("key")
	run.interact("lock")
	_check(run.lock_open, "T10 key is alternate vault approach")


func _snapshot_recovery() -> void:
	var folder := OS.get_environment("REMNANT_TEST_TEMP")
	if folder.is_empty():
		folder = "user://"
	var path := folder.path_join("remnant-rules-test-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()])
	var run = Run.new()
	run.load_profile(path)
	run.start_run()
	run.interact("curio")
	run.toggle_safe(run.bag[0].id)
	_reach_core(run)
	run.interact("sun")
	run.interact("pillar")
	_check(run.save_warning.is_empty(), "write durable checkpoint")
	var reload = Run.new()
	reload.load_profile(path)
	_check(reload.profile.closed and int(reload.profile.merit) == 1 and int(reload.profile.money) == int(run.profile.money), "T06 reload after seal keeps merit and bounty")
	_check(not reload.active and reload.last_result.lost.size() == 1 and reload.last_result.kept.size() == 1, "interrupted escape settles physical loot")
	var credited: int = int(reload.profile.money)
	var saved_item_id: String = reload.profile.stock[0].id
	reload.load_profile(path)
	_check(int(reload.profile.money) == credited and int(reload.profile.merit) == 1 and reload.profile.stock.size() == 1 and reload.profile.stock[0].id == saved_item_id and reload.profile.pending.is_empty(), "second reload cannot duplicate proceeds")
	reload.appraise()
	var value: int = int(reload.profile.stock[0].value)
	reload.load_profile(path)
	_check(bool(reload.profile.stock[0].known) and int(reload.profile.stock[0].value) == value, "T12 identified value persists")
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if FileAccess.file_exists(path + ".prev"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path + ".prev"))
