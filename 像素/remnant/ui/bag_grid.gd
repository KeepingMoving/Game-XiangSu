extends Control

signal chosen(id: String)
const FONT = preload("res://remnant/ui/sans.ttf")
const CELL := Vector2(78,26)
var items: Array = []
var selected := ""

func populate(list: Array, current: String) -> void:
	items=list
	selected=current
	custom_minimum_size=Vector2(CELL.x*6,CELL.y*5)
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	queue_redraw()

func _draw() -> void:
	for y in 5:
		for x in 6:
			draw_rect(Rect2(Vector2(x,y)*CELL,CELL-Vector2.ONE),Color("#334741"))
	for item in items:
		var r:=Rect2(Vector2(item.x,item.y)*CELL,Vector2(item.width,item.height)*CELL-Vector2.ONE)
		draw_rect(r,Color("#776241") if str(item.id)==selected else Color("#426358"))
		draw_rect(r,Color("#d9b875") if str(item.id)==selected else Color("#7f978b"),false)
		draw_string(FONT,r.position+Vector2(4,18),str(item.label),HORIZONTAL_ALIGNMENT_LEFT,int(r.size.x-7),12,Color("#f0ead7"))

func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT: return
	var cell:=Vector2i((event.position/CELL).floor())
	if not Rect2i(0,0,6,5).has_point(cell): return
	for item in items:
		if Rect2i(item.x,item.y,item.width,item.height).has_point(cell):
			chosen.emit("select/"+str(item.id))
			accept_event()
			return
	chosen.emit("place/%d,%d" % [cell.x,cell.y])
	accept_event()
