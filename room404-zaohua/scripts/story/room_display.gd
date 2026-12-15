extends "res://scripts/ui/dispatch.gd"
## Field plates and enamel pockets share their geometry with the original lease.
const Household:=preload("res://scripts/story/household.gd")
const StoryBook:=preload("res://scripts/story/almanac.gd")

func _alerts(s:Dictionary,w:float)->void:
	var mid:=w*.5
	var available:=w-838.
	var goal:String=Household.goal(s)
	var urgent:bool=not s.event.is_empty()
	var ink:=GOLD
	if s.event=="drama":
		goal="二台　/　剩余 %03d 秒"%ceili(s.ad_left) if s.ad_left>0. else "把视线从电视移开"
		ink=WARN
	elif urgent:
		if s.event=="double":goal="有人敲门　·　墙机在响"
		if s.visited and s.visit_time>0.:goal+="　%.1f 秒"%s.visit_time
		ink=Color("ffb07f")
	var title:String=StoryBook.NIGHTS[s.night][0]+"  ·  "+StoryBook.NIGHTS[s.night][3]
	if urgent:title="二台  /  午夜连续剧" if s.event=="drama" else ("铁架床" if s.event=="sun" else "防盗门")
	var extent:=clampf(p.bold.get_string_size(goal,0,-1,32).x+90.,386.,available)
	var plate:=Rect2(mid-extent*.5,29.,extent,108.)
	_box(plate,Color("9f865d") if not urgent else Color("c06c43"),Color("141d19db"))
	_line(Rect2(plate.position+Vector2(16,4),Vector2(extent-32.,43)),title,24,ink)
	_line(Rect2(plate.position+Vector2(14,45),Vector2(extent-28.,57)),goal,32,VELLUM)
	if s.event=="drama":draw_rect(Rect2(plate.position.x+4,plate.end.y-4,(extent-8.)*s.ad_left/119.,5.),WARN)
	if s.snow_exposure>0.:
		draw_arc(size*.5,46.,-PI*.5,-PI*.5+TAU*s.snow_exposure/3.,56,WARN,6.,true)
		_line(Rect2(mid-137,size.y*.5-126,274,62),"别回头",32,WARN,true)
	if not _touch:
		_line(Rect2(w-240,112.,200.,49.),"Esc   暂停",27,VELLUM,true)
	if s.medal_left>0.:
		_line(Rect2(mid-417.,147.,834.,56.),"◆   "+s.medal,32,GOLD,true)
	if s.hiding:return
	var tip:bool=s.night==1 and s.elapsed<15. and not s.hand in ["thermos","noodles","mop","hot"] and not urgent and not s.done and not s.f.get("handover",false)
	if not _speaker.visible and tip and not s.verb:
		var text:="左侧移动　右侧滑动转身　靠近圆桌点交互" if _touch else "WASD 移动　　鼠标转身　　靠近圆桌按 E"
		_line(Rect2(mid-435.,size.y-376.,870.,57.),text,31,VELLUM,true)
	if s.toast_left>0. and s.toast and not _speaker.visible:
		var msg:String=s.toast
		if msg.begins_with("拿起") and s.hand:
			var k:=1.-smoothstep(.0,.23,4.2-s.toast_left)
			var rise:=1.-smoothstep(.0,.22,s.toast_left)
			var span:=clampf(p.bold.get_string_size(msg,0,-1,32).x+155.,296.,w-1170.)
			var badge:=Rect2(mid-span*.5,size.y-357.+19.*(k+rise),span,87.)
			_box(badge,Color("dda863"),Color("14251cf4"))
			art.draw(s.hand,badge.position+Vector2(52.,43.),65.+10.*k,-.18*k)
			_line(badge.grow_individual(-97,0,-18,0),msg,32,GOLD)
			return
		var width:=clampf(p.bold.get_string_size(msg,0,-1,31).x+76.,236.,minf(960.,w-1160.))
		var r:=Rect2(mid-width*.5,size.y-304.,width,63.)
		_box(r,Color("98774a"),Color("181812ec"))
		_line(r.grow_individual(-20,0,-20,0),msg,31,GOLD)
