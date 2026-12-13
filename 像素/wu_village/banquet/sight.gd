extends Control
## 把当前物理帧与预测样本投到同一个游戏镜头。所有标记鼠标穿透。
const Paper = preload("../ui/paper.gd")
const WHITE := Color("fff8df")
const GOOD := Color("64ff9a")
const SUN := Color("ffcc48")
const TABLES := ["吴婶家","屋檐席","云鲸"]
var scene
var camera: Camera3D
var reaction := ""
var place := Vector3.ZERO
var age := 2.0
var last_left := 0.0
var _occupied: Array[Rect2] = []

func react(event: Dictionary) -> void:
	place = event.where
	age = 0.0
	match event.type:
		"serve": reaction = "上菜  +%d" % [2,3,4][event.index]
		"pond": reaction = "扑通！" if event.gain == 0 else "扑通！ +1"
		"bounce": reaction = "嘿！"
		_: reaction = "落空"

func _point(at: Vector3) -> Vector2:
	return scene.camera.screen(at)

func _orbit(at: Vector3, radius: float, ink: Color, broken := false) -> void:
	if camera.is_position_behind(at): return
	var prior := _point(at + Vector3.RIGHT * radius)
	for i in range(1,49):
		var angle := TAU*i/48
		var p := _point(at + Vector3(cos(angle),0,sin(angle))*radius)
		if not broken or i % 3 != 0:
			draw_line(prior,p,Color("17342cc0"),4,true)
			draw_line(prior,p,ink,2,true)
		prior = p

func _text(at: Vector2, copy: String, tint: Color, pixels := 16, light := WHITE) -> void:
	if not Rect2(Vector2(-70,-20),size+Vector2(140,40)).has_point(at): return
	var span := Paper.FONT.get_string_size(copy,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels)
	var wh := Vector2(ceilf(span.x)+20, pixels+12)
	var xy := (at - wh*0.5).round()
	xy.x = clampf(xy.x,8,size.x-wh.x-8)
	xy.y = clampf(xy.y,84,size.y-wh.y-83)
	var box := reserve_label(Rect2(xy,wh))
	if not box.has_area(): return
	draw_rect(Rect2(box.position+Vector2(0,2),wh),Color("122d29a0"))
	draw_rect(box,tint)
	draw_string(Paper.FONT,box.position+Vector2(10,6+pixels*0.86),copy,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels,light)

func reserve_label(box: Rect2) -> Rect2:
	# Probe upwards from the original anchor. Never bounce back down into
	# an occupied row near the toolbar. The last secondary tag may wait.
	for i in 5:
		if box.position.y < 84.0: return Rect2()
		var overlap := false
		for other in _occupied:
			if box.grow(2).intersects(other):
				overlap = true
				break
		if not overlap:
			_occupied.append(box)
			return box
		box.position.y -= box.size.y+5
	return Rect2()

func _trace(path: PackedVector3Array, split: int, hit: int, memory: bool) -> void:
	if path.size() < 2: return
	var last := _point(path[0])
	for i in range(1,path.size()):
		if not scene.camera.visible_at(path[i]): continue
		var next := _point(path[i])
		if last.distance_squared_to(next) < 103: continue
		var color := WHITE if split == -1 or i < split else SUN
		if hit >= 0 and (split < 0 or i >= split): color = GOOD
		if memory: color = Color(1,0.96,0.8,0.55)
		var r := 2.2 if memory else 3.4
		draw_circle(next,r+1.25,Color("132d2db5"))
		draw_circle(next,r,color)
		last = next
	if memory: return
	if split >= 0:
		_orbit(path[split],0.35,SUN)
	var land := path[path.size()-1]
	if not scene.camera.visible_at(land): return
	_orbit(land,0.32,GOOD if hit >= 0 else WHITE)
	draw_circle(_point(land),5,GOOD if hit >= 0 else WHITE)
	if hit < 0:
		_text(_point(land)+Vector2(0,26),"落点",Paper.INK,15)

func bowl_label(index: int, bowl: Vector3, wide: bool) -> Vector2:
	var label := _point(bowl)+Vector2(0,-54 if wide else -46)
	# 何闲在檐口摆脚。按当前机位给头部留出文字空隙。
	if index == 1:
		var face := _point(scene.game.GUEST+Vector3.UP*0.86)
		var gap := label.x-face.x
		if absf(gap)<93 and absf(label.y-face.y)<70:
			label.x = face.x + (93 if gap>=0 else -93)
	return label

func _draw() -> void:
	if not scene or not is_instance_valid(camera): return
	var s = scene.game
	_occupied.clear()
	_orbit(scene.feet + Vector3.UP*(scene.height+0.035),0.68,Paper.LIGHT)
	if scene.walking and scene.camera.visible_at(scene.destination):
		_orbit(scene.destination,0.36,Paper.GOLD,true)
	if last_left > 0 and not scene.aiming:
		_trace(s.last_path,-1,-1,true)
	if scene.placing:
		_orbit(scene.flat(scene.cursor,0),s.LEAF_RADIUS,GOOD,true)
	if scene.aiming and not scene.forecast.is_empty():
		var plan: Dictionary = scene.forecast
		_trace(plan.path,plan.bounce,plan.hit,false)
	if s.mode == "flying" and scene.camera.visible_at(s.ball):
		var pixel := _point(s.ball)
		draw_arc(pixel,14,0,TAU,32,Color("684424"),3,true)
		draw_arc(pixel,14,0,TAU,32,WHITE,1.6,true)
		var shadow := Vector3(s.ball.x,0,s.ball.z)
		draw_circle(_point(shadow),6,Color("37240c99"))
	if age < 1.05 and scene.camera.visible_at(place):
		var offset := Vector2(0,-10-46*age)
		if place.distance_to(s.bowls[1])<2:
			offset = Vector2(0,63-30*age)
		_text(_point(place)+offset,reaction,Paper.INK,17,SUN)
	for i in 3:
		var bowl: Vector3 = s.bowls[i]
		if scene.feet.distance_to(bowl)>16 or not scene.camera.visible_at(bowl): continue
		var mark: String = TABLES[i]+"  +%d" % (i+2)
		var tint := Paper.RED
		var lit := WHITE
		if s.served[i]:
			mark = TABLES[i]+"  已上"
			tint = Color("294a3de8")
		elif scene.aiming and scene.forecast.get("hit",-1)==i:
			tint = Color("0e603b")
			mark = "落点 · "+TABLES[i]
			lit = GOOD
			_orbit(bowl,s.radius(i),GOOD)
		elif i == 2 and s.pause_left > 0:
			mark = "云鲸  停 %ds" % ceili(s.pause_left)
		_text(bowl_label(i,bowl,s.wide),mark,tint,16,lit)
	if scene.near != "" and not scene.lifted and not scene.aiming and not scene.placing and s.mode == "ready":
		_text(_point(scene.feet+Vector3.UP*(scene.height+2.62)),scene.near_label(),Paper.INK,16,Paper.GOLD)
	if not scene.aiming and not scene.placing and s.mode == "ready" and not s.complete:
		if scene.height < 0.01: _person("lift",s.LIFT,3.3,"吴大爷 · 借力")
		_person("uncle",s.UNCLE,2.5,"二叔 · 停鲸")
		_person("aunt",s.COOK,2.55,"吴婶")
		_person("guest",s.GUEST,1.55,"何闲 · 慢动作")
		_person("cat",s.CAT,1.7,"阿柚 · 留座")
		if scene.feet.distance_to(s.leaf)<12 and scene.camera.visible_at(s.leaf):
			_text(_point(s.leaf)+Vector2(0,41),"笑弹荷叶",Paper.INK,15)
	if s.mode=="cat" and not scene.aiming and scene.camera.visible_at(s.ball):
		_text(_point(s.ball)+Vector2(0,71),"含住了！再抛一次",Paper.INK,16,Paper.GOLD)

func _person(id: String, at: Vector3, height: float, copy: String) -> void:
	var point := at + Vector3.UP * height
	if scene.near != id and scene.feet.distance_to(at)<13 and scene.camera.visible_at(point):
		_text(_point(point),copy,Paper.INK,15)
