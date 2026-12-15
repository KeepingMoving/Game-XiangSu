extends RefCounted
## The two OFL subsets share metrics. All sizes below are in local canvas units.
const SERIF:=preload("res://room404/assets/archive_semibold.otf")
const BOLD:=preload("res://room404/assets/archive_bold.otf")
const PAPER:=Color("f2efe9")
const GOLD:=Color("c8b08a")
const RED:=Color("b8322e")

static func fit(font:Font,value:String,width:float,pt:int,minimum:int=20)->int:
	while pt>minimum and font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>width:
		pt-=1
	return pt

static func bare(b:Button)->void:
	b.flat=true
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	var empty:=StyleBoxEmpty.new()
	for key:String in ["normal","hover","pressed","hover_pressed","disabled","focus","disabled_mirrored","normal_mirrored"]:
		b.add_theme_stylebox_override(key,empty)

static func brackets(n:Control,rect:Rect2,arm:float,tint:Color,weight:float=1.)->void:
	for i:int in 4:
		var origin:=Vector2(rect.end.x if i%2 else rect.position.x,rect.end.y if i>=2 else rect.position.y)
		var x:=Vector2.RIGHT*arm*(-1. if i%2 else 1.)
		var y:=Vector2.DOWN*arm*(-1. if i>=2 else 1.)
		n.draw_polyline(PackedVector2Array([origin+x,origin,origin+y]),tint,weight,true)
