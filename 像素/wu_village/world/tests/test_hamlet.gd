extends SceneTree
## Exercise imported meshes, labels and physics together, including the parked lorry.

const CARDINAL := {"N": Vector3.FORWARD, "E": Vector3.RIGHT, "S": Vector3.BACK, "W": Vector3.LEFT}
var errors: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func _check(valid: bool, what: String) -> void:
	if not valid:
		errors.append(what)

func _run() -> void:
	var street = load("res://wu_village/world/street.tscn").instantiate()
	root.add_child(street)
	var coil = load("res://wu_village/morning/coil.tscn").instantiate()
	root.add_child(coil)
	coil.restore({"notch": 0, "fallen": true, "parked": false})
	street.restart_departure(false)
	await physics_frame
	await physics_frame
	var space: PhysicsDirectSpaceState3D = street.get_world_3d().direct_space_state
	var rows: Array = JSON.parse_string(FileAccess.get_file_as_string("res://wu_village/world/old_hamlet.json")).buildings
	_check(rows.size() == 56, "Expected exactly 56 P1 records")
	var grid := _walkable(space, street.terrain.get_image())
	_check(street.get_node("SkyBounce").sky_mode == DirectionalLight3D.SKY_MODE_LIGHT_ONLY, "Second sun in morning sky")
	var clearance := PhysicsShapeQueryParameters3D.new()
	var square := BoxShape3D.new()
	square.size = Vector3(1.6, 1.8, 1.6)
	clearance.shape = square
	clearance.collision_mask = 1
	for i in rows.size():
		var row: Dictionary = rows[i]
		var id: String = row.id
		_check(id == "B%03d" % (i + 1), "Missing or duplicate " + id)
		var center := Vector3(row.x, 1.0, row.z)
		clearance.transform.origin = center
		_check(not space.intersect_shape(clearance, 1).is_empty(), "Missing occupied footprint " + id)
		var ray := PhysicsRayQueryParameters3D.create(center + Vector3.UP * 28.0, center, 1)
		var roof := space.intersect_ray(ray)
		_check(not roof.is_empty() and roof.position.y > 2.6, "Missing wall collision " + id)
		var forward: Vector3 = CARDINAL[row.face]
		var front := Vector3(row.entry_x, 0.91, row.entry_z) + forward * 0.95
		clearance.transform.origin = front
		_check(space.intersect_shape(clearance, 1).is_empty(), "No 1.6 m turning space " + id)
		var road := Vector3(row.road_x, 0.91, row.road_z)
		clearance.transform.origin = road
		_check(space.intersect_shape(clearance, 1).is_empty(), "Blocked road reference " + id)
		for point: Vector3 in [front, road]:
			var destination := Vector2i(roundi(point.x), roundi(point.z))
			_check(not grid.get_id_path(Vector2i.ZERO, destination).is_empty(), "Unreachable %s %s" % [id, point])
		var plate := street.get_node_or_null("Addresses/" + id) as Label3D
		_check(plate != null and id in plate.text and row.name in plate.text, "Wrong or missing plaque " + id)
		var shell := street.get_node_or_null("Houses/" + id) as MeshInstance3D
		_check(shell != null and shell.position.is_equal_approx(Vector3(row.x, 0, row.z)), "Wrong or absent Blender shell " + id)
		if shell:
			var paint := shell.get_active_material(0) as StandardMaterial3D
			_check(paint != null and paint.vertex_color_use_as_albedo and not paint.vertex_color_is_srgb, "Lost Blender vertex color " + id)
	_check(street.has_method("safe_spawn"), "Missing save recovery")
	if street.has_method("safe_spawn"):
		_check(street.safe_spawn(Vector3(113, 0, 0)) == Vector3.ZERO, "Invalid save outside P1")
		_check(street.safe_spawn(Vector3(9, 0, 16)) == Vector3.ZERO, "Old M1 save inside B024")
		for p: Vector3 in [Vector3(0,0,-96), Vector3(-96,0,0), Vector3(96,0,0), Vector3(0,0,96)]:
			_check(street.safe_spawn(p) == p, "Lost a valid outer save " + str(p))
			_check(not grid.get_id_path(Vector2i.ZERO, Vector2i(p.x,p.z)).is_empty(), "Missing exit route " + str(p))
	await _wall_camera()
	street.free()
	coil.free()
	if errors.is_empty():
		print("PASS P1 B001–B056 shells, signs, 1.6 m turning space, 112 paved paths, 4 gates, movement, wall camera, save recovery")
	else:
		printerr(errors)
	quit(int(not errors.is_empty()))

func _wall_camera() -> void:
	# The left shoulder starts inside B001 when turning beside the south wall.
	var player = load("res://wu_village/player/player.tscn").instantiate()
	root.add_child(player)
	for yaw in [PI, PI * 0.5, 0.0, -PI * 0.5]:
		player.reset_at(Vector3(-15.2, 0.0, -62.96))
		player.yaw = yaw
		player.look(Vector2.ZERO)
		for i in 4:
			player.step(1.0/60)
			await physics_frame
		var cam: Vector3 = player.camera.global_position
		_check(cam.z > -63.30, "Camera inside B001 after turning %s at %s" % [yaw, cam])
	player.reset_at(Vector3(0,0,-96))
	player.yaw = 0
	player.press(KEY_W,true)
	for i in 30:
		player.step(1.0/60)
		await physics_frame
	_check(player.position.z < -98.5, "Old 50 m movement limit at the north station")
	player.position = Vector3(113,0,0)
	player.step(1.0/60)
	_check(player.position.length() < 0.1, "Out of bounds recovery")
	player.free()

func _walkable(space: PhysicsDirectSpaceState3D, terrain: Image) -> AStarGrid2D:
	# Rasterise at one metre with clearance for a full player, then route using
	# four directions so diagonal corner clipping cannot satisfy this check.
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(-111, -111, 223, 223)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	var query := PhysicsShapeQueryParameters3D.new()
	var body := BoxShape3D.new()
	body.size = Vector3(0.82, 1.78, 0.82)
	query.shape = body
	query.collision_mask = 1
	var ray := PhysicsRayQueryParameters3D.new()
	ray.collision_mask = 1
	for x in range(-111,112):
		for z in range(-111,112):
			# Reaching the porch by walking through an unpaved field does not count.
			if terrain.get_pixel(512 + 4 * x, 512 + 4 * z).r < 0.25:
				grid.set_point_solid(Vector2i(x,z))
				continue
			query.transform.origin = Vector3(x, 0.91, z)
			ray.from = Vector3(x, 0.12, z)
			ray.to = Vector3(x, -0.12, z)
			if not space.intersect_shape(query, 1).is_empty() or space.intersect_ray(ray).is_empty():
				grid.set_point_solid(Vector2i(x,z))
	return grid
