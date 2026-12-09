extends SceneTree

const VISITORS := preload("res://wu_village/first_day/visitors/visitors.tscn")
const Neighbors := preload("res://wu_village/first_day/visitors/visitors.gd")
var failures := 0
var checks := 0
var vouchers := 0


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func _run() -> void:
	var neighbors := VISITORS.instantiate() as Neighbors
	root.add_child(neighbors)
	neighbors.job_completed.connect(func() -> void: vouchers += 1)
	check(neighbors.nearby_hint(Vector3(30,0,-10)).is_empty(),"interaction must be local")
	check(neighbors.nearby_hint(neighbors.cat.position).contains("猫"),"cat available on arrival")
	var arrow := neighbors.signpost.global_position
	neighbors.interact(arrow)
	check(neighbors.job == Neighbors.Job.UNASKED,"inspecting a sign does not take a commission")
	neighbors.interact(neighbors.bean.global_position)
	check(neighbors.nearby_hint(arrow).contains("转一格"),"accepting bean's request enables turning")
	check(not neighbors.interact(arrow+Vector3.RIGHT*6),"cannot turn from a distance")
	neighbors.interact(arrow)
	check(vouchers == 0 and absf(neighbors.pointer.rotation.y - PI/2) < 0.001,"first detent faces east")
	neighbors.interact(arrow)
	neighbors.interact(arrow)
	neighbors.interact(neighbors.bean.global_position)
	check(vouchers == 1 and neighbors.job == Neighbors.Job.DONE,"one voucher after pointing south")
	check(absf(neighbors.pointer.rotation.y) < 0.001,"the visible arrow points toward the gate")
	check(neighbors.guest.position.z > 46 and arrow.z < 46,"free commission and inside visitor")
	var start := neighbors.cat.position
	for step in 660:
		neighbors.tick(0.1,480+step/20,Vector3.ZERO)
	check(neighbors._cat_meetings > 0,"cat and bean speak when their independent routes cross")
	check(start.distance_to(neighbors.cat.position) > 0.5,"cat moves without the player")
	for step in 1000:
		neighbors.tick(0.1,715,Vector3.ZERO)
	check(neighbors.guest.position.z > 70,"lunchtime visitor reaches tea street")
	check(neighbors.guest.get_node("Figure/CameraRig") != null,"photographer has an articulated camera")
	neighbors.free()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--views="):
			await _capture_in_village(argument.trim_prefix("--views="))
	print("STREET VISITORS: %d assertions, %d failures" % [checks,failures])
	quit(1 if failures else 0)


func _capture_in_village(folder: String) -> void:
	var scene: PackedScene = load(ProjectSettings.get_setting_with_override("application/run/main_scene"))
	var game = scene.instantiate()
	root.add_child(game)
	for frame in 8:
		await physics_frame
	game._start_morning()
	for frame in 24:
		await physics_frame
	var crowd := game.morning.visitors as Neighbors
	check(crowd != null and crowd.cat.is_inside_tree(),"production morning instantiates street visitors")
	check(DirAccess.make_dir_recursive_absolute(folder) == OK,"capture folder is accessible")
	await _image(folder,"01-arrival-player-camera")
	# Close inspection uses a test camera in the running production village, with its real light.
	var camera := Camera3D.new()
	game.world.add_child(camera)
	camera.fov = 34.0
	game.hud.visible = false
	for who: Node3D in [crowd.cat,crowd.bean,crowd.guest]:
		var figure := who.get_node("Figure") as Node3D
		var focus := who.global_position + Vector3.UP*0.82
		camera.global_position = focus + figure.global_basis*Vector3(0.66,0.48,-3.57)
		camera.look_at(focus,Vector3.UP)
		camera.make_current()
		await _image(folder,String(who.name).to_lower()+"-scene-camera")
	game.free()


func _image(folder: String, label: String) -> void:
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(folder.path_join(label+".png")) == OK, "save "+label)
