extends "res://wu_village/tests/test_boot_route.gd"

const RURAL := preload("res://wu_village/production/rural_map.gd")
const FARM_VIEWS := {
	"01-cane-fields": Vector4(-4.30, 0.055, -9.45, 0.84),
	"02-western-maize": Vector4(-14.10, 0.055, 3.47, 1.91),
	"03-north-wash-court": Vector4(-2.12, 0.055, -20.31, 0.12),
}


func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
	var entry: String = ProjectSettings.get_setting_with_override("application/run/main_scene")
	var packed := load(entry) as PackedScene
	if not packed:
		_check(false, "ordinary entry resolves")
		quit(1)
		return
	game = packed.instantiate()
	root.add_child(game)
	await _frames(12)
	_check(game.world is RURAL, "ordinary entry contains the rural production map")
	if failures:
		game.queue_free()
		await _frames(4)
		quit(1)
		return
	var rows := game.world.find_child("CaneRows", true, false) as MultiMeshInstance3D
	_check(rows != null and rows.multimesh.mesh.get_surface_count() == 1 and rows.multimesh.instance_count >= 30,
		"field uses one material and a batched six-row crop")
	if rows:
		var leaf := rows.multimesh.mesh.surface_get_material(0) as BaseMaterial3D
		_check(leaf != null and leaf.vertex_color_use_as_albedo and not leaf.vertex_color_is_srgb,
			"field consumes the approved glTF vertex colours")
	_check(game.world.find_children("MaizeBraids","Node3D",true,false).size() >= 2, "two corn-drying homes")
	_check(game.world.find_children("LinenAndWashStone","Node3D",true,false).size() >= 2, "separate stone-washing porches")
	_check(game.world.cane_prop.name == &"HarvestableGoldenCane" and game.world.cane_prop.visible,
		"the marked gold cane starts visible")
	await _click(game._actions.find(&"start"))
	if not _shots.is_empty():
		for title: String in FARM_VIEWS:
			var view: Vector4 = FARM_VIEWS[title]
			game.player.relocate(Vector3(view.x,view.y,view.z),view.w)
			await _frames(18)
			await _shot(title)
			if title == "01-cane-fields":
				_check_daylit_road()
	game.player.relocate(Vector3(-6.4,0.055,-10.4),0.2)
	await _frames(16)
	await _face_target(&"cane")
	_check(game.target == &"cane", "the field-edge approach selects the marked cane")
	var stem := game.player.camera.unproject_position(game.world.cane_prop.global_position+Vector3.UP*1.06)
	var backpack := game.player.camera.unproject_position(game.player.global_position+Vector3.UP*1.06)
	_check(absf(stem.x-backpack.x) > root.get_visible_rect().size.x*0.041,
		"the featured cane stays clear of the tourist silhouette on the interaction approach")
	await _shot("04-harvestable")
	await _interact()
	await _click(1)
	_check(game.world.cane_prop.visible and game.world.active_targets.has(&"cane"), "declining keeps the marked stalk")
	await _interact()
	await _click(0)
	_check(game.state.debt == 200 and game.state.carrying_cane, "picking the stalk applies the 200-yuan debt")
	_check(not game.world.cane_prop.visible and not game.world.active_targets.has(&"cane") and rows != null and rows.visible,
		"confirmed harvest removes only the marked stalk and its target")
	await _shot("05-after-harvest")
	game.queue_free()
	await _frames(8)
	print("RURAL ROUTE: %d assertions, %d failures" % [checks,failures])
	quit(1 if failures else 0)


func _check_daylit_road() -> void:
	var frame := root.get_texture().get_image()
	var red := PackedFloat32Array()
	var green := PackedFloat32Array()
	var blue := PackedFloat32Array()
	# The bottom-right lane is in direct sun and clear of the actor, crops and HUD.
	# Compare its central colour with the previously approved street capture.
	for row in 9:
		for column in 13:
			var x := roundi(frame.get_width()*(0.80+0.01*column))
			var y := roundi(frame.get_height()*(0.74+0.013*row))
			var sample := frame.get_pixel(x,y)
			red.append(sample.r)
			green.append(sample.g)
			blue.append(sample.b)
	red.sort()
	green.sort()
	blue.sort()
	var middle := floori(red.size()/2.0)
	var observed := Vector3(red[middle],green[middle],blue[middle])
	var approved := Vector3(150,117,105)/255.0
	_check(observed.distance_to(approved) < 0.14, "daylit road matches the accepted GLB lane exposure and hue")
	print("RURAL_ROAD_RGB ", (observed*255.0).round())
