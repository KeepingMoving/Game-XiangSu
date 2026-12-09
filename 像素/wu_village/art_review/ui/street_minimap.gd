extends "res://wu_village/ui/village_minimap.gd"

const Icons = preload("res://wu_village/art_review/ui/street_icons.gd")
const RESOLUTION := 144
const BORDER := 4
const ATLAS_PINS := {
	&"director": &"director", &"station": &"station", &"cane": &"cane", &"shop": &"shop",
	&"red_rope": &"tree", &"dog": &"dog", &"ancestor_scroll": &"hall",
	&"pass_counter": &"station", &"tea": &"shop", &"dye": &"shop",
}
const PLACE_NAMES := {
	&"director": "村委", &"station": "车站", &"cane": "甘蔗地", &"shop": "小卖部",
	&"red_rope": "槐树广场", &"dog": "大黄狗窝", &"ancestor_scroll": "吴氏祠堂",
	&"pass_counter": "南路票柜", &"tea": "三盏茶楼", &"dye": "青布染坊",
}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	$Terrain.show_behind_parent = true
	$PlayerArrow.texture = Icons.icon(&"arrow")
	resized.connect(_reproject)


func _reproject() -> void:
	if not is_node_ready() or not bounds.has_area() or size.x <= 0.0:
		return
	var image := Image.create_empty(RESOLUTION, RESOLUTION, false, Image.FORMAT_RGBA8)
	image.fill(Color("#819583"))
	for road: Rect2 in roads:
		image.fill_rect(_pixel_rect(road), Color("#dacba8"))
	for building: Rect2 in roofs:
		var roof := _pixel_rect(building)
		image.fill_rect(Rect2i(roof.position + Vector2i(1, 2), roof.size), Color("#536659"))
		image.fill_rect(roof, Color("#75685a"))
		if roof.size.x > 2 and roof.size.y > 2:
			image.fill_rect(roof.grow(-1), Color("#b3957c"))
		var ridge := Rect2i(roof.position + Vector2i(0, floori(roof.size.y / 2.0)), Vector2i(roof.size.x, 1))
		image.fill_rect(ridge, Color("#d8baa0"))
	var sheet := Icons.SHEET.get_image()
	for id: StringName in ATLAS_PINS:
		if not _labels.has(id):
			continue
		var tile := sheet.get_region(Rect2i(Icons.icon(ATLAS_PINS[id]).region))
		tile.resize(11, 11, Image.INTERPOLATE_NEAREST)
		var position_3d := _labels[id]
		image.blend_rect(tile, Rect2i(Vector2i.ZERO, tile.get_size()),
			Vector2i(_pixel_for(Vector2(position_3d.x, position_3d.z)).round()) - Vector2i(5, 5))
	for y in RESOLUTION:
		for x in RESOLUTION:
			var delta := Vector2(x + 0.5, y + 0.5) - Vector2.ONE * RESOLUTION / 2.0
			var edge := RESOLUTION / 2.0 - delta.length()
			if edge <= 0:
				image.set_pixel(x, y, Color.TRANSPARENT)
			elif edge < 1.5 or (edge > 3 and edge < BORDER):
				image.set_pixel(x, y, Color("#31473d"))
			elif edge <= 3:
				image.set_pixel(x, y, Color("#d6cba8"))
	$Terrain.texture = ImageTexture.create_from_image(image)
	player_pixel = project_world(_player_world)
	_place_arrow()
	queue_redraw()


func _pixel_rect(world: Rect2) -> Rect2i:
	var start := Vector2i(_pixel_for(world.position).round())
	return Rect2i(start, Vector2i(_pixel_for(world.end).round()) - start)


func _pixel_for(xz: Vector2) -> Vector2:
	return project_world(Vector3(xz.x, 0.0, xz.y)) / size * RESOLUTION


func update_markers(position: Vector3, facing: Vector3, destination: StringName) -> void:
	var previous_pixel := player_pixel
	var previous_heading := player_heading
	super.update_markers(position, facing, destination)
	if previous_pixel != player_pixel:
		var nearest := 36.0
		var caption := "吴家村"
		for id: StringName in PLACE_NAMES:
			if not _labels.has(id):
				continue
			var mark := _labels[id]
			var distance := Vector2(position.x - mark.x, position.z - mark.z).length_squared()
			if distance < nearest:
				nearest = distance
				caption = PLACE_NAMES[id]
		%VillageName.text = caption
	if previous_pixel != player_pixel or previous_heading != player_heading:
		_place_arrow()


func _place_arrow() -> void:
	var arrow := $PlayerArrow as TextureRect
	arrow.position = player_pixel - arrow.size / 2
	if not player_heading.is_zero_approx():
		arrow.rotation = atan2(player_heading.x, -player_heading.y)


func _draw() -> void:
	if not bounds.has_area():
		return
	draw_string(FONT, Vector2(size.x * 0.5 - 9, 17), "北", HORIZONTAL_ALIGNMENT_CENTER,
		18, 12, Color("#233d34"))
	_draw_destination()
