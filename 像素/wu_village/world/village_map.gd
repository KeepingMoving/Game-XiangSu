extends Node3D

const Voxels = preload("res://wu_village/world/voxel_batch.gd")
const Person = preload("res://wu_village/world/villager_model.gd")
const Dog = preload("res://wu_village/world/friendly_dog.gd")
const EventProps = preload("res://wu_village/world/village_event_props.gd")
const MAX_BOUNDS := Rect2(-23, -34, 46, 52)
const SIGN_FONT := preload("res://wu_village/ui/village_font.tres")
const OLD_TREE_AT := Vector3(4.0, 0, -18.5)
const TEMPLE_AT := Vector3(10.2, 0, -25.0)
const DUSK_START := 17.0 * 60.0 + 40.0
const NIGHT_START := 18.0 * 60.0
const FULL_NIGHT := NIGHT_START + 12.0

@export var start := Vector3(0, 0.08, 9.2)
@export_range(-180, 180, 1, "radians_as_degrees") var start_heading := 0.0
@export var farmer_start := Vector3(-12.9, 0.06, -19.5)
@export var director_at := Vector3(4.8, 0, 3.8)
@export var station_at := Vector3(7.1, 0, 8.8)
@export var shop_at := Vector3(7.6, 0, -8.35)
@export var shop_work_at := Vector3(12.85, 0, -4.9)
@export var tree_work_at := Vector3(2.0, 0, -20.05)
@export var cane_at := Vector3(-6.8, 0, -12.2)
@export var dog_at := Vector3(-13.05, 0, 6.28)
@export var dog_heading := -0.55
@export var red_rope_at := Vector3(4.02, 0, -17.87)
@export var chicken_at := Vector3(1.32, 0, -16.2)
@export var ancestor_scroll_at := Vector3(9.30, 0, -20.56)
@export var ancestor_at := Vector3(10.65, 0, -21.22)
@export var rope_arrival := Vector3(-2.1, 0.08, -12.0)
@export var ancestor_arrival := Vector3(10.65, 0.08, -18.65)
@export var night_reentry := Vector3(0, 0.08, 12.65)
@export var baked_navigation: NavigationMesh

var overview_roads: Array[Rect2]:
	get: return minimap_roads
var overview_roofs: Array[Rect2]:
	get: return minimap_buildings
var targets: Dictionary[StringName, Vector3] = {}
var active_targets: Dictionary[StringName, Vector3] = {}
var event_anchors: Dictionary[StringName, Vector3] = {}
var navigation: NavigationRegion3D
var cane_prop: Node3D
var dog: Dog
var _event_props: EventProps
var _ancestor: Node3D
var _environment: Environment
var _sky_material: ProceduralSkyMaterial
var _sun: DirectionalLight3D
var _light_blend := Vector3(-1, -1, -1)
var _life_markers: Dictionary[StringName, Node3D] = {}
var _geometry: Node3D
var _mesh: Voxels
var _material := Voxels.palette_material()
var _rng := RandomNumberGenerator.new()
var minimap_roads: Array[Rect2] = []
var minimap_buildings: Array[Rect2] = []


func build(mobile: bool) -> void:
	_rng.seed = 2122026
	navigation = NavigationRegion3D.new()
	navigation.name = "WalkableVillage"
	add_child(navigation)
	_geometry = Node3D.new()
	_geometry.name = "VillageGeometry"
	navigation.add_child(_geometry)
	_mesh = Voxels.new()
	_light(mobile)
	_terrain()
	_mesh.attach(_geometry, _material).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh = Voxels.new()
	_service_building()
	_plate(Vector3(7.25, 2.50, 3.76), "吴家村  村委服务点", 4.35, 0.56, Color("#754634"))
	_shop_building()
	_building(Vector3(-8.5, 0, -3.6), 6.5, 5.0, 3.0, Color("#935b48"))
	_building(Vector3(-16.7, 0, -25.6), 5.8, 5.8, 3.15, Color("#aa7861"))
	_ancestral_site()
	_building(Vector3(-3.5, 0, -27.0), 6.4, 6.3, 3.15, Color("#b08461"))
	_building(Vector3(-19.7, 0, 6.2), 5.2, 6.8, 3.05, Color("#ad805d"))
	_shop_front()
	_cane_plot()
	_bus()
	_walls_and_props()
	_tree(OLD_TREE_AT, 1.23, true)
	_tree(Vector3(-5.0, 0, 4.5), 0.84, true)
	_tree(Vector3(-16.3, 0, -3.6), 0.72, false)
	_tree(Vector3(15.0, 0, -7.0), 0.79, false)
	_tree(Vector3(15.8, 0, -27.0), 1.05, false)
	_tree(Vector3(-5.5, 0, -23.5), 0.70, false)
	_plate(Vector3(-3.5, 1.65, 1.7), "甘蔗地  ←", 1.85, 0.45, Color("#dbc497"), Color("#553c29"), true)
	_plate(Vector3(0, 3.9, -22.0), "吴 家 村", 4.5, 0.72, Color("#644532"))
	_box(Vector3(-2.50, 1.95, -22.0), Vector3(0.25, 3.9, 0.23), Color("#6f513d"))
	_box(Vector3(2.50, 1.95, -22.0), Vector3(0.25, 3.9, 0.23), Color("#6f513d"))
	_mesh.attach(_geometry, _material)
	_person(&"director", director_at + Vector3(0.12, 0, -0.28), PI)
	_person(&"shopkeeper", shop_at + Vector3(0.11, 0.14, -1.40), PI)
	targets = {&"director": director_at, &"shop": shop_at, &"station": station_at, &"cane": cane_at}
	_mesh = Voxels.new()
	_build_local_life()
	_build_event_sites()
	_mesh.attach(_geometry, _material)
	active_targets.assign(targets)
	set_life_targets(true, [], [])
	if baked_navigation:
		navigation.navigation_mesh = baked_navigation
	else:
		_bake_navigation()


func show_ancestor(value: bool) -> void:
	_ancestor.visible = value


func show_warning(center: Vector3, radius: float) -> void:
	_event_props.show_warning(center, radius)
	dog.set_charging(dog.global_position.is_equal_approx(center))


func pulse_warning(center: Vector3, radius: float) -> void:
	_event_props.pulse_warning(center, radius)
	if dog.global_position.is_equal_approx(center):
		dog.release_charge()


func hide_warning() -> void:
	_event_props.hide_warning()
	dog.set_charging(false)


func _build_event_sites() -> void:
	targets[&"red_rope"] = red_rope_at
	targets[&"chicken"] = chicken_at
	targets[&"ancestor_scroll"] = ancestor_scroll_at
	event_anchors = {
		&"rope_arrival": rope_arrival,
		&"ancestor_arrival": ancestor_arrival,
		&"night_reentry": night_reentry,
	}
	_event_props = EventProps.new()
	_event_props.name = "EventProps"
	add_child(_event_props)
	_dress_event_sites()
	_plate(Vector3(-3.35, 1.71, 15.6), "村外道路  ↑\n18:00 后道路折返", 2.54, 0.73,
		Color("#dbc497"), Color("#553c29"), true, PI)
	_ancestor = _person(&"ancestor", ancestor_at, PI)
	_ancestor.name = "Ancestor"
	show_ancestor(false)


func _dress_event_sites() -> void:
	_event_props.build(OLD_TREE_AT, chicken_at, TEMPLE_AT, ancestor_scroll_at, _material, _uses_authored_rope())
	_plate(red_rope_at + Vector3(0.86, 0.88, 0), "红绳勿碰", 0.89, 0.30,
		Color("#914d39"), Color("#ffebc5"), true)
	_plate(chicken_at + Vector3(1.10, 0.77, -0.36), "村口鸡\n切磋请先备案", 1.22, 0.52,
		Color("#d9bf8d"), Color("#593f2b"), true)
	_plate(TEMPLE_AT + Vector3(0, 2.65, 3.30), "吴 氏 祠 堂", 2.67, 0.51, Color("#683f34"))
	_plate(ancestor_scroll_at + Vector3(0, 0.72, 0.20), "祠堂登记簿", 0.77, 0.27,
		Color("#d1ad7b"), Color("#523a2c"))
	_plate(Vector3(4.90, 1.30, -19.75), "祠堂  →", 1.54, 0.39,
		Color("#dbc497"), Color("#553c29"), true)


func _uses_authored_rope() -> bool:
	return false


func set_life_targets(can_take_cane: bool, cargo: Array[StringName], work: Array[StringName]) -> void:
	cane_prop.visible = can_take_cane
	if can_take_cane:
		active_targets[&"cane"] = targets[&"cane"]
	else:
		active_targets.erase(&"cane")
	for id: StringName in _life_markers:
		var enabled := id in cargo or id in work
		_life_markers[id].visible = enabled
		if enabled:
			active_targets[id] = targets[id]
		else:
			active_targets.erase(id)


func _build_local_life() -> void:
	targets[&"dog"] = dog_at
	targets[&"water_shelf"] = Vector3(9.65, 0, -7.25)
	_dog_yard()
	var shelf: Vector3 = targets[&"water_shelf"]
	_crate(shelf + Vector3(0.05, 0.0, -0.30), 0.44)
	for column in 3:
		_box(shelf + Vector3(-0.10 + 0.13 * column, 0.54, -0.30),
			Vector3(0.091, 0.20, 0.093), Color("#91b7ad"))
		_box(shelf + Vector3(-0.10 + 0.13 * column, 0.66, -0.30),
			Vector3(0.054, 0.04, 0.056), Color("#6c8d9c"))
	_plate(shelf + Vector3(0, 0.41, -0.03), "水 ¥1", 0.47, 0.23, Color("#ecd8a9"), Color("#524133"))
	_collision(shelf + Vector3(0.05, 0.22, -0.30), Vector3(0.44, 0.44, 0.39))
	_life_point(&"cargo_a", Vector3(5.22, 0, -7.3), "甲号货箱", true)
	_life_point(&"cargo_b", Vector3(11.63, 0, -6.9), "乙号货箱", true)
	_life_point(&"work_a", Vector3(-5.45, 0, -16.95), "甘蔗地村务点")
	_life_point(&"work_b", shop_work_at, "小卖部村务点")
	_life_point(&"work_c", tree_work_at, "老槐树村务点")


func _dog_yard() -> void:
	var soil := dog_at + Vector3(-0.65, 0.018, 0.48)
	_box(soil, Vector3(3.68, 0.055, 2.47), Color("#988361"))
	var home := dog_at + Vector3(-1.32, 0, 0.45)
	var wood := Color("#946446")
	_box(home + Vector3(0, 0.095, 0), Vector3(1.42, 0.19, 1.53), Color("#88745c"))
	_box(home + Vector3(0, 0.57, 0.58), Vector3(1.33, 0.87, 0.22), wood)
	for side: float in [-1.0, 1.0]:
		_box(home + Vector3(0.57 * side, 0.59, -0.06), Vector3(0.22, 0.9, 1.32), wood)
		for layer in 5:
			_box(home + Vector3(side * (0.69 - layer * 0.144), 1.03 + layer * 0.095, -0.03),
				Vector3(0.225, 0.119, 1.61), Color("#7b5747").lightened(layer * 0.035))
	_box(home + Vector3(0, 1.45, -0.03), Vector3(0.26, 0.105, 1.62), Color("#a57453"))
	_collision(home + Vector3(0, 0.59, 0), Vector3(1.51, 1.18, 1.48))
	_plate(home + Vector3(0, 1.72, -0.83), "大黄的家", 1.03, 0.31, Color("#e2c78d"), Color("#553825"), false, PI)
	var bowl := dog_at + Vector3(0.56, 0.055, -0.37)
	_box(bowl, Vector3(0.36, 0.11, 0.34), Color("#667c80"))
	_box(bowl + Vector3.UP * 0.068, Vector3(0.39, 0.042, 0.37), Color("#c4b994"))
	_box(bowl + Vector3.UP * 0.091, Vector3(0.28, 0.017, 0.26), Color("#89705b"))
	_plate(Vector3(-7.7, 1.25, 6.80), "大黄狗窝  ←", 1.59, 0.38, Color("#e0c498"), Color("#513d2b"), true)
	dog = Dog.new()
	dog.position = dog_at
	add_child(dog)
	dog.build()
	dog.reset_pose(dog_heading)


func _life_point(id: StringName, at: Vector3, label_text: String, cargo := false) -> void:
	targets[id] = at
	var prop := at + Vector3(0.0, 0.0, -0.38)
	if cargo:
		_crate(prop, 0.63)
		_collision(prop + Vector3.UP * 0.30, Vector3(0.64, 0.60, 0.55))
	else:
		_box(prop + Vector3.UP * 0.49, Vector3(0.14, 0.98, 0.14), Color("#76573b"))
		_plate(prop + Vector3(0, 0.97, 0.08), "村务", 0.67, 0.34, Color("#d9bf8d"), Color("#5d4334"))
	var marker := Node3D.new()
	marker.position = at
	add_child(marker)
	var shape := Voxels.new()
	for side: float in [-1.0, 1.0]:
		shape.box(Vector3(side * 0.41, 0.035, 0), Vector3(0.037, 0.032, 0.78), Color("#d8aa57"))
		shape.box(Vector3(0, 0.035, side * 0.37), Vector3(0.82, 0.032, 0.037), Color("#d8aa57"))
	shape.attach(marker, _material).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tag := Label3D.new()
	tag.position.y = 1.44
	tag.font = SIGN_FONT
	tag.text = label_text
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.font_size = 44
	tag.outline_size = 12
	tag.pixel_size = 0.0042
	tag.modulate = Color("#ffe0a0")
	tag.outline_modulate = Color("#4d3323")
	marker.add_child(tag)
	_life_markers[id] = marker


func _light(mobile: bool) -> void:
	_environment = Environment.new()
	var sky := Sky.new()
	_sky_material = ProceduralSkyMaterial.new()
	_sky_material.sky_curve = 0.42
	_sky_material.sun_angle_max = 21.0
	_sky_material.sun_curve = 0.16
	sky.sky_material = _sky_material
	_environment.background_mode = Environment.BG_SKY
	_environment.sky = sky
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.ambient_light_sky_contribution = 0.18
	_environment.fog_enabled = true
	_environment.fog_sky_affect = 0.0
	var world := WorldEnvironment.new()
	world.environment = _environment
	add_child(world)
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 32.0 if mobile else 62.0
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(_sun)
	set_light_phase(16.0 * 60.0, 0.0)


func set_light_phase(minute: float, anomaly: float) -> void:
	# Minute of day drives the sunset. The event supplies its own blend strength.
	var dusk := snappedf(smoothstep(DUSK_START, NIGHT_START, minute), 1.0 / 80.0)
	var night := snappedf(smoothstep(NIGHT_START, FULL_NIGHT, minute), 1.0 / 80.0)
	var strange := snappedf(clampf(anomaly, 0.0, 1.0), 1.0 / 48.0)
	var blend := Vector3(dusk, night, strange)
	if blend == _light_blend:
		return
	_light_blend = blend
	_apply_daylight(dusk, night, strange)


func _apply_daylight(dusk: float, night: float, strange: float) -> void:
	_sky_material.sky_top_color = Color("#7b9eaf").lerp(Color("#a1818d"), dusk) \
		.lerp(Color("#434f71"), night).lerp(Color("#554367"), strange)
	_sky_material.sky_horizon_color = Color("#e6c8b0").lerp(Color("#dfaa8e"), dusk) \
		.lerp(Color("#8292a9"), night).lerp(Color("#a883ae"), strange)
	_sky_material.ground_horizon_color = Color("#bba387").lerp(Color("#b9907b"), dusk) \
		.lerp(Color("#69788a"), night).lerp(Color("#856c88"), strange)
	_sky_material.ground_bottom_color = Color("#767760").lerp(Color("#85665d"), dusk) \
		.lerp(Color("#50596a"), night).lerp(Color("#51485f"), strange)
	_environment.ambient_light_color = Color("#d2dbe3").lerp(Color("#d9c7c5"), dusk) \
		.lerp(Color("#abbdda"), night).lerp(Color("#b4a4cb"), strange)
	_environment.ambient_light_energy = lerpf(lerpf(0.42, 0.38, dusk), 0.48, night) * lerpf(1.0, 0.79, strange)
	_environment.fog_light_color = Color("#b6afa0").lerp(Color("#b9998d"), dusk) \
		.lerp(Color("#748399"), night).lerp(Color("#9681a5"), strange)
	_environment.fog_density = lerpf(lerpf(0.008, 0.010, night), 0.016, strange)
	_sun.rotation_degrees = Vector3(lerpf(lerpf(-34.0, -14.0, dusk), -26.0, night), -38.0, 0.0)
	_sun.light_color = Color("#ffe4bf").lerp(Color("#ffc29b"), dusk) \
		.lerp(Color("#98acd6"), night).lerp(Color("#ab93ce"), strange)
	_sun.light_energy = lerpf(lerpf(0.74, 0.58, dusk), 0.35, night) * lerpf(1.0, 0.56, strange)


func _terrain() -> void:
	_box(Vector3(0, -0.35, -8), Vector3(130, 0.68, 145), Color("#777952"))
	_collision(Vector3(0, -0.30, -8), Vector3(46, 0.60, 52))
	for position: Vector3 in [Vector3(0, -0.003, -8), Vector3(-15.8, -0.003, -8.0), Vector3(6.9, -0.003, -2.85)]:
		var width := 5.4 if position.x == 0.0 else (2.9 if position.x < 0.0 else 5.2)
		var length := 52.0 if position.x == 0.0 else (35.0 if position.x < 0.0 else 29.0)
		_road(position, width, length)
		for patch in 340:
			var at := position + Vector3(_rng.randf_range(-width / 2.08, width / 2.08),
				0.012 + float(patch % 3) * 0.002, _rng.randf_range(-length / 2.06, length / 2.06))
			if absf(at.z + 19.2) < 1.92 or absf(at.z) < 1.92 or absf(at.z - 10.4) < 1.92:
				continue
			_box(at, Vector3(_rng.randf_range(0.04, 0.42), 0.004, _rng.randf_range(0.06, 0.45)),
				_tint(Color("#a09582"), 0.14))
	for z: float in [-19.2, 0.0, 10.4]:
		_road(Vector3(-5.1, 0.009, z), 22.0, 3.8)
		for patch in 210:
			var at := Vector3(_rng.randf_range(-15.9, 5.6), 0.018, z + _rng.randf_range(-1.8, 1.8))
			_box(at, Vector3(_rng.randf_range(0.035, 0.32), 0.003, _rng.randf_range(0.05, 0.36)),
				_tint(Color("#a09582"), 0.13))
	for i in 660:
		var x := _rng.randf_range(-24, 24)
		var z := _rng.randf_range(-33, 18)
		if absf(x) < 3.0 or absf(x + 15.8) < 1.7 or absf(x - 6.9) < 2.9:
			continue
		if absf(z + 19.2) < 1.9 or absf(z) < 1.9 or absf(z - 10.4) < 1.9:
			continue
		_grass(Vector3(x, 0, z))
		_box(Vector3(x, -0.009, z), Vector3(_rng.randf_range(0.13, 0.42), 0.007, _rng.randf_range(0.08, 0.38)),
			_tint(Color("#777952"), 0.14))
	for i in 41:
		var far_x := float(i - 20) * 5.4
		var far_z := -60.0 - _rng.randf_range(0, 35)
		var height := _rng.randf_range(3.0, 9.0)
		var tone := _tint(Color("#83866e"), 0.13)
		for layer in 4:
			_box(Vector3(far_x, height * (layer + 0.5) * 0.25, far_z + layer),
				Vector3(18.0 - layer * 3.7, height * 0.25, 17.0 - layer * 2.65), tone)
	for side: float in [-1.0, 1.0]:
		_collision(Vector3(23.3 * side, 1.8, -8), Vector3(0.6, 3.6, 52))
		_collision(Vector3(0, 1.8, -8 + 26.3 * side), Vector3(46, 3.6, 0.6))
		for edge in 26:
			_box(Vector3(23.0 * side, 0.35, -33.0 + edge * 2.0),
				Vector3(0.8, 0.70, 1.93), _tint(Color("#817762"), 0.15))
	for edge in 23:
		for z: float in [-33.8, 17.8]:
			_box(Vector3(-22.0 + edge * 2, 0.36, z), Vector3(1.96, 0.72, 0.57),
				_tint(Color("#837765"), 0.15))


func _service_building() -> void:
	_building(Vector3(8.2, 0, 1.15), 7.0, 5.0, 2.8, Color("#a06851"))


func _ancestral_site() -> void:
	_building(TEMPLE_AT, 6.1, 6.0, 3.4, Color("#a87456"))


func _shop_building() -> void:
	_building(Vector3(8.5, 0, -12.4), 7.8, 6.0, 3.0, Color("#a16a53"), true)
	_plate(Vector3(8.5, 2.89, -8.07), "吴家村小卖部", 5.2, 0.74, Color("#d6b086"), Color("#873d35"))


func _road(origin: Vector3, width: float, depth: float) -> void:
	minimap_roads.append(_footprint(origin, width, depth))
	_box(origin, Vector3(width, 0.014, depth), Color("#a09582"))


func _footprint(origin: Vector3, width: float, depth: float) -> Rect2:
	var extent := Vector2(width, depth)
	return Rect2(Vector2(origin.x, origin.z) - extent * 0.5, extent)


func _building(origin: Vector3, width: float, depth: float, height: float, brick: Color, awning := false) -> void:
	minimap_buildings.append(_footprint(origin, width, depth))
	var front := origin.z + depth / 2.0
	_box(origin + Vector3(0, height / 2.0, 0), Vector3(width, height, depth), brick.darkened(0.18))
	_collision(origin + Vector3(0, height / 2.0, 0), Vector3(width, height, depth))
	_box(origin + Vector3(0, 0.18, 0), Vector3(width + 0.24, 0.36, depth + 0.22), Color("#867b68"))
	for row in floori(height / 0.18):
		for col in ceili(width / 0.38):
			var x := -width / 2.0 + 0.19 + col * 0.38 + (row % 2) * 0.19
			if x > width / 2.0 - 0.08:
				continue
			_box(Vector3(origin.x + x, 0.41 + row * 0.18, front + _rng.randf_range(0.005, 0.028)),
				Vector3(0.363, 0.164, 0.105), _tint(brick, 0.23))
		for col in floori(depth / 0.40):
			var z := -depth / 2.0 + 0.20 + col * 0.40 + (row % 2) * 0.16
			for side: float in [-1.0, 1.0]:
				_box(Vector3(origin.x + side * (width / 2.0 + 0.035), 0.41 + row * 0.18, origin.z + z),
					Vector3(0.075, 0.165, 0.382), _tint(brick, 0.17))
	for section in 13:
		var ratio := float(section) / 12.0
		var y := height + ratio * 1.45
		var z_offset := (depth * 0.5 + 0.29) * (1.0 - ratio)
		for side: float in [-1.0, 1.0]:
			for tile in ceili((width + 0.55) / 0.26):
				var x := -width / 2.0 - 0.23 + tile * 0.26
				_box(origin + Vector3(x, y, side * z_offset),
					Vector3(0.27, 0.15, depth / 23.0 + 0.12), _tint(Color("#59534a"), 0.23))
	_box(origin + Vector3(0, height + 1.54, 0), Vector3(width + 0.58, 0.16, 0.27), Color("#65584b"))
	_box(Vector3(origin.x, height - 0.07, front + 0.16), Vector3(width + 0.39, 0.19, 0.32), Color("#5d4a3a"))
	_box(Vector3(origin.x - 0.18, 1.12, front + 0.066), Vector3(1.25, 2.09, 0.09), Color("#634b3a"))
	for side: float in [-1.0, 1.0]:
		var x := origin.x + side * width * 0.31
		_box(Vector3(x, 1.62, front + 0.073), Vector3(1.06, 1.06, 0.102), Color("#bca27e"))
		_box(Vector3(x, 1.62, front + 0.143), Vector3(0.91, 0.92, 0.060), Color("#454d46"))
		_box(Vector3(x, 1.62, front + 0.184), Vector3(0.066, 0.95, 0.060), Color("#a08867"))
		_box(Vector3(x, 1.63, front + 0.184), Vector3(0.92, 0.055, 0.060), Color("#a08867"))
		_box(Vector3(x, 1.10, front + 0.213), Vector3(1.16, 0.085, 0.32), Color("#b1a28a"))
	if awning:
		for index in ceili((width + 0.45) / 0.18):
			var x := origin.x - width / 2.0 - 0.15 + 0.18 * index
			_box(Vector3(x, 2.59 + (index % 2) * 0.026, front + 0.74), Vector3(0.177, 0.07, 1.62),
				_tint(Color("#4f6d7d"), 0.11), Basis(Vector3.RIGHT, 0.14))
			_box(Vector3(x, 2.44, front + 1.53), Vector3(0.177, 0.19 + (index % 2) * 0.025, 0.077),
				_tint(Color("#527487"), 0.10))
		for x: float in [origin.x - width * 0.47, origin.x + width * 0.47]:
			_box(Vector3(x, 1.25, front + 1.40), Vector3(0.083, 2.50, 0.085), Color("#654e3c"))
			_collision(Vector3(x, 1.22, front + 1.40), Vector3(0.12, 2.44, 0.12))


func _shop_front() -> void:
	for delta: float in [-1.4, -0.60, 0.19, 1.04, 1.85]:
		_box(shop_at + Vector3(delta, 0.45, -0.95), Vector3(0.8, 0.89, 0.53), Color("#785641"))
		_box(shop_at + Vector3(delta, 0.94, -0.95), Vector3(0.83, 0.085, 0.61), Color("#a37850"))
	_collision(shop_at + Vector3(0.21, 0.47, -0.95), Vector3(4.1, 0.94, 0.62))
	var bottles := [Color("#9a5444"), Color("#7c8852"), Color("#ab8856"), Color("#698a8a"), Color("#c7ac78")]
	for index in 36:
		var x := shop_at.x - 1.70 + (index % 18) * 0.213
		var z := shop_at.z - 0.85 - (index / 18) * 0.19
		var height := _rng.randf_range(0.10, 0.19)
		_box(Vector3(x, 0.98 + height * 0.5, z), Vector3(0.09, height, 0.09), bottles[index % 5])
		_box(Vector3(x, 1.00 + height, z), Vector3(0.072, 0.04, 0.072), Color("#cebc91"))
	var freezer := shop_at + Vector3(2.9, 0.43, 0.05)
	_box(freezer, Vector3(1.51, 0.86, 0.74), Color("#b7b8a4"))
	_box(freezer + Vector3(0, 0.47, 0), Vector3(1.58, 0.11, 0.81), Color("#82a5a6"))
	_box(freezer + Vector3(0.0, 0.16, 0.378), Vector3(1.3, 0.17, 0.025), Color("#567788"))
	_collision(freezer, Vector3(1.52, 0.88, 0.77))
	_crate(shop_at + Vector3(-2.4, 0, 0.15), 0.61)
	_crate(shop_at + Vector3(-2.68, 0, -0.66), 0.70)


func _cane_plot() -> void:
	var soil := Color("#8c6947")
	for row in 6:
		var x := -13.3 + row * 0.96
		_box(Vector3(x, 0.025, -15.4), Vector3(0.77, 0.085, 8.5), _tint(soil, 0.13))
		for plant in 15:
			var at := Vector3(x + _rng.randf_range(-0.15, 0.15), 0.06, -19.1 + plant * 0.50)
			_stalk(_mesh, at, _rng.randf_range(1.12, 2.07), false)
	_plate(cane_at + Vector3(0.46, 1.68, 0.24), "偷甘蔗一根\n罚款 200 元", 2.72, 0.86,
		Color("#e0c798"), Color("#873d34"), true, 0.28)
	cane_prop = Node3D.new()
	cane_prop.position = cane_at + Vector3(-0.30, 0.0, -0.26)
	add_child(cane_prop)
	var cane_mesh := Voxels.new()
	_stalk(cane_mesh, Vector3.ZERO, 1.59, true)
	cane_mesh.attach(cane_prop, _material)
	_box(cane_at + Vector3(-0.30, 0.045, -0.26), Vector3(0.64, 0.09, 0.64), Color("#b89861"))


func _stalk(mesh: Voxels, at: Vector3, height: float, featured: bool) -> void:
	var stalk := Color("#aca354") if featured else _tint(Color("#7e8b46"), 0.24)
	mesh.box(at + Vector3.UP * height * 0.5, Vector3(0.071, height, 0.075), stalk)
	for segment in 5:
		mesh.box(at + Vector3.UP * (0.15 + (height - 0.20) * segment / 5), Vector3(0.084, 0.030, 0.088), stalk.darkened(0.26))
	for leaf in 3:
		var side := 1.0 if leaf % 2 == 0 else -1.0
		var leaf_y := height * (0.65 + leaf * 0.13)
		var leaf_color := _tint(Color("#83944a"), 0.23)
		for step in 3:
			mesh.box(at + Vector3(side * (0.09 + step * 0.14), leaf_y + step * (0.085 - leaf * 0.039), (leaf - 1) * step * 0.047),
				Vector3(0.185, 0.039, 0.097 - step * 0.019), leaf_color)


func _bus() -> void:
	_plate(Vector3(5.1, 1.68, 7.2), "末班车  18:00", 2.7, 0.54, Color("#d8bd8a"), Color("#573a2e"), true)
	_plate(Vector3(5.1, 1.11, 7.2), "车票  50 元", 1.43, 0.47, Color("#914d39"), Color("#fff0cd"))
	var at := Vector3(10.9, 0, 10.7)
	_box(at + Vector3(0, 1.05, 0), Vector3(2.65, 1.32, 4.26), Color("#c8b487"))
	_box(at + Vector3(0, 2.02, 0), Vector3(2.65, 0.76, 4.12), Color("#546367"))
	_box(at + Vector3(0, 2.51, -0.10), Vector3(2.70, 0.24, 4.02), Color("#d6c49e"))
	_box(at + Vector3(0, 0.68, 0), Vector3(2.72, 0.23, 4.31), Color("#8c5244"))
	for side: float in [-1.0, 1.0]:
		for z: float in [-1.39, 1.39]:
			_box(at + Vector3(1.11 * side, 0.46, z), Vector3(0.47, 0.83, 0.84), Color("#373836"))
			_box(at + Vector3(1.37 * side, 0.46, z), Vector3(0.072, 0.46, 0.46), Color("#827b6a"))
		for z: float in [-1.91, -0.8, 0.33, 1.46]:
			_box(at + Vector3(1.33 * side, 1.99, z), Vector3(0.052, 0.76, 0.095), Color("#c8b487"))
		_box(at + Vector3(0.91 * side, 1.03, -2.16), Vector3(0.42, 0.24, 0.065), Color("#dfcf9b"))
	_collision(at + Vector3(0, 1.06, 0), Vector3(2.68, 2.1, 4.3))


func _walls_and_props() -> void:
	for i in 15:
		var x := -13.95 + i * 0.47
		_box(Vector3(x, 0.41, -21.2), Vector3(0.464, 0.80, 0.43), _tint(Color("#917a65"), 0.17))
		_box(Vector3(x, 0.85, -21.2), Vector3(0.46, 0.09, 0.53), Color("#a38f76"))
	_collision(Vector3(-10.55, 0.45, -21.2), Vector3(7.0, 0.9, 0.52))
	for stone in 24:
		var x := -9.65 + stone * 0.34
		_box(Vector3(x, 0.186, -7.35), Vector3(0.331, 0.372, 0.31), _tint(Color("#8d7d69"), 0.18))
		_box(Vector3(x, 0.373, -7.35), Vector3(0.339, 0.062, 0.39), Color("#a3967b"))
	_collision(Vector3(-5.74, 0.199, -7.35), Vector3(8.12, 0.398, 0.31))
	_plate(Vector3(-5.18, 0.97, -7.60), "田埂近路", 1.04, 0.28, Color("#d0b685"), Color("#553c2a"), true, PI)
	var poles: Array[Vector3] = [Vector3(3.1, 0, 7.8), Vector3(3.4, 0, -4.7), Vector3(3.6, 0, -16.6)]
	for index in poles.size():
		var at := poles[index]
		_pole(at)
		_collision(at + Vector3.UP * 2.6, Vector3(0.16, 5.2, 0.15))
		for side: float in [-1.0, 1.0]:
			_box(at + Vector3(0.26 * side, 4.90, 0), Vector3(0.11, 0.14, 0.12), Color("#827f73"))
			if index > 0:
				_wire(poles[index - 1] + Vector3(0.26 * side, 4.95, 0), at + Vector3(0.26 * side, 4.95, 0))
	var bench := Vector3(3.4, 0, -15.15)
	for offset: float in [-0.68, 0.68]:
		_box(bench + Vector3(offset, 0.23, 0), Vector3(0.17, 0.46, 0.41), Color("#8e7862"))
	_box(bench + Vector3(0, 0.51, 0), Vector3(1.83, 0.095, 0.44), Color("#98734f"))
	_crate(Vector3(5.7, 0, 4.48), 0.41)
	_crate(Vector3(-4.77, 0, -6.14), 0.54)


func _pole(at: Vector3) -> void:
	_box(at + Vector3.UP * 2.6, Vector3(0.16, 5.2, 0.15), Color("#7e725f"))
	_box(at + Vector3.UP * 4.80, Vector3(0.72, 0.09, 0.10), Color("#70604d"))


func _wire(from: Vector3, to: Vector3) -> void:
	var previous := from
	for piece in range(1, 8):
		var weight := float(piece) / 7.0
		var following := from.lerp(to, weight) - Vector3.UP * sin(PI * weight) * 0.63
		var direction := previous - following
		_box(previous.lerp(following, 0.5), Vector3(0.025, 0.025, direction.length() + 0.025),
			Color("#61584c"), Basis.looking_at(direction.normalized()))
		previous = following


func _tree(at: Vector3, scale_factor: float, trunk_collision: bool) -> void:
	var bark := Color("#69533d")
	var height := scale_factor * 3.9
	for course in 14:
		var width := scale_factor * (0.64 - course * 0.020)
		_box(at + Vector3(sin(course * 0.28) * 0.18, (course + 0.5) * height / 14.0, 0),
			Vector3(width, height / 14.0 + 0.01, width), _tint(bark, 0.15))
	for side: float in [-1.0, 1.0]:
		for segment in 7:
			_box(at + Vector3(side * segment * 0.17, height * 0.62 + segment * 0.21, 0),
				Vector3(0.44, 0.34, 0.36) * scale_factor, bark)
	var foliage := [Color("#6b743e"), Color("#7e8247"), Color("#90894e"), Color("#59673b"), Color("#a39857")]
	for column in 275:
		var spread := Vector2(_rng.randf_range(-2.5, 2.5), _rng.randf_range(-1.95, 1.95))
		if (spread / Vector2(2.5, 1.95)).length_squared() > 1.0:
			continue
		var sized := _rng.randf_range(0.29, 0.75) * scale_factor
		var y := height + _rng.randf_range(-0.52, 0.77) + (2.1 - spread.length()) * 0.28
		_box(at + Vector3(snappedf(spread.x, 0.15) * scale_factor, snappedf(y, 0.15), snappedf(spread.y, 0.15) * scale_factor),
			Vector3(sized, sized * 0.66, sized), foliage[_rng.randi_range(0, foliage.size() - 1)])
	if trunk_collision:
		_collision(at + Vector3.UP * 1.30, Vector3(0.56, 2.6, 0.52) * scale_factor)


func _grass(at: Vector3) -> void:
	for blade in _rng.randi_range(1, 3):
		var tall := _rng.randf_range(0.065, 0.20)
		_box(at + Vector3(blade * 0.068, tall * 0.5, blade * 0.035),
			Vector3(0.034, tall, 0.044), _tint(Color("#777e45"), 0.28))


func _crate(at: Vector3, size: float) -> void:
	_box(at + Vector3.UP * size * 0.46, Vector3(size, size * 0.92, size * 0.86), Color("#9a734c"))
	for offset: float in [-0.33, 0.33]:
		_box(at + Vector3(offset * size, size * 0.45, size * 0.45),
			Vector3(size * 0.15, size * 0.92, size * 0.09), Color("#b08a59"))
	_box(at + Vector3.UP * size * 0.93, Vector3(size * 1.02, size * 0.09, size * 0.89), Color("#ae8757"))


func _plate(at: Vector3, message: String, width: float, height: float, color: Color,
		ink := Color("#f9e8c3"), post := false, yaw := 0.0) -> void:
	var basis := Basis(Vector3.UP, yaw)
	_box(at, Vector3(width + 0.105, height + 0.105, 0.12), Color("#5c4736"), basis)
	_box(at + basis * Vector3(0, 0, 0.072), Vector3(width, height, 0.039), color, basis)
	var label := Label3D.new()
	label.position = at + basis * Vector3(0, 0, 0.104)
	label.rotation.y = yaw
	label.font = SIGN_FONT
	label.text = message
	label.font_size = 90
	label.outline_size = 0
	label.pixel_size = minf(width / (90.0 * _longest_line(message) * 1.13), height / (93.0 * (1.0 + message.count("\n"))))
	label.modulate = ink
	add_child(label)
	if post:
		_box(Vector3(at.x, at.y / 2.0, at.z), Vector3(0.116, at.y, 0.142), Color("#6c543d"), basis)


func _longest_line(message: String) -> int:
	var count := 1
	for line in message.split("\n"):
		count = maxi(count, line.length())
	return count


func _person(role: StringName, at: Vector3, yaw: float) -> Node3D:
	var person := Person.new()
	add_child(person)
	person.position = at
	person.rotation.y = yaw
	person.build(role)
	return person


func _box(at: Vector3, size: Vector3, color: Color, basis := Basis.IDENTITY) -> void:
	_mesh.box(at, size, color, basis)


func _collision(at: Vector3, size: Vector3, yaw := 0.0, pitch := 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = at
	body.rotation = Vector3(pitch, yaw, 0)
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var block := BoxShape3D.new()
	block.size = size
	shape.shape = block
	body.add_child(shape)
	_geometry.add_child(body)
	return body


func _tint(color: Color, amount: float) -> Color:
	var delta := _rng.randf_range(-amount, amount)
	return color.lightened(delta) if delta >= 0.0 else color.darkened(-delta)


func _bake_navigation() -> void:
	var navmesh := NavigationMesh.new()
	navmesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	navmesh.geometry_collision_mask = 1
	navmesh.agent_radius = 0.50
	navmesh.agent_height = 1.75
	navmesh.agent_max_climb = 0.25
	navmesh.cell_size = 0.25
	navmesh.cell_height = 0.25
	navigation.navigation_mesh = navmesh
	navigation.bake_navigation_mesh(false)
