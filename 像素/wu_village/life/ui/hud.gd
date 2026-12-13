extends Control
## 现场只显示时辰、手上物件和当前可用的动词。
const Paper = preload("../../ui/paper.gd")
const Catalog = preload("../domain/catalog.gd")
const Face = Paper.FONT
const Ink := Color("153a31")
const Green := Color("193b33ee")
const Cream := Color("fff0c9")
const Red := Color("ae3b27")
const Yellow := Color("ffcd6e")
var game
var message := ""
var age := 0.0
var note := ""
var hiding := false
var guide := ""
var guide_point := Vector3.INF
var hint := ""
var look_at_point := Vector3.INF
var rings: Array = []
var _tick := 0.0
var _max := 0.0
var _sun := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func tell(copy: String,duration: float) -> void:
	message = copy
	age = duration
	_max = duration

func set_guide(title: String,where: Vector3) -> void:
	guide = title
	guide_point = where

func update(dt: float) -> void:
	age = maxf(0,age-dt)
	_tick += dt
	queue_redraw()

func print_at(p: Vector2,copy: String,px: int,ink: Color,center:=false) -> void:
	if center: p.x -= 0.5*width(copy,px)
	draw_string(Face,p.round(),copy,HORIZONTAL_ALIGNMENT_LEFT,-1,px,ink)

func width(copy: String,px: int) -> float:
	return Face.get_string_size(copy,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x

func patch(p: Vector2,wh: Vector2,c: Color) -> void:
	p = p.round()
	draw_rect(Rect2(p+Vector2(2,3),wh),Color("1a191532"))
	draw_rect(Rect2(p+Vector2(3,0),wh-Vector2(6,0)),c)
	draw_rect(Rect2(p+Vector2(0,3),wh-Vector2(0,6)),c)

func _draw() -> void:
	if not game or not game.ready_for_play or game.ui.opened() or game.photo: return
	if not hiding:
		_date()
		_corner()
		if guide_point.is_finite(): _wayfinding()
	_bottom()
	_action()
	_feedback()
	for s in game.sites.values():
		if s.has_method("overlay"): s.overlay(self)

func _date() -> void:
	var d: Dictionary = game.diary.state
	var phase: int = game.diary.phase()
	var p := Vector2(23,21)
	patch(p,Vector2(209,56),Green)
	var badge := p+Vector2(10,9)
	draw_rect(Rect2(badge,Vector2(38,38)),Red)
	draw_rect(Rect2(badge+Vector2(3,3),Vector2(32,32)),Color("efd5a6"),false,1)
	print_at(badge+Vector2(19,26),["晨","午","暮"][phase],21,Cream,true)
	print_at(p+Vector2(61,23),"老槐庄   ·   第 %d 天"%d.day,16,Cream)
	print_at(p+Vector2(61,46),game.diary.time_text(),19,Yellow)
	var x := p.x+123
	for i in 3:
		draw_rect(Rect2(x+i*24,60,20,3),Color("768870"))
		var progress := clampf(d.elapsed/720.0-i,0,1)
		draw_rect(Rect2(x+i*24,60,20*progress,3),Yellow)

func _corner() -> void:
	var shortcuts: String = game.bindings.localize("M   村图      B   晚报      H   操作")
	var w := maxf(256,width(shortcuts,16)+28)
	var x := size.x-w-23
	patch(Vector2(x,21),Vector2(w,40),Green)
	print_at(Vector2(x+14,47),shortcuts,16,Cream)
	if game.diary.last_error!=OK: print_at(Vector2(x,90),"存档失败，请先重试保存",18,Yellow)

func _bottom() -> void:
	var x := 23.0
	var d: Dictionary = game.diary.state
	var item: Dictionary = game.item()
	if not hiding:
		var sig: String = Catalog.SIGNS[d.signs[d.active]]
		var cooldown: float = game.sites.skills.remaining()
		var label := "F   "+sig+("  %d 秒"%ceili(cooldown) if cooldown>0 else "     X  换签")
		label = game.bindings.localize(label)
		patch(Vector2(x,size.y-64),Vector2(width(label,16)+26,41),Green)
		print_at(Vector2(x+13,size.y-37),label,16,Cream)
		var tools: String = game.bindings.localize("Tab  旅行本     右拖  转身")
		var w := width(tools,16)+28
		patch(Vector2(size.x-w-23,size.y-64),Vector2(w,41),Green)
		print_at(Vector2(size.x-w-9,size.y-37),tools,16,Cream)
	if not item.is_empty() or hint!="":
		var label: String = hint if hint!="" else item.title+"    左键  放下     R  收回"
		label = game.bindings.localize(label)
		var px := 17
		while width(label,px)>size.x-550 and px>14: px-=1
		var wh := Vector2(width(label,px)+32,41)
		patch(Vector2((size.x-wh.x)*0.5,size.y-64),wh,Cream)
		print_at(Vector2(size.x*0.5,size.y-37),label,px,Ink,true)

func _wayfinding() -> void:
	var d: float = game.feet.distance_to(guide_point)
	if d<1.65: return
	var dir: Vector3 = (guide_point-game.feet).rotated(Vector3.UP,-game.eye.yaw)
	var angle := atan2(dir.x,-dir.z)
	var msg := "%s    %d 米"%[guide,ceili(d)]
	var w := width(msg,16)+56
	var xy := Vector2(size.x*0.5-w/2,23)
	patch(xy,Vector2(w,38),Green)
	var c := xy+Vector2(20,19)
	draw_colored_polygon(PackedVector2Array([c+Vector2(0,-11).rotated(angle),c+Vector2(-8,8).rotated(angle),c+Vector2(0,5).rotated(angle),c+Vector2(8,8).rotated(angle)]),Yellow)
	print_at(xy+Vector2(40,25),msg,16,Cream)

# 物件在多人之间时，在附近找既在屏内、又不压住眼睛的空白处。
func spare_faces(center: Vector2,base: Vector2,wh: Vector2,faces: Array) -> Vector2:
	var best:=base
	var minimum:=INF
	var domain:=Vector2(16,89)
	for p: Vector2 in [base,center+Vector2(27,21),center+Vector2(-wh.x-31,-53),
			center+Vector2(-wh.x-31,21),center+Vector2(-wh.x*.5,-128),center+Vector2(-wh.x*.5,69)]:
		p=p.clamp(domain,size-wh-Vector2(16,102))
		var box:=Rect2(p,wh)
		var cost:=p.distance_squared_to(base)*0.00001
		if box.grow(12.0).has_point(center): cost+=22.0
		for face: Vector2 in faces:
			if box.grow(42.0).has_point(face): cost+=10.0
			if box.grow(23.0).has_point(face): cost+=60.0
		if cost<minimum:
			best=p
			minimum=cost
		if cost==0: break
	return best

func _at_eyes() -> Array:
	var eyes: Array[Vector2]=[]
	for spot: Dictionary in game.focus.spots.values():
		if not spot.id.begins_with("chat_") and spot.owner!="people": continue
		if spot.p.distance_squared_to(game.feet)>31 or not game.eye.visible_at(spot.p): continue
		eyes.append(game.eye.screen(spot.p))
	return eyes

func _action() -> void:
	var f = game.focus
	var press = game.press
	if game.press.aiming() or game.dragging or game.locked!="": return
	if f.target=="" or not f.revealed() or not f.spots.has(f.target): return
	var action: Dictionary = f.spots[f.target]
	var center: Vector2 = game.eye.screen(action.p)
	var copy: String = action.verb
	if copy.is_empty(): return
	var h := 37.0
	var key: String = game.bindings.name_of(KEY_E)
	var tag := maxf(width(key,17)+10,27)
	var wh := Vector2(width(copy,18)+30+tag,h)
	var xy := center+Vector2(27,-53)
	if f.target=="paper": xy = center+Vector2(66,34)
	elif f.target.begins_with("chat_") or f.target.begins_with("passing_") or action.owner=="people":
		# 近看时提词退到肩外，给眼睛与手边动作留空。
		var m:=maxf(0.92,game.eye.position.distance_to(action.p))
		var pad:=clampf(size.y*0.47/m,65,265)
		xy=center+Vector2(pad,5)
		if xy.x+wh.x>size.x-16: xy.x=center.x-wh.x-pad
	elif action.owner=="tour": xy=spare_faces(center,xy,wh,_at_eyes())
	if xy.x+wh.x>size.x-16: xy.x = center.x-wh.x-32
	xy.x = clampf(xy.x,16,size.x-wh.x-16)
	xy.y = clampf(xy.y,89,size.y-139)
	draw_line(center,xy+Vector2(15,20),Cream,1.5,true)
	draw_circle(center,6.0+sin(_tick*4)*1.2,Ink)
	draw_circle(center,3.6,Yellow)
	patch(xy,wh,Cream)
	draw_rect(Rect2(xy+Vector2(5,5),Vector2(tag,27)),Red)
	print_at(xy+Vector2(5+tag*0.5,25),key,17,Cream,true)
	print_at(xy+Vector2(tag+13,25),copy,18,Ink)
	if press.code==KEY_E:
		draw_arc(center,16,-PI*0.5,-PI*0.5+TAU*minf(press.elapsed/press.limit(),1),40,Yellow,4,true)

func _feedback() -> void:
	if age>0:
		var px := 18
		while width(message,px)>size.x-112 and px>14: px-=1
		var w := width(message,px)+44
		var y := size.y-127+9*maxf(0,1-(_max-age)*7)
		patch(Vector2((size.x-w)*0.5,y),Vector2(w,44),Green)
		print_at(Vector2(size.x*0.5,y+29),message,px,Cream,true)
	if game.press.code==KEY_R and game.press.elapsed>0.27:
		draw_arc(size*0.5,31,0.0,TAU*minf(1.0,game.press.elapsed*0.5),64,Yellow,5,true)
