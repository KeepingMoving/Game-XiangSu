extends "res://wu_village/tests/test_local_life_route.gd"


func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
	var scene: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	game = scene.instantiate()
	game.profile_path = ""
	root.add_child(game)
	await _frames(24)
	await _pick(&"start")
	var map := game.world
	var hall: Vector3 = map.get_node("AncestralHall").position
	var chicken: Node3D = map.get_node("SquareHens/BuffHen")
	var rope: Vector3 = map.targets[&"red_rope"]
	_check(rope.distance_to(map.get_node("OldLocust").position) < 1.7, "rope interaction at the actual red-ribbon locust")
	_check(map.targets[&"chicken"].distance_to(chicken.global_position) < 0.05, "rule chicken at its rendered feet")
	_check(not map.has_node("EventProps/Chicken"), "the polished chicken is the only rule actor")
	_check(map.targets[&"ancestor_scroll"].distance_to(map.get_node("AncestralHall/VisitorRegister").global_position*Vector3(1,0,1)) < 0.55,
		"register interaction follows the visible porch desk")
	var space: PhysicsDirectSpaceState3D = map.get_world_3d().direct_space_state
	var through_door := PhysicsRayQueryParameters3D.create(hall+Vector3(0,1.45,4.1),hall+Vector3(0,1.45,-1.25),1)
	_check(space.intersect_ray(through_door).is_empty(), "an adult-height route passes through the open hall door")
	var inside := hall + Vector3(0,0.5,-0.8)
	var nav: RID = map.navigation.get_navigation_map()
	var path := NavigationServer3D.map_get_path(nav,hall+Vector3(0,0.05,4.9),inside,true)
	_check(path.size() >= 2 and path[-1].distance_to(inside) < 0.70, "production navigation reaches the interior")
	game.player.relocate(hall + Vector3(0,0.08,4.9), 0)
	await _frames(8)
	await _walk(inside)
	if game.player.global_position.distance_to(inside) > 0.9:
		print("DOOR WALK ",game.player.global_position," mode=",game.mode," slide contacts=",game.player.get_slide_collision_count())
		for i in game.player.get_slide_collision_count():
			var hit := game.player.get_slide_collision(i)
			print("DOOR HIT ",hit.get_position()," normal=",hit.get_normal()," at=",hit.get_collider().global_position)
	_check(game.player.global_position.y > 0.40 and game.player.global_position.z < hall.z-0.25,
		"the normal tourist controller climbs the porch and walks through the doorway")
	var outside := hall + Vector3(0, 0.08, 4.9)
	await _walk(outside)
	_check(game.player.global_position.z > hall.z + 4.5 and game.player.global_position.y < 0.20,
		"the tourist can walk out through the same doorway and down the steps without jumping")
	var sun := map.get_node("AfternoonSun") as DirectionalLight3D
	var original := sun.light_energy
	map.set_light_phase(18.2*60.0,0.0)
	_check(sun.light_energy < original*0.75,"night visibly affects the production light")
	map.set_light_phase(16.0*60.0,0.0)
	_check(is_equal_approx(sun.light_energy,original),"daylight restores the approved afternoon")
	map.show_warning(chicken.global_position,3.0)
	var ring: MeshInstance3D = map.get_node("EventProps/WarningRing")
	_check(ring.visible and ring.global_position.y > 0.085 and ring.global_position.distance_to(chicken.global_position)<0.20,
		"chicken warning ring is above the finished road")
	map.pulse_warning(chicken.global_position,3.0)
	map.hide_warning()
	_check(not ring.visible,"warning releases and clears")
	map.show_ancestor(true)
	_check(map.get_node("Ancestor/char_ancestor/Head") is MeshInstance3D and map.get_node("Ancestor").visible,
		"the meeting uses the authored elder's visible silver-haired head")
	var camera := root.get_camera_3d()
	var face := map.ancestor_at + Vector3.UP*1.475
	var relative := camera.unproject_position(face) / root.get_visible_rect().size
	print("MEETING ",camera.name," relative=",relative," camera=",camera.global_position," face=",face)
	_check(camera.global_position.z < hall.z+1.9 and relative.x > 0.15 and relative.x < 0.5
		and relative.y > 0.15 and relative.y < 0.63, "conversation camera frames the elder in the chamber beside the buttons")
	map.show_ancestor(false)
	_check(root.get_camera_3d() == game.player.camera, "leaving the meeting restores normal exploration camera")
	game.player.relocate(map.dog_at+Vector3(1.85,0.08,-1.2),0.0)
	await _face_target(&"dog")
	for step in 220:
		if game._events.has_warning():
			break
		await physics_frame
	_check(game._events.has_warning() and game.state.records.has(&"e03"), "sustained gaze starts Dahuang's native warning")
	camera = game.player.camera
	var muzzle := map.dog.global_position + Vector3.UP*0.56
	var eye_to_muzzle := PhysicsRayQueryParameters3D.create(camera.global_position,muzzle,1)
	var dog_head := map.dog._head as MeshInstance3D
	var dog_rect := _project_bounds(camera, dog_head, dog_head.get_aabb())
	# 25 mm source grid: cheeks, hair and ears occupy the top half metre of Torso.
	var visitor_rect := _project_bounds(camera, game.player._model,
		AABB(Vector3(-0.225,1.30,-0.20),Vector3(0.45,0.45,0.40)))
	var separation := (dog_rect.position.x-visitor_rect.end.x) / root.get_visible_rect().size.x
	print("DOG HEAD GAP ",separation," widths, player ",visitor_rect," dog ",dog_rect)
	_check(separation >= 0.015, "a clear space separates the two projected heads during a dog warning")
	print("DOG VIEW head=",game.player.global_position," camera=",camera.global_position," reach=",game.player.camera_clearance(),
		" dog-screen=",camera.unproject_position(muzzle)/root.get_visible_rect().size," obstruction=",space.intersect_ray(eye_to_muzzle))
	_check(game.player.camera_clearance() < 3.0 and space.intersect_ray(eye_to_muzzle).is_empty(),
		"tree, kennel and notice board leave a clear shoulder view during a dog warning")
	await _shot("05-dahuang-warning")
	game.player.turn(Vector2(PI,0))
	await _frames(100)
	_check(absf(game.player._arm.spring_length-game.tuning.camera_distance) < 0.001
		and absf(game.player._arm.position.y) < 0.001 and absf(game.player.camera.rotation.y) < 0.001,
		"looking away restores exploration distance, height and aim")
	game._title()
	await _frames(60)
	game.queue_free()
	await _frames(12)
	print("PRODUCTION EVENT SITES: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)


func _project_bounds(camera: Camera3D, actor: Node3D, local_bounds: AABB) -> Rect2:
	var result := Rect2(camera.unproject_position(actor.to_global(local_bounds.get_endpoint(0))),Vector2.ZERO)
	for index in range(1,8):
		result = result.expand(camera.unproject_position(actor.to_global(local_bounds.get_endpoint(index))))
	return result
