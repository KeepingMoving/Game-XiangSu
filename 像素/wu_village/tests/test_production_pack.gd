extends SceneTree

const ENTRY := "res://wu_village/world/village.tscn"
const PRODUCTION_MAP := "res://wu_village/production/production_map.gd"
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL production export: ", reason)


func _run() -> void:
	var entry: String = ProjectSettings.get_setting_with_override("application/run/main_scene")
	_check(entry == ENTRY, "selected main scene is " + entry)
	var packed := ResourceLoader.load(entry) as PackedScene
	_check(packed != null, "the selected scene can be loaded from this pack")
	if packed:
		var game := packed.instantiate()
		root.add_child(game)
		await physics_frame
		_check(game.name == &"WuVillage", "expected the production scene root")
		var world := game.get("world") as Node
		var map_script := world.get_script() as Script if world else null
		_check(map_script != null and map_script.resource_path == PRODUCTION_MAP,
			"the entry must mount the production map")
		if world:
			for landmark in ["ShopExterior", "VillageStation", "AncestralHall", "DogKennel", "SquareHens"]:
				_check(world.has_node(NodePath(landmark)), "missing the authored landmark " + landmark)
			var targets: Dictionary = world.get("active_targets")
			for id: StringName in [&"red_rope", &"chicken", &"ancestor_scroll"]:
				_check(targets.has(id), "missing release interaction " + str(id))
		var hud: Node = game.get("hud")
		_check(hud != null and hud.get("broadcast") != null, "missing release broadcast")
		var art := game.find_child("CoverArt", true, false) as TextureRect
		_check(art != null and art.texture != null, "the official pack must open on the illustrated cover")
		_check(game._actions.has(&"morning"), "the ordinary cover includes the morning")
		var morning_scene: String = game.get("morning_scene_path")
		_check(ResourceLoader.exists(morning_scene), "the field and the pond are packed")
		game._choose(&"morning")
		await physics_frame
		_check(game.morning != null and game.state.minute() == 480, "the packaged morning opens at 08:00")
		for license in ["OFL-NotoSansSC.txt", "OFL-NotoSerifSC.txt"]:
			_check(FileAccess.file_exists("res://wu_village/ui/" + license), "missing font license " + license)
		_check(game.get("profile_path") == "user://wu_village_profile.json", "changed release profile location")
		var portrait := game.find_child("Portrait", true, false) as TextureRect
		_check(portrait != null and portrait.texture != null, "missing the live HUD portrait")
		for model in ["char_tourist", "char_dahuang", "env_shop", "env_locust", "env_lane",
				"env_cottage", "env_ridge", "env_broadcast"]:
			var path := "res://wu_village/art_review/models/%s.glb" % model
			_check(ResourceLoader.exists(path), "missing " + path)
		game.queue_free()
		await process_frame
	print("PRODUCTION PACK: %s, %d failures" % [entry, failures])
	quit(1 if failures else 0)
