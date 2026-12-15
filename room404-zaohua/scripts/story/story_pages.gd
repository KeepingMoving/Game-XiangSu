extends "res://scripts/story/lettering.gd"
const Films:=preload("res://scripts/story/cinema/cue_sheet.gd")
const B:=preload("res://scripts/story/almanac.gd")

## The active surface sits behind urgent text and the interruption flash.
var options_open:=false
var controls_open:=false

func register_page()->bool:
	if surfaces.root:
		surfaces.register(self)
		if s.mode!="breach":
			if s.mode=="room" and s.visitor and not s.paused:_visitor_bell()
			if armed:txt("再点一次确认",0.,h-53.,26,Bright,HEAVY,w,1)
			if s.medal_left>0. and s.mode=="room" and s.page and not s.paused:
				txt("◆　"+s.medal,0,top+2.,25,GOLD,HEAVY,w,1)
			if s.mode=="menu" and not s.page and s.toast_left>0.:
				txt(s.toast,w*.47,h-169.,23,GOLD,SONG,w*.48,1)
			return true
	return false

# Draw above both the field and physical inserts. The bell is ink, not a button.
func _visitor_bell()->void:
	var k:=surfaces.root.scale.x/u
	var pos:Vector2=surfaces.root.position/u
	var plate:=pos+(Vector2(386.,36.) if not s.page else Vector2(34.,24.))*k
	var rush:bool=s.visit_time>0. and s.visit_time<=3.
	var ink:=Color("ff8263") if rush else Color("ffdb96")
	var width:=218. if s.visit_time>0. else 80.
	var r:=Rect2(plate,Vector2(width,80.)*k)
	draw_rect(r,Color("1a1713f0"))
	draw_rect(r.grow(-3.*k),Color(ink,.6),false,2.*k)
	var center:=plate+Vector2(40.,38.)*k
	var secs:float=s.visit_time
	var t:float=game.Door.ANSWER_SECONDS-secs
	var swing:=sin(23.*t)*(.23 if rush else .16)*(.38+.62*pow(maxf(0.,cos(t*3.2)),4.)) if secs>0. else 0.
	draw_set_transform(center*u,swing,Vector2.ONE*k*u)
	draw_arc(Vector2(0,-12),5.,PI,TAU,12,ink,3.2,true)
	draw_colored_polygon(PackedVector2Array([Vector2(-20,14),Vector2(-14,6),Vector2(-13,-6),Vector2(-9,-11),Vector2(-5,-13),Vector2(5,-13),Vector2(9,-11),Vector2(13,-6),Vector2(14,6),Vector2(20,14)]),ink)
	draw_line(Vector2(-18,11),Vector2(18,11),Color("93623b"),2.)
	draw_circle(Vector2(-swing*9.,19.),4.3,ink)
	for side:int in [-1,1]:
		var radians:float=PI if side==-1 else 0.
		draw_arc(Vector2.ZERO,22.,radians-.51,radians+.51,9,ink,3.,true)
	draw_set_transform(Vector2.ZERO,0.,Vector2.ONE*u)
	if secs<=0.:return
	var label:="%04.1f 秒"%(ceilf(secs*10.-.00001)*.1)
	txt(label,plate.x+74.*k,plate.y+16.*k,roundi(36.*k),ink,HEAVY,132.*k,1,false)
	if not s.visited:
		var ratio:float=clampf(secs/game.Door.ANSWER_SECONDS,0.,1.)
		draw_rect(Rect2(plate+Vector2(76.,63.)*k,Vector2(124.,3.)*k),Color(ink,.2))
		draw_rect(Rect2(plate+Vector2(76.,63.)*k,Vector2(124.*ratio,3.)*k),ink)
