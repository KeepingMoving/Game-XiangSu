extends "res://scripts/ui/action_label.gd"
## A paper or object is itself the button. The story surface still owns input,
## hover, touch confirmation and focus order, even while the leaf underneath turns.
func mount(owner:Control,rect:Rect2,row:Array,style:String,colour:Color)->void:
	name=str(row[0]).replace(":","_")
	set_meta("story_id",row[0])
	caption=row[1]
	kind=style
	tint=colour
	disabled=row.size()>=4 and not row[3]
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	position=rect.position
	size=rect.size
	owner.add_child(self)

func _draw()->void:
	var w:=size.x
	var h:=size.y
	var hot:=_focus if not disabled else .0
	var colour:=tint.lerp(OXIDE,hot) if not disabled else Color("81745e")
	if kind=="tab":
		var y:=h*.5+3.*_sunk
		var stripe:=10.+7.*hot
		draw_rect(Rect2(0,4,w,h-10.),Color(colour,.06+.1*hot))
		draw_rect(Rect2(0,4,stripe,h-10.),colour)
		draw_line(Vector2(0,h-5),Vector2(w,h-5),Color(colour,.55),2.)
		_type(SONG,caption,Rect2(37.+8.*hot,y-36,w-106,72),px,colour,true)
		_arrow(Vector2(w-35.+hot*7.,y),colour)
		return
	if hot>0. or _sunk>0.:
		draw_rect(Rect2(Vector2.ZERO,size),Color("ffefba",hot*.074+_sunk*.043))
		var offset:=Vector2(7.,7.)*(1.-_sunk)
		var line:=Color("ffd781",hot*.82)
		for corner:Vector2 in [Vector2.ZERO,Vector2(w,0),size,Vector2(0,h)]:
			var d:=(size*.5-corner).sign()
			var at:=corner+d*offset
			draw_polyline(PackedVector2Array([at+Vector2(37.*d.x,0),at,at+Vector2(0,37.*d.y)]),line,4.,true)
	if kind!="leaf":return
	var extent:=91.+hot*23.-_sunk*12.
	var up:=Vector2(w,h-extent)
	var left:=Vector2(w-extent,h)
	var point:=size-Vector2(.91,.82)*extent
	draw_colored_polygon(PackedVector2Array([left,up,size]),Color("76543b"))
	draw_colored_polygon(PackedVector2Array([left,point-Vector2(10,7),up]),Color("44201350"))
	draw_colored_polygon(PackedVector2Array([left,point,up]),Color("f4d99d").lightened(hot*.18))
	draw_line(point,up,Color("fffbe2"),3.,true)
	draw_line(left,point,Color("fff5c6"),3.,true)
	draw_line(left,up,Color("845b31"),2.,true)
