extends Control
## A precise 2D leader joins the 3D target to the action and its true binding.
const FONT := preload("res://remnant/ui/sans.ttf")
var anchor := Vector2.ZERO
var caption := ""
var key := ""
var reflected := false
var held := 0.0

func update_target(at: Vector2, message: String, binding: String, is_reflection: bool, progress: float) -> void:
	anchor=at
	caption=message
	key=binding
	reflected=is_reflection
	held=progress
	queue_redraw()

func _draw() -> void:
	if caption.is_empty() or not Rect2(Vector2.ZERO,size).has_point(anchor): return
	var gold:=Color("#d7b579") if not reflected else Color("#a1ebd9")
	var w:=FONT.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x+(39 if key else 20)
	var end:=Vector2(clampf(anchor.x+32,8,size.x-w-10),clampf(anchor.y-38,12,size.y-33))
	if anchor.x+w+42>size.x: end.x=clampf(anchor.x-w-30,8,size.x-w-10)
	var near:=Vector2(end.x if end.x>anchor.x else end.x+w,end.y+13)
	draw_line(anchor,near,Color("#111614"),3,true)
	draw_line(anchor,near,gold,1,true)
	var delta:=Vector2(3,3)
	draw_rect(Rect2(anchor-delta,delta*2),gold,false,1)
	draw_rect(Rect2(end,Vector2(w,26)),Color("#111817f2"))
	draw_rect(Rect2(end,Vector2(w,26)),Color(gold,0.8),false,1)
	var x:=end.x+8
	if key:
		draw_rect(Rect2(Vector2(x,end.y+4),Vector2(19,17)),gold)
		draw_string(FONT,Vector2(x,end.y+17),key,HORIZONTAL_ALIGNMENT_CENTER,19,12,Color("#161e1b"))
		x+=25
	draw_string(FONT,Vector2(x,end.y+18),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("#f6ecd9"))
	if held>0: draw_rect(Rect2(end+Vector2(0,24),Vector2(w*clampf(held,0,1),2)),gold)
