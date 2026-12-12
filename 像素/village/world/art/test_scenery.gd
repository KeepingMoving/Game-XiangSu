extends SceneTree
## Layer 1 must protect the scenery without blocking the paths in the quest.

const AXIS := "res://village/world/axis.tscn"
var failed: bool = false


func _initialize() -> void:
	run.call_deferred()


func check(valid: bool, reason: String) -> void:
	if not valid:
		printerr("FAIL scenery: ", reason)
		failed = true


func run() -> void:
	check(ResourceLoader.exists(AXIS), "the walkable village scene must exist")
	if failed:
		quit(1)
		return
	var scene: PackedScene = load(AXIS)
	var world: Node3D = scene.instantiate()
	root.add_child(world)
	await physics_frame
	await physics_frame
	check(world.call("to_world", Vector3(0, 0, -210)) == Vector3(0, 0, 210), "gate axis")
	check(world.call("to_map", Vector3(2, 3, -5)) == Vector3(2, 3, 5), "north must be positive on map")
	check(world.get_node_or_null("MorningSun") is DirectionalLight3D, "daylight")
	check(world.get_node_or_null("MorningSky") is WorldEnvironment, "sky")
	var meshes: Array[Node] = world.find_children("*", "MultiMeshInstance3D", true, false)
	var count := 0
	for mesh: Node in meshes:
		count += (mesh as MultiMeshInstance3D).multimesh.instance_count
	check(count > 0 and meshes.size() <= 96, "scenery uses spatial batches")
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	for p: Vector3 in [Vector3(0, 0, 210), Vector3(0, 0, 5), Vector3.ZERO, Vector3(8, 0, -6), Vector3(14, 0, -10), Vector3(24, 0, 28)]:
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP, p + Vector3.DOWN, 1))
		check(not hit.is_empty() and absf(hit.position.y) < 0.01, "flat and clear " + str(p))
	for route: PackedVector3Array in [
		PackedVector3Array([Vector3(0, 1, 210), Vector3(0, 1, 5)]),
		PackedVector3Array([Vector3(0, 1, 5), Vector3(14, 1, -10)]),
		PackedVector3Array([Vector3(10, 1, -6), Vector3(24, 1, 18)]),
		PackedVector3Array([Vector3(24, 1.5, 18), Vector3(24, 1, 28)])]:
		check(space.intersect_ray(PhysicsRayQueryParameters3D.create(route[0], route[1], 1)).is_empty(), "route to " + str(route[1]))
	for dest: Vector3 in [Vector3(44, 1, 0), Vector3(-44, 1, 0), Vector3(0, 1, -45), Vector3(0, 1, 230)]:
		check(not space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3.UP, dest, 1)).is_empty(), "open perimeter at " + str(dest))
	print("scenery: ", count, " voxels / ", meshes.size(), " batches")
	if "--capture" in OS.get_cmdline_user_args():
		var camera := Camera3D.new()
		root.add_child(camera)
		camera.current = true
		camera.fov = 75.0
		for shot: Array in [
			["gate", Vector3(0, 2.12, 214.44), Vector3(0, 1.4, 210)],
			["crossing", Vector3(0, 2.65, 130), Vector3(0, 1.6, 125)],
			["tree", Vector3(0, 2.65, 24), Vector3(0, 1.6, 19)],
			["plaza", Vector3(7, 2.8, 1), Vector3(11, 1.7, -6)],
			["side", Vector3(15, 3.6, 21), Vector3(-1, 3.2, 0)],
			["dispenser", Vector3(4, 2.6, 10), Vector3(0, 1.6, 5)]]:
			camera.position = shot[1]
			camera.look_at(shot[2])
			for frame in 5:
				await RenderingServer.frame_post_draw
			var dst := "user://scenery_" + str(shot[0]) + ".png"
			check(root.get_texture().get_image().save_png(dst) == OK, "save image")
			print(ProjectSettings.globalize_path(dst))
		camera.queue_free()
	world.queue_free()
	await process_frame
	if not failed:
		print("PASS scenery")
	quit(1 if failed else 0)
