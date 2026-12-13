extends SceneTree
## Re-open the five street installations with the original P1 buildings, real
## character sockets and the same camera / protected ground as the new game.
const DETAILS := "res://wu_village/life/scenery/set/details.gd"
const Street := preload("../../world/street.tscn")
const Eye := preload("../controls/eye.gd")
const Person := preload("../people/person.gd")
const Paths := preload("../residents/paths.gd")
const Roster := preload("../residents/roster.gd")
const SOCKETS := ["tree_lamp", "ice", "stall_lamp", "shop_lamp", "kitchen_lamp", "steam", "fire", "yard_lamp", "pond_lamp"]
const PARTS := ["Bark", "Crown", "Sash", "FallenLeaves", "Awning", "IceChest", "Hearth", "Kettle", "Pergola", "Reeds", "Pail",
	"SchoolPorch", "TowerSteps", "Canes", "ClimbingYams"]
var _failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, reason: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL ", reason)

func _run() -> void:
	_check(ResourceLoader.exists(DETAILS), "missing village set")
	if _failures:
		quit(1)
		return
	var street = Street.instantiate()
	street.coach_departs = false
	root.add_child(street)
	var eye := Eye.new()
	street.add_child(eye)
	eye.make_current()
	eye.prepare_canopy(street)
	var ground: Node3D = street.get_node("ProtectedTerrain")
	var count := ground.get_child_count()
	var before := Paths.new(street)
	var details = load(DETAILS).new()
	root.add_child(details)
	details.setup(street)
	await physics_frame
	await physics_frame
	_check(street.get_node("Houses").get_child_count() == 56, "lost a building")
	_check(street.get_node("Addresses").get_child_count() == 56, "lost a door sign")
	_check(ground.get_child_count() > count, "no protected counter or stove")
	for key in SOCKETS:
		_check(details.anchors.has(key) and details.anchors[key].is_finite(), "missing socket " + key)
	var ice: Vector3 = details.anchors.get("ice", Vector3.INF)
	_check(ice.distance_to(Vector3(-2.30, 1.08, 2.82)) < 0.02, "ice pickup misses freezer")
	var steam: Vector3 = details.anchors.get("steam", Vector3.INF)
	_check(Vector2(steam.x, steam.z).distance_to(Vector2(27.8, -17.7)) < 0.02, "steam misses stove")
	_check(steam.y > 0.8 and steam.y < 1.35, "pot above throwing area")
	_test_models(details)
	_test_paths(before, Paths.new(street))
	_check(street.get_node("MorningLight").shadow_enabled, "missing cast shadows")
	_test_sight(eye)
	_test_approaches(street)
	_test_plaques(street, details)
	details.free()
	_check(ground.get_child_count() == count, "left orphaned colliders")
	_check(street.get_node("ScholarTree").visible, "old crown not restored")
	eye.free()
	street.free()
	print("Life scenery failures=", _failures)
	quit(int(_failures != 0))

func _test_models(details: Node3D) -> void:
	for key in PARTS:
		var part := details.find_child(key, true, false) as MeshInstance3D
		_check(part != null and part.is_visible_in_tree(), "hidden or missing part " + key)
		if not part:
			continue
		_check(part.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or key == "FallenLeaves",
			"missing cast shadow " + key)
		var material := part.mesh.surface_get_material(0) as BaseMaterial3D
		_check(material != null and material.vertex_color_use_as_albedo and material.vertex_color_is_srgb,
			"unchecked vertex colours on " + key)
		var palette := {}
		for tint: Color in part.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]:
			palette[tint.to_html(false)] = true
		_check(palette.size() >= 3, "no tonal range on " + key)
		if key in ["Awning", "TowerSteps"]:
			_check(material.roughness >= 0.5 and material.roughness <= 0.8, "missing enamel wear " + key)
		if key == "Sash":
			# Godot quantises linear vertex data before import_paint restores sRGB.
			_check(palette.has("aa3a31"), "lost sRGB brick-red sash")
		if key == "Crown":
			var box := part.global_transform * part.get_aabb()
			_check(box.position.y > 2.65 and box.end.y > 6.5 and box.size.x > 8.0, "bad tree axes or canopy clearance")
		if key == "Kettle":
			var box := part.global_transform * part.get_aabb()
			_check(box.has_point(Vector3(27.8, 1.05, -17.7)) and box.end.y < 1.3, "incorrect kettle dimensions")

	for word: Label3D in details.find_children("*", "Label3D", true, false):
		for offset in word.text.length():
			var glyph := word.text.unicode_at(offset)
			_check(glyph == 0x3000 or word.font.has_char(glyph), "absent character in " + word.text)

func _test_paths(before: Paths, after: Paths) -> void:
	var start := Vector3(5.22, 0, 6.07)
	_check(after.walkable(start), "spawn blocked")
	for i in range(1, 57):
		var stop := before.at(i)
		var nearest := before.near(stop)
		_check(after.walkable(nearest) and not after.route(start, nearest).is_empty(), "address blocked B%03d" % i)
	for i in Roster.SITES:
		var spot := before.near(before.at(i))
		_check(after.walkable(spot) and not after.route(start, spot).is_empty(), "workstation blocked %d" % i)
	for rect: Rect2i in [Rect2i(-16, 6, 7, 7), Rect2i(19, -15, 10, 10),
			Rect2i(-31, 42, 3, 10), Rect2i(30, -13, 11, 4), Rect2i(3, 2, 6, 6),
			Rect2i(38, -70, 12, 9), Rect2i(73, -83, 8, 10), Rect2i(-68, -32, 3, 3),
			Rect2i(26, 31, 21, 9)]:
		for x in range(rect.position.x, rect.end.x):
			for z in range(rect.position.y, rect.end.y):
				var cell := Vector2i(x, z)
				_check(not before.available(cell) or after.available(cell), "encroachment at " + str(cell))

func _test_sight(eye: Eye) -> void:
	var elder := Person.new()
	root.add_child(elder)
	elder.setup(1)
	elder.position = Vector3(6, 0, 4)
	elder.rotation.y = PI
	elder.pose("read", 0.0, 0.0)
	eye.tilt = 0.19
	eye.track(Vector3(5.22, 0, 6.07), 0.0)
	for socket in ["paper", "rim", "nest", "head"]:
		var point: Vector3 = elder.socket(socket).global_position
		_check(eye.visible_at(point), "outside starting camera " + socket)
		var ray := PhysicsRayQueryParameters3D.create(eye.global_position, point, 1)
		_check(eye.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(), "blocked starting camera " + socket)
	elder.free()

func _test_approaches(street: Node3D) -> void:
	# Use the actual player capsule. The old house shells are solid, so these
	# sweeps stop just outside each threshold and run in both directions.
	var player := preload("../../player/player.tscn").instantiate()
	var body := player.get_node("Body") as CollisionShape3D
	var probe := PhysicsShapeQueryParameters3D.new()
	probe.shape = body.shape
	probe.collision_mask = 1
	var space := street.get_world_3d().direct_space_state
	for lane in [
		["B002", Vector3(-35.9, 0, -24), Vector3(-35.9, 0, -19.5)],
		["B008", Vector3(-14, 0, 8.6), Vector3(-17.5, 0, 8.6)],
		["B022", Vector3(26.75, 0, -15.2), Vector3(26.75, 0, -18.5)],
		["B051", Vector3(-52, 0, 34.6), Vector3(-48.5, 0, 34.6)],
		["Cart", Vector3(0.5, 0, 5.1), Vector3(-1.2, 0, 3.9)],
		["Pier", Vector3(-30, 0, 39), Vector3(-30, 0, 51)],
	]:
		for i in [1, 2]:
			probe.transform = Transform3D(Basis.IDENTITY, lane[i] + body.position + 0.02*Vector3.UP)
			probe.motion = Vector3.ZERO
			_check(space.intersect_shape(probe, 1).is_empty(), "occupied endpoint " + lane[0])
			probe.motion = lane[3-i] - lane[i]
			_check(is_equal_approx(space.cast_motion(probe)[0], 1.0), "blocked approach " + lane[0])
	player.free()

func _test_plaques(street: Node3D, details: Node3D) -> void:
	# Lanterns, bamboo and drain pipes can hide a letter without touching a
	# physics collider. Check actual triangles between the lane and the paint.
	var surfaces := {}
	for id in ["B002", "B008", "B010", "B019", "B022", "B051"]:
		var sign: Label3D = street.get_node("Addresses/" + id)
		var edge := 0.47 * sign.pixel_size * sign.font.get_string_size(sign.text, HORIZONTAL_ALIGNMENT_LEFT, -1, sign.font_size).x
		var viewer := sign.to_global(Vector3(0, -1.14, 5.5))
		for part: MeshInstance3D in details.find_children("*", "MeshInstance3D", true, false):
			var start := part.to_local(viewer)
			for column in range(-6, 7):
				var end := part.to_local(sign.to_global(Vector3(column * edge / 6, 0, 0)))
				if part.get_aabb().intersects_segment(start, end) == null:
					continue
				if not surfaces.has(part):
					surfaces[part] = part.mesh.generate_triangle_mesh()
				if not surfaces[part].intersect_segment(start, end).is_empty():
					_check(false, "%s hides %s" % [part.name, id])
					break
