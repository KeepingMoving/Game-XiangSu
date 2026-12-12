extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	if not ProjectSettings.get_setting("application/run/main_scene", ""):
		print("FAIL no street at normal entrance")
		quit(1)
		return
	var actor = load("res://wu_village/player/player.tscn").instantiate()
	root.add_child(actor)
	var wall := StaticBody3D.new()
	root.add_child(wall)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	wall.add_child(shape)
	wall.position = Vector3(0,1.0,-1)
	await physics_frame
	var targets := {"door": Vector3(0,1,-2.5)}
	var origin := Vector3(0,1,0)
	var focus = load("res://wu_village/player/interaction.gd").new()
	var space: PhysicsDirectSpaceState3D = actor.get_world_3d().direct_space_state
	var ok: bool = focus.select(space, origin, Vector3.FORWARD, targets) == ""
	wall.position.x = 10
	await physics_frame
	ok = ok and focus.select(space, origin, Vector3.FORWARD, targets) == "door"
	targets.door.z = -2.51
	ok = ok and focus.select(space, origin, Vector3.FORWARD, targets) == ""
	actor.reset_at(Vector3.ZERO)
	actor.press(KEY_W, true)
	actor.step(1.0/60)
	ok = ok and actor.velocity.length() >= 5.5
	actor.clear_input()
	actor.step(1.0/60)
	ok = ok and is_zero_approx(actor.velocity.x) and is_zero_approx(actor.velocity.z)
	actor.position.y = -10
	actor.step(1.0/60)
	ok = ok and actor.position.y > -1
	print("street ray, range, movement and recovery ",ok)
	actor.free()
	wall.free()
	quit(0 if ok else 1)
