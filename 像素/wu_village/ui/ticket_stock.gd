extends Panel
## 纸形与孔线由成品尺寸决定。纸纤维只落在版心里。
const Ink = preload("press_inks.gd")
var stub_x := 0.0
var inset := true

func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())

func _cut(pad: float, dy := 0.0) -> PackedVector2Array:
	var end := size - Vector2.ONE * pad
	var a := 4.0 if pad < 4 else 2.0
	var b := 2 * a
	var x := end.x
	var y := end.y
	var d := pad
	var vertices := PackedVector2Array([
		Vector2(d+b,d),Vector2(x-b,d),Vector2(x-b,d+a),Vector2(x-a,d+a),
		Vector2(x-a,d+b),Vector2(x,d+b),Vector2(x,y-b),Vector2(x-a,y-b),
		Vector2(x-a,y-a),Vector2(x-b,y-a),Vector2(x-b,y),Vector2(d+b,y),
		Vector2(d+b,y-a),Vector2(d+a,y-a),Vector2(d+a,y-b),Vector2(d,y-b),
		Vector2(d,d+b),Vector2(d+a,d+b),Vector2(d+a,d+a),Vector2(d+b,d+a)])
	if dy != 0:
		for i in vertices.size(): vertices[i].y += dy
	return vertices

func _draw() -> void:
	if size.x < 32 or size.y < 32: return
	draw_colored_polygon(_cut(0,3), Color("0d211da6"))
	draw_colored_polygon(_cut(0), Ink.INK)
	draw_colored_polygon(_cut(2), Ink.PAPER)
	var random := RandomNumberGenerator.new()
	random.seed = 4319
	for i in int(size.x * size.y / 280.0):
		var xy := Vector2(random.randi_range(11,int(size.x)-11),random.randi_range(11,int(size.y)-11))
		draw_rect(Rect2(xy,Vector2(random.randi_range(1,5),1)),Color(Ink.BROWN,0.074))
	if inset:
		var line := _cut(6.5)
		line.append(line[0])
		draw_polyline(line, Color(Ink.RED,0.8), 1)
	if stub_x > 0.0 and stub_x < size.x:
		for y in range(10,int(size.y)-10,8):
			draw_rect(Rect2(stub_x,y,2,4), Color(Ink.INK,0.53))
		for y: float in [1.0,size.y-5.0]:
			draw_rect(Rect2(stub_x-3,y,8,4), Ink.INK)
