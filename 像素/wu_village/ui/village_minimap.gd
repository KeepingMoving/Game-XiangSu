extends Control

const FONT = preload("res://wu_village/ui/village_font.tres")
const PINS := {
	&"cane": ["蔗", Vector2(-12, -6)],
	&"shop": ["店", Vector2(7, 10)],
	&"red_rope": ["树", Vector2(-12, -5)],
	&"dog": ["犬", Vector2(-9, 14)],
	&"director": ["委", Vector2(7, 2)],
	&"ancestor_scroll": ["祠", Vector2(6, -5)],
}
const RIM := 18.0
const MARKER_MARGIN := 8.0

var roads: Array[Rect2] = []
var roofs: Array[Rect2] = []
var points: Dictionary[StringName, Vector3] = {}
var bounds := Rect2()
var player_pixel := Vector2.ZERO
var player_heading := Vector2.UP
var goal_id: StringName = &""
var _goal_anchor := Vector3.INF

var _labels: Dictionary[StringName, Vector3] = {}
var _terrain: Control
var _player_world := Vector3.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_terrain = Control.new()
	_terrain.name = "Terrain"
	_terrain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_terrain.show_behind_parent = true
	add_child(_terrain)
	_terrain.draw.connect(_draw_terrain)
	resized.connect(_reproject)


func configure(area: Rect2, road_rects: Array[Rect2], roof_rects: Array[Rect2],
		targets: Dictionary[StringName, Vector3]) -> void:
	bounds = area
	roads = road_rects
	roofs = roof_rects
	_labels = targets
	points.clear()
	for id: StringName in PINS:
		if targets.has(id):
			points[id] = targets[id]
	_reproject()


func project_world(position: Vector3) -> Vector2:
	var center := size * 0.5
	var scale_factor := _usable_radius() / maxf(1.0, (bounds.size * 0.5).length())
	var offset := (Vector2(position.x, position.z) - bounds.get_center()) * scale_factor
	return center + offset.limit_length(maxf(0.0, minf(center.x, center.y) - MARKER_MARGIN))


func update_markers(position: Vector3, facing: Vector3, destination: StringName) -> void:
	_player_world = position
	var pixel := project_world(position)
	var heading := Vector2(facing.x, facing.z)
	if pixel.distance_squared_to(player_pixel) < 0.12 and heading.dot(player_heading) > 0.9993 and goal_id == destination:
		return
	player_pixel = pixel
	player_heading = heading
	goal_id = destination
	queue_redraw()


func set_goal_anchor(anchor: Vector3) -> void:
	if anchor != _goal_anchor:
		_goal_anchor = anchor
		queue_redraw()


func _reproject() -> void:
	player_pixel = project_world(_player_world)
	_terrain.queue_redraw()
	queue_redraw()


func _usable_radius() -> float:
	return maxf(0.0, minf(size.x, size.y) * 0.5 - RIM)


func _map_rect(world_rect: Rect2) -> Rect2:
	var corner := project_world(Vector3(world_rect.position.x, 0.0, world_rect.position.y))
	var end := project_world(Vector3(world_rect.end.x, 0.0, world_rect.end.y))
	return Rect2(corner, end - corner)


func _draw_terrain() -> void:
	var center := size * 0.5
	var radius := minf(center.x, center.y)
	_terrain.draw_circle(center, radius, Color("#31271e"), true, -1.0, true)
	_terrain.draw_circle(center, radius - 3.0, Color("#aa8359"), true, -1.0, true)
	_terrain.draw_circle(center, radius - 5.0, Color("#747758"), true, -1.0, true)
	_terrain.draw_rect(_map_rect(bounds), Color("#858268"))
	for road: Rect2 in roads:
		_terrain.draw_rect(_map_rect(road), Color("#b5a184"))
	for roof: Rect2 in roofs:
		_terrain.draw_rect(_map_rect(roof), Color("#715749"))
	var font := FONT as Font
	_terrain.draw_string(font, Vector2(center.x - 6.0, 16.0), "北", HORIZONTAL_ALIGNMENT_LEFT,
		-1, 12, Color("#fff0ce"))

	for id: StringName in points:
		var marker := project_world(points[id])
		_terrain.draw_circle(marker, 3.0, Color("#31271e"))
		_terrain.draw_circle(marker, 1.75, Color("#f3d9a4"))
		var pin: Array = PINS[id]
		var label_position: Vector2 = marker + pin[1]
		_terrain.draw_string_outline(font, label_position, pin[0], HORIZONTAL_ALIGNMENT_LEFT,
			-1, 12, 3, Color("#4d3c29"))
		_terrain.draw_string(font, label_position, pin[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#ffedc5"))


func _draw() -> void:
	if bounds.size.is_zero_approx():
		return
	_draw_destination()
	var tangent := player_heading.orthogonal()
	var arrow := PackedVector2Array([
		player_pixel + player_heading * 7.0,
		player_pixel - player_heading * 4.0 + tangent * 4.5,
		player_pixel - player_heading * 2.0,
		player_pixel - player_heading * 4.0 - tangent * 4.5,
	])
	draw_colored_polygon(arrow, Color("#fff1bd"))
	arrow.append(arrow[0])
	draw_polyline(arrow, Color("#3a241a"), 1.5, true)


func _draw_destination() -> void:
	var anchor := _goal_anchor
	if not anchor.is_finite():
		if not _labels.has(goal_id):
			return
		anchor = _labels[goal_id]
	var mark := project_world(anchor)
	draw_polyline(PackedVector2Array([
		mark + Vector2.UP * 6.0, mark + Vector2.RIGHT * 6.0, mark + Vector2.DOWN * 6.0,
		mark + Vector2.LEFT * 6.0, mark + Vector2.UP * 6.0,
	]), Color("#ffe79a"), 2.0, true)
