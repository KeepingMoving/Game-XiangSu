extends SceneTree
## Optional art review in a real renderer. Run --script followed by this file,
## then -- <absolute output PNG>. No test scene, HUD or gameplay objects needed.

const Avatar := preload("res://village/actors/avatar.gd")
const Props := preload("res://village/actors/props.gd")


func _initialize() -> void:
	if OS.get_cmdline_user_args().size() != 1 or DisplayServer.get_name() == "headless":
		printerr("Use a graphical renderer and supply -- <absolute output PNG>.")
		quit(1)
		return
	_make_sheet.call_deferred()


func _make_sheet() -> void:
	var rig := Node3D.new()
	root.add_child(rig)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-39, 53, 0)
	key.light_color = Color(1, 0.916, 0.8)
	key.light_energy = 0.62
	key.shadow_enabled = true
	rig.add_child(key)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 4.9
	camera.position = Vector3(0, 3.4, 12)
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color("e9e3cc")
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("d1e3ff")
	camera.environment.ambient_light_energy = 0.50
	rig.add_child(camera)
	camera.look_at(Vector3(0, 1.0, 0))
	var floor_mesh := MeshInstance3D.new()
	var floor_box := BoxMesh.new()
	floor_box.size = Vector3(20, 0.02, 18)
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color("c8bc9f")
	floor_box.material = floor_mat
	floor_mesh.mesh = floor_box
	floor_mesh.position.y = -0.011
	rig.add_child(floor_mesh)
	for i: int in range(5):
		var model := Avatar.new()
		model.setup(i >= 3)
		model.position.x = -3.75 + i * 1.05
		model.rotation_degrees.y = 161 if i == 0 or i == 3 else -16
		if i == 2:
			model.set_bag(true)
		rig.add_child(model)
	var coil: Node3D = Props.coil()
	coil.position = Vector3(2.85, 0, -0.43)
	rig.add_child(coil)
	var bin: Node3D = Props.bin()
	bin.position = Vector3(1.35, 0, 0.4)
	rig.add_child(bin)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var error: Error = image.save_png(OS.get_cmdline_user_args()[0])
	if error != OK:
		printerr(error_string(error))
	quit(0 if error == OK else 1)
