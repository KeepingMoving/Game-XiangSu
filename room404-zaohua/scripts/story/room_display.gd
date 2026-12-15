extends "res://scripts/ui/dispatch.gd"
## Field plates and enamel pockets share their geometry with the original lease.
func _has_checklist()->bool:
	return false

func update_frame(s:Dictionary,dt:float)->void:
	super(s,dt)
	if s.night==2 and s.speaker=="林晓雪":_speaker.hide()
	if _touch:
		# The touch hit map is derived from the visible field buttons.
		buttons.use.visible=not (s.get("aim_item","")=="tv_guest" and not _current)

func _alerts(s:Dictionary,w:float)->void:
	var mid:=w*.5
	# Keep the room unobstructed. The ad's countdown belongs to the CRT.
	if s.visitor and s.visited and s.visit_time>0.:
		_line(Rect2(372.,36.,154.,80.),"%04.1f 秒"%s.visit_time,32,WARN,true)
	if s.snow_exposure>0.:
		draw_arc(size*.5,46.,-PI*.5,-PI*.5+TAU*s.snow_exposure/3.,56,WARN,6.,true)
	if not _touch:
		_line(Rect2(w-240,112.,200.,49.),"Esc   暂停",27,VELLUM,true)
	if s.medal_left>0.:
		_line(Rect2(mid-417.,147.,834.,56.),"◆   "+s.medal,32,GOLD,true)
	if s.night==2 and s.speaker=="林晓雪" and s.caption:
		var span:=minf(mid-368.,p.bold.get_string_size(s.caption,0,-1,35).x+12.)
		_line(Rect2(48.,size.y-291.,span,67.),s.caption,35,VELLUM,true)
	if s.hiding:return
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
