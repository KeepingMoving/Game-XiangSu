extends Control
## 当前图上的房屋、村民、路网与真实角色位置使用同一比例。
const Paper = preload("../../ui/paper.gd")
var game
var selected := 0
var addresses := false
var points: Array
var map_image: ImageTexture

func _init(g,stops: Array,porches:=false) -> void:
	addresses = porches
	game = g
	points = stops
	mouse_filter = MOUSE_FILTER_IGNORE
	var mask: Image = game.street.terrain.get_image()
	if mask.is_compressed(): mask.decompress()
	mask.resize(384,384,Image.INTERPOLATE_BILINEAR)
	var map := Image.create_empty(384,384,false,Image.FORMAT_RGB8)
	for y in 384:
		for x in 384:
			var t := mask.get_pixel(x,y)
			var c := Color("abb484").lerp(Color("e8d399"),clampf(t.r*1.9,0,1))
			if t.b-t.r*.94>0.46: c = Color("558985")
			map.set_pixel(x,y,c)
	map_image = ImageTexture.create_from_image(map)

func highlight(i: int) -> void:
	selected = i
	queue_redraw()

func _dot(at: Vector3) -> Vector2:
	return size*0.5+Vector2(at.x,at.z)*size.x/228.0

func _draw() -> void:
	var k := size.x/228.0
	var margin := k*14
	draw_texture_rect_region(map_image,Rect2(Vector2.ZERO,size),Rect2(21,21,342,342))
	for row in game.paths.address.values():
		var p := _dot(Vector3(row.x,0,row.z))
		var side := Vector2(row.w,row.d)*k
		draw_rect(Rect2(p-side*0.5,side),Color("ad5133" if row.planned_access=="室内" else "287669"))
		if addresses:
			var door := _dot(Vector3(row.entry_x,0,row.entry_z))
			draw_circle(door,2.55,Paper.LIGHT)
	if not addresses:
		for n in game.people.all:
			draw_circle(_dot(game.people.all[n].p),3.1,Paper.INK)
	for i in points.size():
		if addresses and i!=selected: continue
		var at := _dot(points[i][1])
		var active := i==selected
		draw_circle(at,9.0 if active else 5.0,Paper.RED if active else Paper.PAPER)
		draw_circle(at,8.0 if active else 5.0,Paper.INK,false,1.5)
	var you := _dot(game.feet)
	if selected<points.size():
		var which: Array = points[selected]
		var xy := _dot(which[1])
		var caption := str(which[0])
		var w := Paper.FONT.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+22
		var lead := Vector2(clampf(xy.x-w*0.5,0,size.x-w),xy.y-47 if xy.y>56 else xy.y+14)
		draw_dashed_line(you,xy,Paper.RED,2.0,5.0)
		draw_rect(Rect2(lead,Vector2(w,30)),Paper.INK)
		draw_string(Paper.FONT,lead+Vector2(11,21),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,17,Paper.LIGHT)
	draw_circle(you,9,Paper.LIGHT)
	draw_circle(you,5,Paper.RED)
	draw_line(you,you+Vector2.UP.rotated(-game.eye.yaw)*15,Paper.RED,3)
	draw_rect(Rect2(Vector2.ZERO,size),Paper.INK,false,2)
	draw_string(Paper.FONT,Vector2(margin-16,margin),"北",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Paper.INK)
