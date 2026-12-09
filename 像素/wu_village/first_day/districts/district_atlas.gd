extends Control
## Field-guide drawing. Both map scales read footprints from the same walkable village.

const Layout := preload("res://wu_village/first_day/districts/district_layout.gd")
const FONT := Layout.FONT
const PAPER := Color("#eee9d9")
const INK := Color("#293e35")
const MUTED := Color("#576654")
const OPEN := Color("#dce2c9")
const MARKET := Color("#e7c788")
const WORKS := Color("#cb8e76")
const ROOF := Color("#8f6d54")
const YOU := Color("#0c6470")
const RUST := Color("#944a35")

var player_world := Vector2.ZERO
var world_rect := Rect2()
var _roofs: Array[Rect2] = []
var _roads: Array[Rect2] = []
var _stops: Array[Dictionary] = []
var _detail := false
var _pass := false
var _large_print := false
var _plot := Rect2()
var _scale := 1.0


func configure(world: Node3D, morning: Node3D, player_at: Vector3, has_pass: bool, detail: bool,
		large_print := false) -> void:
	name = "DistrictAtlas"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_pass = has_pass
	_large_print = large_print
	_detail = detail
	player_world = Vector2(player_at.x, player_at.z)
	world_rect = Rect2(-28,-37,57,129) if detail else morning.districts.minimap_bounds()
	_roads.assign(world.overview_roads)
	_roads.append_array(morning.districts.roads)
	_roofs.assign(world.overview_roofs)
	_roofs.append_array(morning.districts.roofs)
	_stops.clear()
	if detail:
		_add("北河钓位",morning.pond.global_position,Vector2(22,-2))
		_add("吴大爷的西田",morning.field.global_position,Vector2(-27,1))
		_add("村口出发处",world.start,Vector2(26,-5))
		_add("南路票柜",morning.districts.get_node("TicketCounter").global_position,Vector2(27,-4))
		_add("青布染坊",morning.districts.get_node("DyeCounter").global_position,Vector2(-29,1))
		_add("三盏茶楼",morning.districts.get_node("TeaCounter").global_position,Vector2(27,-1))
	else:
		_add("老村与北河",morning.pond.global_position,Vector2(24,2))
		_add("南路票柜",morning.districts.get_node("TicketCounter").global_position,Vector2(28,-11))
		_add("商店街门楼",Vector3(0,0,Layout.MARKET_START),Vector2(-33,13))
		for entry: Array in Layout.SHOPS:
			if entry[1] in ["西圩晒布场","南圩风车磨坊"]:
				var centre: Vector2 = entry[2]
				_add(entry[1],Vector3(centre.x,0,centre.y),Vector2(21,-9))
		var closure := Layout.WORKS.get_center()
		_add("东南封堤",Vector3(closure.x,0,closure.y),Vector2(-19,13))
	resized.connect(queue_redraw)
	queue_redraw()


func _add(caption: String, at: Vector3, label_offset: Vector2) -> void:
	_stops.append({"caption":caption,"at":Vector2(at.x,at.z),"offset":label_offset})


func _point(world_at: Vector2) -> Vector2:
	return _plot.position+(world_at-world_rect.position)*_scale


func _footprint(area: Rect2, color: Color, border := false) -> void:
	var visible_area := area.intersection(world_rect)
	if not visible_area.has_area():
		return
	var rectangle := Rect2(_point(visible_area.position),visible_area.size*_scale)
	draw_rect(rectangle,color)
	if border:
		draw_rect(rectangle,MUTED,false,1.2)


func _caption(at: Vector2, copy: String, px: int, tint := INK) -> void:
	draw_string(FONT,at,copy,HORIZONTAL_ALIGNMENT_LEFT,-1,px,tint)


func _draw() -> void:
	if not world_rect.has_area() or size.x < 40 or size.y < 40:
		return
	var key_width := clampf(size.x*0.32,190.0,295.0)
	var print_area := Rect2(Vector2(10,8),Vector2(size.x-key_width-28,size.y-22))
	var bounds := print_area.grow(-14)
	_scale = minf(bounds.size.x/world_rect.size.x,bounds.size.y/world_rect.size.y)
	_plot = Rect2(bounds.get_center()-world_rect.size*_scale/2.0,world_rect.size*_scale)
	draw_rect(print_area,PAPER)
	draw_rect(print_area,Color("#b8b7a2"),false,1.0)
	_footprint(Layout.EXTENSION,OPEN,true)
	_footprint(Layout.CORE,OPEN,true)
	var paid := Layout.EXTENSION
	paid.position.y = Layout.MARKET_START
	paid.size.y = Layout.EXTENSION.end.y - Layout.MARKET_START
	_footprint(paid,MARKET)
	for lane in _roads:
		_footprint(lane,Color("#fff2d3"))
	for roof in _roofs:
		_footprint(roof,ROOF)
	_footprint(Layout.WORKS,WORKS,true)
	if Layout.WORKS.intersects(world_rect):
		var zone := Rect2(_point(Layout.WORKS.position),Layout.WORKS.size*_scale)
		for row in range(6):
			var k := (row+0.5)/6.0
			draw_line(zone.position+Vector2(0,zone.size.y*k),
				zone.position+Vector2(zone.size.x*k,0),Color("#aa6555"),1.0)
	for i in _stops.size():
		var stop: Dictionary = _stops[i]
		var anchor := _point(stop.at)
		var badge: Vector2 = (anchor+Vector2(stop.offset)).clamp(print_area.position+Vector2(13,13),print_area.end-Vector2(13,13))
		draw_line(anchor,badge,INK,1.4,true)
		draw_circle(anchor,2.5,INK)
		_number(badge,i+1)
	if world_rect.has_point(player_world):
		var player_mark := _point(player_world)
		draw_circle(player_mark,7.8,Color("#fffbe6"),true,-1,true)
		draw_circle(player_mark,5.5,YOU,true,-1,true)
	_caption(print_area.position+Vector2(12,25),"↑ 北",22 if _large_print else 18)
	_draw_key(print_area.end.x+20,size.y)


func _number(at: Vector2, n: int) -> void:
	var radius := 13.0 if _large_print else 10.5
	var px := 20 if _large_print else 15
	draw_circle(at,radius,Color("#fff5d8"),true,-1,true)
	draw_arc(at,radius-0.2,0,TAU,24,INK,1.3,true)
	var glyph := str(n)
	var width := FONT.get_string_size(glyph,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	_caption(at+Vector2(-width*0.5,px*0.34),glyph,px)


func _draw_key(x: float, height: float) -> void:
	var gap := clampf((height-116)/8.0,24,39)
	_caption(Vector2(x,27),"路边地标",26 if _large_print else 23)
	draw_line(Vector2(x,39),Vector2(size.x-5,39),Color("#b4b5a1"),1)
	for i in _stops.size():
		var y := 54+(i+0.35)*gap
		_number(Vector2(x+12,y),i+1)
		_caption(Vector2(x+32,y+6),_stops[i].caption,24 if _large_print else 19)
	var legend := 65+_stops.size()*gap
	draw_circle(Vector2(x+12,legend),5.8,YOU)
	var small_px := 21 if _large_print else 17
	_caption(Vector2(x+32,legend+5),"你的位置" if world_rect.has_point(player_world) else "你在这张详图外",small_px)
	legend += gap
	draw_rect(Rect2(x+4,legend-6,16,12),MARKET)
	_caption(Vector2(x+32,legend+6),"商街 · 已持票" if _pass else "商街 · 凭票进入",small_px)
	legend += gap
	draw_rect(Rect2(x+4,legend-6,16,12),WORKS)
	_caption(Vector2(x+32,legend+6),"施工 · 封闭",small_px,RUST)
