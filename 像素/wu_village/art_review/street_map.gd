extends "res://wu_village/world/village_map.gd"

const Finish := preload("res://wu_village/art_review/materials/street_finish.gd")
const NOTICE_PRINT := preload("res://wu_village/art_review/materials/notice_print.png")
const Keeper := preload("res://wu_village/art_review/street_keeper.gd")

@export var animal_visual: Script
@export var notice_board_at := Vector3(17.65, 0, -4.80)

var _starting_sun_color: Color
var _starting_sun_energy: float
var _starting_fog: Color
var _starting_ambient: Color
var _starting_ambient_energy: float
var _starting_fog_density: float


func build(mobile: bool) -> void:
	Finish.weather(_material, 0.38)
	super.build(mobile)
	for lane: Node3D in $StreetSurface.get_children():
		var footprint := Vector2(5.4, 8.0)
		if absf(lane.rotation.y) > 1.0:
			footprint = Vector2(8.0, 5.4)
		minimap_roads.append(Rect2(Vector2(lane.position.x, lane.position.z) - footprint / 2.0, footprint))


func _light(mobile: bool) -> void:
	_sun = $AfternoonSun as DirectionalLight3D
	_sun.directional_shadow_max_distance = 32.0 if mobile else 65.0
	_environment = ($WorldEnvironment.environment as Environment).duplicate(true)
	$WorldEnvironment.environment = _environment
	_starting_sun_color = _sun.light_color
	_starting_sun_energy = _sun.light_energy
	_starting_fog = _environment.fog_light_color
	_starting_fog_density = _environment.fog_density
	_starting_ambient = _environment.ambient_light_color
	_starting_ambient_energy = _environment.ambient_light_energy


func _apply_daylight(dusk: float, night: float, strange: float) -> void:
	var sky := _environment.sky.sky_material as ShaderMaterial
	sky.set_shader_parameter("phase", Vector3(dusk, night, strange))
	_sun.light_color = _starting_sun_color.lerp(Color("#f1a486"), dusk).lerp(Color("#a5b6dc"), night).lerp(Color("#b29bcd"), strange)
	_sun.light_energy = _starting_sun_energy * (1.0 - 0.23*dusk) * (1.0 - 0.48*night) * (1.0 - 0.39*strange)
	_environment.ambient_light_color = _starting_ambient.lerp(Color("#bec2d6"), night).lerp(Color("#bca7ce"), strange)
	_environment.ambient_light_energy = _starting_ambient_energy * (1.0 - 0.21*night) * (1.0 - 0.18*strange)
	_environment.fog_light_color = _starting_fog.lerp(Color("#a5939c"), dusk).lerp(Color("#6e7b93"), night).lerp(Color("#967f9f"), strange)
	_environment.fog_density = _starting_fog_density + 0.003*night + 0.004*strange


func _build_event_sites() -> void:
	red_rope_at = $OldLocust.position + Vector3(-0.15, 0, 0.92)
	super._build_event_sites()


func _uses_authored_rope() -> bool:
	return true


func _service_building() -> void:
	minimap_buildings.append(Rect2(4.7, -1.35, 7.0, 5.0))
	_collision(Vector3(8.2, 1.40, 1.15), Vector3(7.0, 2.8, 5.0))


func _shop_building() -> void:
	var shop: Node3D = $ShopExterior
	var size := Vector2(7.8, 6.0)
	var center := Vector2(shop.position.x, shop.position.z)
	var spin := shop.rotation.y
	var footprint := Vector2(absf(cos(spin)) * size.x + absf(sin(spin)) * size.y,
		absf(sin(spin)) * size.x + absf(cos(spin)) * size.y)
	minimap_buildings.append(Rect2(center - footprint / 2.0, footprint))
	# The public space ends at the counter; the merchant stands inside the open facade.
	_collision(shop.position + Vector3(0, 1.5, 0), Vector3(size.x, 3, size.y), spin)
	for side in [-1.0, 1.0]:
		_collision(shop.transform * Vector3(side * 3.67, 1.2, 4.40), Vector3(0.12, 2.4, 0.12), spin)


func _shop_front() -> void:
	_notice_board()
	_orchard_edge()
	var shop: Node3D = $ShopExterior
	_collision(shop.transform * Vector3(-0.69, 0.47, 3.10), Vector3(4.1, 0.94, 0.62), shop.rotation.y)
	_collision(shop.transform * Vector3(2.00, 0.43, 4.10), Vector3(1.52, 0.88, 0.77), shop.rotation.y)
	for cottage: Node3D in $FarHouses.get_children():
		var footprint := Vector2(6.4, 5.4)
		if absf(cottage.rotation.y) > 1.0:
			footprint = Vector2(5.4, 6.4)
		var center := Vector2(cottage.position.x, cottage.position.z)
		if MAX_BOUNDS.has_point(center):
			minimap_buildings.append(Rect2(center - footprint / 2.0, footprint))
			_collision(cottage.position + Vector3.UP * 1.5, Vector3(footprint.x, 3, footprint.y))


func _tree(at: Vector3, scale_factor: float, trunk_collision: bool) -> void:
	var locust: Node3D = $OldLocust
	if at.is_equal_approx(Vector3(15.0, 0, -7.0)):
		_collision(locust.position + Vector3.UP * 1.6, Vector3(1.05, 3.2, 1.05))
	else:
		super._tree(at, scale_factor, trunk_collision)


func _person(role: StringName, at: Vector3, yaw: float) -> Node3D:
	if role == &"shopkeeper":
		var shop: Node3D = $ShopExterior
		var keeper := Keeper.new()
		keeper.name = "AuntWu"
		keeper.position = shop.transform * Vector3(-0.79, 0.14, 2.65)
		keeper.rotation.y = yaw + shop.rotation.y
		add_child(keeper)
		return keeper
	return super._person(role, at, yaw)


func _notice_board() -> void:
	var at := notice_board_at
	var angle := -0.63
	var basis := Basis(Vector3.UP, angle)
	var stone := [Color("#8a7b6d"), Color("#ac9a86"), Color("#9d8b7c")]
	var brick := [Color("#8f5948"), Color("#a46651"), Color("#945848"), Color("#ac7760")]
	for side: float in [-1.0, 1.0]:
		var post := at + basis * Vector3(side * 1.79, 0, 0)
		for row in 4:
			_box(post + Vector3.UP * (0.09 + row * 0.17), Vector3(0.46, 0.16, 0.49), stone[row % 3], basis)
		for row in 11:
			_box(post + Vector3.UP * (0.72 + row * 0.15), Vector3(0.32, 0.14, 0.36), brick[row % 4], basis)
	for row in 3:
		for block in 12:
			var x := -1.51 + block * 0.275 + (row % 2) * 0.035
			_box(at + basis * Vector3(x, 0.11 + row * 0.19, 0.0), Vector3(0.269, 0.184, 0.33), stone[(row + block) % 3], basis)
	_box(at + Vector3.UP * 1.47, Vector3(3.52, 1.79, 0.22), Color("#73503e"), basis)
	for index in 26:
		var x := (index - 12.5) * 0.15
		_box(at + basis * Vector3(x, 2.43, 0), Vector3(0.147, 0.09, 0.64), Color("#554f52"), basis)
		_box(at + basis * Vector3(x, 2.48, -0.08), Vector3(0.071, 0.07, 0.48), Color("#786e67"), basis)
	var print_face := Sprite3D.new()
	print_face.name = "PostedVillageNotices"
	print_face.texture = NOTICE_PRINT
	print_face.modulate = Color(0.84, 0.81, 0.77)
	print_face.pixel_size = 0.00597
	print_face.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	print_face.shaded = true
	print_face.double_sided = false
	print_face.position = at + basis * Vector3(0, 1.47, 0.122)
	print_face.rotation.y = angle
	add_child(print_face)
	_collision(at + Vector3.UP * 1.14, Vector3(3.85, 2.28, 0.48), angle)


func _orchard_edge() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7501
	var foliage := [Color("#545e40"), Color("#747846"), Color("#657449"), Color("#8b8950"), Color("#969056")]
	for row in 3:
		var x := 22.0 + row * 3.6
		_box(Vector3(x, 0.045, -9), Vector3(2.6, 0.10, 20), Color("#8a795c"))
		for bush in 10:
			var z := -19.0 + 2.15 * bush + (row % 2) * 0.91 + rng.randf_range(-0.45, 0.45)
			var at := Vector3(x + rng.randf_range(-0.36, 0.36), 0.0, z)
			var height := rng.randf_range(0.85, 1.90)
			_box(at + Vector3.UP * height * 0.4, Vector3(0.21, height * 0.8, 0.24), Color("#6e5640"))
			for clump in 28:
				var angle := rng.randf_range(-PI, PI)
				var radius := sqrt(rng.randf()) * 0.93
				var crown := Vector3(cos(angle) * radius, height + 0.48 * (1.0 - radius) + rng.randf_range(-0.25, 0.13), sin(angle) * radius * 0.84)
				var width := rng.randf_range(0.26, 0.64)
				var color_index := rng.randi_range(0, 3) if crown.y < height else rng.randi_range(1, 4)
				_box(at + crown, Vector3(width, width * 0.72, width * 0.82), foliage[color_index])


func _dog_yard() -> void:
	var bowl := dog_at + Vector3(0.64, 0.09, 0.18)
	_box(bowl, Vector3(0.36, 0.12, 0.32), Color("#695e50"))
	_box(bowl + Vector3.UP * 0.065, Vector3(0.42, 0.055, 0.38), Color("#b2ab8c"))
	_box(bowl + Vector3.UP * 0.095, Vector3(0.31, 0.018, 0.28), Color("#788e90"))
	dog = Dog.new()
	dog.name = "Dahuang"
	dog.position = dog_at
	add_child(dog)
	dog.bind_rig(animal_visual.build_dog(dog))
	dog.reset_pose(dog_heading)


func _pole(at: Vector3) -> void:
	if at.distance_squared_to(($BroadcastPole as Node3D).position) > 0.01:
		super._pole(at)
