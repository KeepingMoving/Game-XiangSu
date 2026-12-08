extends "res://wu_village/world/village_map.gd"

@export var animal_visual: Script
@export var notice_board_at := Vector3(17.85, 0, -7.25)


func build(mobile: bool) -> void:
	super.build(mobile)
	for lane: Node3D in $StreetSurface.get_children():
		var footprint := Vector2(5.4, 8.0)
		if absf(lane.rotation.y) > 1.0:
			footprint = Vector2(8.0, 5.4)
		minimap_roads.append(Rect2(Vector2(lane.position.x, lane.position.z) - footprint / 2.0, footprint))


func _light(mobile: bool) -> void:
	var sun := $AfternoonSun as DirectionalLight3D
	sun.directional_shadow_max_distance = 32.0 if mobile else 65.0


func _shop_building() -> void:
	var shop: Node3D = $ShopExterior
	var size := Vector2(7.8, 6.0)
	var center := Vector2(shop.position.x, shop.position.z)
	minimap_buildings.append(Rect2(center - size / 2.0, size))
	# The public space ends at the counter; the merchant stands inside the open facade.
	_collision(shop.position + Vector3(0, 1.5, 0), Vector3(size.x, 3, size.y))
	for side in [-1.0, 1.0]:
		_collision(shop.position + Vector3(side * 3.67, 1.2, 4.40), Vector3(0.12, 2.4, 0.12))


func _shop_front() -> void:
	_notice_board()
	_orchard_edge()
	_collision(shop_at + Vector3(0.21, 0.47, -0.95), Vector3(4.1, 0.94, 0.62))
	_collision(shop_at + Vector3(2.9, 0.43, 0.05), Vector3(1.52, 0.88, 0.77))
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


func _notice_board() -> void:
	var at := notice_board_at
	var angle := -0.56
	var basis := Basis(Vector3.UP, angle)
	for x: float in [-1.45, 1.45]:
		_box(at + basis * Vector3(x, 1.04, 0), Vector3(0.20, 2.08, 0.22), Color("#74563f"), basis)
	_box(at + Vector3.UP * 1.32, Vector3(3.14, 1.49, 0.20), Color("#795644"), basis)
	_box(at + Vector3.UP * 2.13, Vector3(3.45, 0.15, 0.63), Color("#5e554c"), basis)
	_plate(at + basis * Vector3(0, 1.87, 0.13), "吴家村村规公示栏", 2.84, 0.33, Color("#975343"), Color("#f6dfab"), false, angle)
	_plate(at + basis * Vector3(-0.66, 1.22, 0.13), "生存指南\n离村凭票", 1.22, 0.69, Color("#d8c497"), Color("#4b4236"), false, angle)
	_plate(at + basis * Vector3(0.68, 1.25, 0.13), "末班车\n18:00 停办", 1.12, 0.65, Color("#ddd1b6"), Color("#684338"), false, angle)
	_collision(at + Vector3.UP * 1.03, Vector3(3.14, 2.06, 0.32), angle)


func _orchard_edge() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7501
	var foliage := [Color("#647044"), Color("#818255"), Color("#596346"), Color("#98895a")]
	for row in 3:
		var x := 22.0 + row * 3.6
		_box(Vector3(x, 0.045, -9), Vector3(2.6, 0.10, 20), Color("#8a795c"))
		for bush in 10:
			var z := -19.0 + 2.15 * bush + rng.randf_range(-0.45, 0.45)
			var at := Vector3(x + rng.randf_range(-0.36, 0.36), 0.0, z)
			var height := rng.randf_range(0.85, 1.90)
			_box(at + Vector3.UP * height * 0.4, Vector3(0.21, height * 0.8, 0.24), Color("#6e5640"))
			for clump in 9:
				var crown := Vector3(rng.randf_range(-0.80, 0.80), height + rng.randf_range(-0.28, 0.34), rng.randf_range(-0.70, 0.70))
				var width := rng.randf_range(0.48, 0.94)
				_box(at + crown, Vector3(width, width * 0.7, width * 0.95), foliage[rng.randi_range(0, foliage.size() - 1)])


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
