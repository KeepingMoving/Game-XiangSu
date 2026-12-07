extends SceneTree

# Drives the shipped main scene with actual viewport key events and physics ray queries.
# Teleporting between known standing positions and freezing enemy movement removes timing noise.
const MainScene = preload("res://remnant/main.tscn")
var game
var checks := 0
var failures := 0
var save_path := ""


func _initialize() -> void:
	call_deferred("_exercise")


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)


func _exercise() -> void:
	var folder := OS.get_environment("REMNANT_TEST_TEMP")
	if folder.is_empty():
		folder = "user://"
	save_path = folder.path_join("remnant-scene-test-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()])
	game = MainScene.instantiate()
	game.profile_path = save_path
	root.add_child(game)
	await process_frame
	_check(game.panel == "home", "shop is the default scene entry")
	await _normal_route()
	if failures == 0:
		await _seal_route()
	if is_instance_valid(game):
		game.queue_free()
	await process_frame
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	if FileAccess.file_exists(save_path + ".prev"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path + ".prev"))
	print("REMNANT_PLAYTHROUGH checks=%d failures=%d" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _start() -> void:
	game._action("start")
	await physics_frame
	await physics_frame
	_check(game.panel == "field" and game.walker.camera.current and game.rules.active, "deployed in first-person field")
	for enemy in game.enemies:
		enemy.set_physics_process(false)


func _wait_physics(frames: int) -> void:
	for i in frames:
		await physics_frame


func _key(code: Key) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = code
	key.keycode = code
	key.pressed = true
	root.push_input(key, true)
	key = key.duplicate()
	key.pressed = false
	root.push_input(key, true)


func _stand(pos: Vector3) -> void:
	game.walker.position = pos
	game.walker.velocity = Vector3.ZERO
	await _wait_physics(12)


func _interact(id: String, stand: Vector3, use_click := false) -> void:
	await _stand(stand)
	var pos: Vector3 = game.station.marker(id)
	game.walker.camera.look_at(pos)
	var seen: String = game._target()
	_check(seen == id, "%s visible from %s (actual %s, feet %s)" % [id, stand, seen, game.walker.position])
	_check(game.walker.is_on_floor(), "%s station is a supported standing location" % id)
	if seen != id:
		return
	if use_click:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		root.push_input(click, true)
		click = click.duplicate()
		click.pressed = false
		root.push_input(click, true)
	else:
		_key(KEY_E)


func _normal_route() -> void:
	await _start()
	_key(KEY_V)
	_check(game.walker.third_person, "V toggles third person from actual input")
	_key(KEY_V)
	_key(KEY_TAB)
	_check(game.panel == "bag", "Tab opens inventory")
	_key(KEY_TAB)
	await _interact("curio", Vector3(-9.8, 0.12, 6.67))
	await _interact("battery1", Vector3(10.1, 0.12, 5.5))
	await _interact("battery2", Vector3(8.3, 0.14, -15.95))
	_check(game.rules.battery_count() == 2, "station B2 and C1 cells physically collected")
	await _interact("shaft", Vector3(17.8, 0.65, -9.45))
	_check(game.rules.shaft_state == "running" and game.rules.battery_count() == 0, "actual shaft starts, consumes cells")
	game._process(25.05)
	await _interact("shaft", Vector3(17.8, 0.65, -9.45))
	_check(game.panel == "result" and not game.rules.active, "actual shaft returns to settlement")
	_check(game.rules.last_result.get("survived", false) and not game.rules.profile.closed and game.rules.profile.stock.size() == 1, "normal route outcome and loot")
	if failures:
		return
	game._action("home")
	game._action("shop")
	game._action("appraise")
	_check(game.rules.profile.stock[0].known, "actual shop appraisal")
	game._action("exhibit")
	_check(game.rules.profile.display.size() == 1 and game.rules.profile.stock.is_empty(), "actual collection")
	game._action("home")


func _enemy(kind: String) -> CharacterBody3D:
	for enemy in game.enemies:
		if is_instance_valid(enemy) and enemy.kind == kind:
			return enemy
	return null


func _shoot_encounter(kind: String) -> void:
	var mob = _enemy(kind)
	if not is_instance_valid(mob):
		_check(false, "%s present" % kind)
		return
	var position_to_use: Vector3 = mob.global_position + Vector3(0.0, 0.12, 3.2)
	await _stand(position_to_use)
	game.walker.camera.look_at(mob.aim_point())
	var hit: Dictionary = game.walker.target_ray(12.0)
	_check(hit.get("collider") == mob, "%s has direct line of fire" % kind)
	if hit.get("collider") != mob:
		return
	var fired := 0
	var saw_rage := false
	while is_instance_valid(mob) and not mob.is_queued_for_deletion() and fired < 45:
		if game.walker.ammo == 0:
			_key(KEY_R)
			await _wait_physics(90)
		game.walker.camera.look_at(mob.aim_point())
		_key(KEY_J)
		fired += 1
		if kind == "boss" and game.rules.boss_dark:
			saw_rage = true
		await _wait_physics(16)
	_check(not is_instance_valid(mob) or mob.is_queued_for_deletion(), "%s defeated through real weapon inputs in %d shots" % [kind, fired])
	if kind == "boss":
		_check(saw_rage, "boss crossed rage threshold and continuous darkness")


func _seal_route() -> void:
	await _start()
	await _interact("blast", Vector3(-18.2, 0.11, -12.1))
	_check(not game.rules.blast_open, "blast door refuses entry without station token")
	await _shoot_encounter("guard")
	_check(game.rules.token, "actual guard death issued token")
	await _interact("blast", Vector3(-18.2, 0.11, -12.1))
	_check(game.rules.blast_open and not game.station.get_node("Door_blast").visible, "token physically opens blast door")
	await _shoot_encounter("boss")
	_check(game.rules.boss_dead and not game.rules.profile.closed, "boss physical death has not yet sealed rift")
	if failures:
		return
	await _interact("sun", Vector3(-31.3, 0.12, -17.4))
	await _interact("pillar", Vector3(-34.3, 0.12, -14.25), true)
	_check(game.rules.sealed and game.rules.shaft_state == "idle" and game.rules.battery_count() == 0, "actual pillar seals without a shaft activation")
	_check(game.station.get_node("Door_blast").visible and game.rules.time_left > 44, "collapse closes blast door and starts independent timer")
	await _interact("lift", Vector3(-43.0, 0.12, -22.05))
	_check(game.panel == "result" and game.rules.last_result.get("sealed", false) and game.rules.last_result.get("survived", false), "actual rear lift returns to sealed settlement")
	_check(game.rules.profile.closed and game.rules.profile.stock.size() == 1 and game.rules.profile.merit == 1, "physical sun reward, merit and city status")
	game._action("home")
	game._action("shop")
	game._action("appraise")
	var earned: int = int(game.rules.profile.money)
	game._action("sell")
	_check(int(game.rules.profile.money) > earned and game.rules.profile.stock.is_empty(), "shop converts physical sun reward once")
