extends "res://wu_village/tests/test_boot_route.gd"

const REVIEW := "res://wu_village/art_review/street.tscn"
const PRODUCTION := "res://wu_village/world/village.tscn"
# Identical ground positions, headings and lens for the approval baseline and the release.
const VIEWS := {
	"01-service": Vector4(0.4, 0.04, 8.5, -0.82),
	"02-station": Vector4(4.0, 0.04, 11.5, -1.40),
	"03-sugarcane": Vector4(-3.5, 0.04, -9.4, 0.81),
	"04-west-lane": Vector4(-13.3, 0.04, 0.3, -0.80),
	"05-ancestral-hall": Vector4(8.3, 0.04, -16.8, -0.25),
	"06-shop": Vector4(9.85, 0.04, -5.38, -0.41),
	"07-square": Vector4(12.2, 0.04, -2.7, -0.59),
	"08-register": Vector4(10.48, 0.04, -19.8, 0.04),
	"09-kennel": Vector4(13.46, 0.04, -4.9, -0.52),
}


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	for argument: String in args:
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
	var reference := args.has("--baseline")
	var entry: String = REVIEW if reference else ProjectSettings.get_setting_with_override("application/run/main_scene")
	if not reference:
		_check(entry == PRODUCTION, "project manager and ordinary release must open the production village")
		if failures:
			quit(1)
			return
	game = (load(entry) as PackedScene).instantiate()
	game.profile_path = ""
	root.add_child(game)
	await _frames(15)
	_check(game.mode == Game.Mode.TITLE, "opens with the title")
	_key(KEY_ENTER, true)
	await _frames(2)
	_key(KEY_ENTER, false)
	await _frames(15)
	_check(game.mode == Game.Mode.PLAYING, "Enter starts the live game")
	if not reference:
		for node_name: String in ["ShopExterior", "OldLocust", "VillageStation", "AncestralHall", "DogKennel", "SquareHens"]:
			_check(game.world.has_node(NodePath(node_name)), "production landmark " + node_name)
		_check(game.world.active_targets.has(&"cane") and game.world.active_targets.has(&"station"),
			"field and station keep their real gameplay anchors")
		var tree: Node3D = game.world.get_node("OldLocust")
		_check(tree.position.distance_to(game.world.targets[&"work_c"]) < 4.0,
			"the tree errand is actually signposted at the red-ribbon locust")
		var baked := ResourceLoader.load("res://wu_village/production/courtyard_soil.res")
		_check(game.world.get_node("StreetApron").mesh == baked, "formal street loads its prebaked soil")
		var director: Node3D = game.world.get_node("Director")
		var office: Node3D = game.world.get_node("ArrivalFrontage/ServiceOffice")
		_check(director.position.z > office.position.z + 2.5 + 0.20 and
			director.position.distance_to(game.world.director_at) < 0.65,
			"the director stands outside the service window and in reach of its interaction")
	var logbook := {}
	for id: String in VIEWS:
		var pose: Vector4 = VIEWS[id]
		game.player.relocate(Vector3(pose.x, pose.y, pose.z), pose.w)
		await _frames(12)
		_check(is_equal_approx(game.player.camera.fov, 75), "game lens " + id)
		if not reference and id == "08-register":
			var place: Label = game.hud.overlay.find_child("VillageName", true, false)
			_check(place != null and place.text == "吴氏祠堂", "minimap identifies the hall from the visitor approach")
			var sign: Node3D = game.world.get_node("AncestralHall/CarvedSign")
			var pole: Vector3 = game.world.get_node("LaneLandmarks").pole_at
			var camera := game.player.camera
			_check(absf(camera.unproject_position(sign.global_position).x -
				camera.unproject_position(pole + Vector3.UP * 2.2).x) > root.get_visible_rect().size.x * 0.10,
				"the loudspeaker pole clears the hall entrance in the approach camera")
		logbook[id] = {"position": str(game.player.global_position), "yaw": game.player.yaw,
			"camera": str(game.player.camera.global_transform), "fov": game.player.camera.fov,
			"cash": game.state.cash, "entry": entry}
		await _shot(id)
	if not _shots.is_empty():
		var manifest := FileAccess.open(_shots.path_join("cameras.json"), FileAccess.WRITE)
		manifest.store_string(JSON.stringify(logbook, "\t"))
		manifest.close()
	game.queue_free()
	await _frames(10)
	print("PRODUCTION TOUR: %d assertions, %d failures" % [checks, failures])
	quit(1 if failures else 0)
