extends Control

const Icons = preload("res://wu_village/art_review/ui/street_icons.gd")
const RESOLUTION := 144
const RIM := 6
const PLACE_NAMES := {
	&"director": "村委", &"station": "车站", &"cane": "甘蔗地", &"shop": "小卖部",
	&"tree": "槐树广场", &"dog": "大黄狗窝", &"hall": "吴氏祠堂",
}
var _bounds := Rect2()
var _player := Vector3.ZERO
var _direction := Vector3.FORWARD
var _places: Dictionary = {}


func _ready() -> void:
	$PlayerArrow.texture = Icons.icon(&"arrow")
	resized.connect(_place_arrow)


func configure(bounds: Rect2, roads: Array[Rect2], buildings: Array[Rect2], places: Dictionary) -> void:
	_bounds = bounds
	_places = places
	visible = bounds.has_area() and not roads.is_empty()
	if not visible:
		return
	var image := Image.create_empty(RESOLUTION, RESOLUTION, false, Image.FORMAT_RGBA8)
	# The survey is static. Rasterize once, then update only the player arrow.
	image.fill(Color("#727558"))
	for road: Rect2 in roads:
		image.fill_rect(_pixel_rect(road), Color("#b0a488"))
	for building: Rect2 in buildings:
		var roof := _pixel_rect(building)
		image.fill_rect(Rect2i(roof.position + Vector2i(1, 2), roof.size), Color("#564d40"))
		image.fill_rect(roof, Color("#726055"))
		image.fill_rect(roof.grow(-1), Color("#887268"))
		var ridge := Rect2i(roof.position + Vector2i(0, floori(roof.size.y / 2.0)), Vector2i(roof.size.x, 1))
		image.fill_rect(ridge, Color("#ab9275"))
	var sheet := Icons.SHEET.get_image()
	for id: StringName in places:
		var tile := sheet.get_region(Rect2i(Icons.icon(id).region))
		tile.resize(11, 11, Image.INTERPOLATE_NEAREST)
		var position_3d: Vector3 = places[id]
		image.blend_rect(tile, Rect2i(Vector2i.ZERO, tile.get_size()),
			Vector2i(_pixel_for(Vector2(position_3d.x, position_3d.z)).round()) - Vector2i(5, 5))
	for y in RESOLUTION:
		for x in RESOLUTION:
			var delta := Vector2(x + 0.5, y + 0.5) - Vector2.ONE * RESOLUTION / 2.0
			var edge := RESOLUTION / 2.0 - delta.length()
			if edge <= 0:
				image.set_pixel(x, y, Color.TRANSPARENT)
			elif edge < 2 or (edge > 3.5 and edge < RIM):
				image.set_pixel(x, y, Color("#3b3028"))
			elif edge <= 3.5:
				image.set_pixel(x, y, Color("#e2c697") if x + y < RESOLUTION else Color("#9b805b"))
	$Terrain.texture = ImageTexture.create_from_image(image)
	_place_arrow()


func _pixel_rect(world: Rect2) -> Rect2i:
	var start := Vector2i(_pixel_for(world.position).round())
	return Rect2i(start, Vector2i(_pixel_for(world.end).round()) - start)


func _pixel_for(xz: Vector2) -> Vector2:
	var factor := (RESOLUTION - 2.0 * RIM) / maxf(_bounds.size.x, _bounds.size.y)
	return Vector2.ONE * RESOLUTION / 2.0 + (xz - _bounds.get_center()) * factor


func project_world(at: Vector3) -> Vector2:
	return _pixel_for(Vector2(at.x, at.z)) / RESOLUTION * size


func move_player(at: Vector3, forward: Vector3) -> void:
	if _player.is_equal_approx(at) and _direction.is_equal_approx(forward):
		return
	if _places.has(&"hall") and at.distance_squared_to(_player) > 0.000001:
		var nearest := 36.0
		var caption := "吴家村"
		for id: StringName in _places:
			var mark: Vector3 = _places[id]
			var distance := Vector2(at.x - mark.x, at.z - mark.z).length_squared()
			if distance < nearest:
				nearest = distance
				caption = PLACE_NAMES[id]
		%VillageName.text = caption
	_player = at
	_direction = forward
	_place_arrow()


func _place_arrow() -> void:
	if not _bounds.has_area():
		return
	var arrow := $PlayerArrow as TextureRect
	var center := size / 2
	var radius := minf(size.x, size.y) * (0.5 - float(RIM) / RESOLUTION) - arrow.size.x * 0.5
	var point := center + (project_world(_player) - center).limit_length(maxf(radius, 0))
	arrow.position = point - arrow.size / 2
	if Vector2(_direction.x, _direction.z).length_squared() > 0.001:
		arrow.rotation = atan2(_direction.x, -_direction.z)
