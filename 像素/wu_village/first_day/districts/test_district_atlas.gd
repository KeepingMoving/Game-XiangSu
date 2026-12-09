extends SceneTree

const Atlas := preload("res://wu_village/first_day/districts/district_atlas.gd")
const Layout := preload("res://wu_village/first_day/districts/district_layout.gd")
var failures := 0
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(note)


func _run() -> void:
	var scene: PackedScene = load(ProjectSettings.get_setting_with_override("application/run/main_scene"))
	var game = scene.instantiate()
	root.add_child(game)
	await physics_frame
	game._start_morning()
	game._guide()
	await process_frame
	_check(game._actions.has(&"district_atlas") and game._actions.has(&"track_street"),"guide offers map and street navigation")
	await _press_option(game,&"district_atlas")
	var map := game.hud._screen.find_child("DistrictAtlas",true,false) as Atlas
	_check(map != null and map.world_rect == Layout.CORE.merge(Layout.EXTENSION),"overview fits current playable footprint")
	if map:
		_check(map.player_world.distance_to(Vector2(game.player.position.x,game.player.position.z)) < 0.2,"player marked at actual position")
		_check(map._roofs.size() >= game.morning.districts.roofs.size(),"current building footprints present")
		_check(map._stops.size() == 6,"overview supplies six labeled destinations")
		for button: Button in game.hud._active_buttons:
			_check(button.get_viewport_rect().encloses(button.get_global_rect()),"map button lies within the viewport")
	await _optional_shot("05-whole-village-atlas")
	await _press_option(game,&"north_detail")
	map = game.hud._screen.find_child("DistrictAtlas",true,false) as Atlas
	_check(map != null and map._detail and map.world_rect.has_point(Vector2(-7,61)),"detail includes ticket and dye shop")
	await _optional_shot("06-north-street-detail")
	await _press_option(game,&"morning_notes")
	_check(game._actions.has(&"track_farm") and game._actions.has(&"back"),"return to notes preserves previous destinations")
	await _press_option(game,&"back")
	game.free()
	print("VILLAGE ATLAS: %d assertions, %d failures" % [checks,failures])
	quit(1 if failures else 0)


func _press_option(game: Node, action: StringName) -> void:
	for button: Button in game.hud._active_buttons:
		if button.get_meta(&"action_id") == action:
			button.pressed.emit()
			for step in 4:
				await physics_frame
			return
	_check(false,"missing button " + String(action))


func _optional_shot(label: String) -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--views="):
			await process_frame
			await RenderingServer.frame_post_draw
			var folder := argument.trim_prefix("--views=")
			var prefix := "touch-" if "--touch-preview" in OS.get_cmdline_user_args() else ""
			_check(root.get_texture().get_image().save_png(folder.path_join(prefix+label+".png")) == OK,"capture "+label)
