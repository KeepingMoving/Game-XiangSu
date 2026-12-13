extends "../site.gd"
## 老屋复用原地块，乡亲仍沿屋前的道路走，旅客可直接穿过门洞。
const Plans = preload("../../scenery/rooms/floorplans.gd")
const Stories = preload("keepsakes.gd")
const CARDINAL := {"N":Vector3.FORWARD,"E":Vector3.RIGHT,"S":Vector3.BACK,"W":Vector3.LEFT}
const CUT = preload("../../scenery/rooms/cut.gdshader")
const GAP := 0.82
const CELL := 16
var occupied := 0
var rooms := {}
var _cells := {}
var _lamp := OmniLight3D.new()
var _page: Node3D
var _paper: Node3D
var _cut := ShaderMaterial.new()
var _sliced := 0
var _glow := 0.0
var _barrier := 0.0

func initial() -> Dictionary:
	return {"arrived":{}, "read":{}}

func build() -> void:
	_cut.shader = CUT
	_lamp.name = "Warmth"
	_lamp.omni_range = 6.6
	_lamp.omni_attenuation = 1.16
	_lamp.light_color = Color("ffdb9b")
	_lamp.shadow_enabled = false
	add_child(_lamp)
	_lamp.hide()
	_page = Model.root(self,Vector3.ZERO,"InsideStory")
	_paper = Model.blocks(_page,Vector3.ZERO,"Card",[
		[0,0,-1,42,30,3,"935930"],[0,0,1,39,27,1,"ffedbe"],
		[0,14,1,11,6,2,"e6bd64"],[11,-6,2,8,8,1,"b63221"],
		[-6,6,2,21,2,1,"694c35"],[-8,0,2,17,2,1,"694c35"],
		[-7,-6,2,19,2,1,"694c35"]])
	_page.hide()
	var terrain: StaticBody3D = host.street.get_node("ProtectedTerrain")
	var boxes := {}
	for piece: CollisionShape3D in terrain.get_children():
		if piece.shape is BoxShape3D:
			var s: Vector3 = piece.shape.size
			boxes[Vector4(piece.position.x,piece.position.z,s.x,s.z)] = piece
	for n in host.paths.address:
		var r: Dictionary = host.paths.address[n]
		var key := Vector4(r.x,r.z,r.w,r.d)
		if not boxes.has(key) or not Plans.INSIDE.has(r.id):
			push_error("门牌和地块不一致 "+r.id)
			continue
		boxes[key].free()
		_make(n,r,Plans.INSIDE[r.id])
	if rooms.size()==56: host.people.connect_houses(rooms)
	tick(0.0)

func _cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x/CELL),floori(p.z/CELL))

func _make(n: int,r: Dictionary,plan: Dictionary) -> void:
	var face: Vector3 = CARDINAL[r.face]
	var turn := atan2(face.x,face.z)
	var center := Vector3(r.x,0,r.z)
	var entry := Vector3(r.entry_x,0,r.entry_z)
	var frame := Transform3D(Basis(Vector3.UP,turn),center)
	var width: float = r.w if face.x==0 else r.d
	var depth: float = r.d if face.x==0 else r.w
	var opening: float = (frame.affine_inverse()*entry).x
	var body := StaticBody3D.new()
	body.name = r.id
	body.collision_mask = 0
	body.transform = frame
	add_child(body)
	var h: float = r.h*2.8+0.4
	var z := depth*0.5
	_solid(body,Vector3(0,h/2,-z+0.12),Vector3(width,h,0.24))
	for side in [-1.0,1.0]:
		_solid(body,Vector3((width/2-0.12)*side,h/2,0),Vector3(0.24,h,depth))
		var edge: float = width*0.5*side
		var jamb: float = opening+GAP*side
		_solid(body,Vector3((jamb+edge)/2,h/2,z-0.08),Vector3(absf(jamb-edge),h,0.37))
		_solid(body,Vector3(jamb+side*0.048,1.17,z-0.65),Vector3(0.096,2.34,0.86))
	_solid(body,Vector3(opening,(h+2.31)*0.5,z-0.13),Vector3(GAP*2,h-2.31,0.48))
	var lid: float = plan.length
	_solid(body,Vector3(0,plan.top+0.08,-z+lid*0.5),Vector3(width,0.18,lid))
	for block in plan.body:
		_solid(body,Vector3(block[0],block[1],block[2]),Vector3(block[3],block[4],block[5]))
	var shell: MeshInstance3D = host.street.get_node("Houses/"+r.id)
	var near: Array = plan.focus
	var lamp: Array = plan.lamp
	var inside := Rect2(Vector2(r.x-r.w/2,r.z-r.d/2),Vector2(r.w,r.d))
	var note := frame*Vector3(near[0],near[1]+0.22,near[2])
	rooms[n] = {"shell":shell,"normal":shell.material_override,"entry":entry,"face":face,
		"rect":inside,"light":frame*Vector3(lamp[0],lamp[1],lamp[2]),"note":note,
		"yaw":turn+signf(-near[0])*PI*0.5,"id":r.id,"title":r.name,"yard":r.planned_access=="院落"}
	var low := _cell(center-Vector3(r.w/2+4,0,r.d/2+4))
	var high := _cell(center+Vector3(r.w/2+4,0,r.d/2+4))
	for i in range(low.x,high.x+1):
		for j in range(low.y,high.y+1):
			_cells.get_or_add(Vector2i(i,j),[]).append(n)

func _solid(body: StaticBody3D,at: Vector3,size: Vector3) -> void:
	var piece := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	piece.shape = box
	piece.position = at
	body.add_child(piece)

func _slice(n: int) -> void:
	if _sliced==n: return
	if _sliced: rooms[_sliced].shell.material_override = rooms[_sliced].normal
	if n: rooms[n].shell.material_override = _cut
	_sliced = n

func camera_clearance() -> void:
	var eye=host.eye
	var candidate:=occupied if eye.overview else 0
	if not occupied and eye.mode=="third":
		var at:=Vector2(eye.position.x,eye.position.z)
		var best:=1.92
		for n in _cells.get(_cell(eye.position),[]):
			var wall: Rect2=rooms[n].rect
			var gap:=at.distance_squared_to(at.clamp(wall.position,wall.end))
			if gap<best:
				best=gap
				candidate=n
	_slice(candidate)
	if _sliced: _cut.set_shader_parameter("view_origin",eye.position)

func tick(dt: float) -> void:
	_barrier = maxf(0,_barrier-dt)
	var p: Vector3 = host.feet
	var active := 0
	var porch := 0
	var nearest := 10.24
	for n in _cells.get(_cell(p),[]):
		var r: Dictionary = rooms[n]
		if p.y<2.8 and r.rect.has_point(Vector2(p.x,p.z)):
			active = n
			break
		var dist := p.distance_squared_to(r.entry)
		if dist<nearest:
			porch = n
			nearest = dist
	if active!=occupied:
		occupied = active
		if active:
			var r: Dictionary = rooms[active]
			data.arrived[r.id] = diary.state.day
			if dt>0: host.audio.play_cue("step")
			_page.position = r.note
			_page.rotation.y = r.yaw
			_glow = 0.0
			if host.guide.track_id==0 and host.hud.guide_point.is_finite() and host.hud.guide_point.distance_squared_to(r.entry)<8.4:
				host.hud.set_guide("",Vector3.INF)
	_page.visible = occupied>0
	host.eye.confined = occupied>0 or nearest<2.4
	camera_clearance()
	var house := occupied if occupied else porch
	_lamp.visible = house!=0
	if house!=0:
		var here: Dictionary = rooms[house]
		_lamp.position = here.light
		_lamp.light_energy = (1.86 if not here.yard else 0.86)*clampf(1.0 if occupied else 1.0-nearest/10.24,0,1)
	if not occupied: return
	_glow = maxf(0.0,_glow-dt)
	_paper.position.y = 0.027*sin(diary.state.elapsed*2.5)+_glow*0.22
	_paper.rotation.z = -0.09+_glow*0.26
	if host.hud.hint=="" and host.item().is_empty() and host.locked=="":
		var title: Dictionary = rooms[occupied]
		host.hud.hint = title.id+"   "+title.title+"   ·   "+("天井" if title.yard else "屋内")+"     "+("翻过了" if data.read.has(title.id) else "找找桌上的便条")

func spots() -> void:
	if not occupied: return
	var r: Dictionary = rooms[occupied]
	spot("entry_note",Stories.verb(occupied),r.note,0.46,"一张没署名的便条。",0.16)

func use(id: String,_hold: bool) -> void:
	if occupied==0 or id!="entry_note": return
	var n := occupied
	var r: Dictionary = rooms[n]
	var first: bool = not data.read.has(r.id)
	data.read[r.id] = diary.state.day
	_glow = 1
	var saved: bool = diary.save()==OK
	var choices := []
	match n:
		2: choices.append(["翻价签",host.sites.market.shop])
		8: choices.append(["上床歇脚",host.sites.home.book.front])
		22: choices.append(["去前院看菜盘",host.guide.track.bind("公厨",host.guide.STOPS[1][1])])
		51: choices.append(["去塘边看鱼漂",host.guide.track.bind("鱼塘",host.guide.STOPS[4][1])])
	var local := ""
	for who in host.people.all:
		var actor: Dictionary = host.people.all[who]
		if actor.site!=n or actor.owner!="": continue
		local = "\n\n"+host.people.title(who)+("正往这边走。" if actor.index<actor.path.size() else "在附近"+actor.task+"。")
		break
	choices.append(["记在旅行本上",host.ui.dismiss])
	host.menu("threshold",r.id+"   /   "+r.title,Stories.NOTES[n-1]+local,choices,
		(("新抄一页" if first else "又来坐坐")+"   ·   门牌见闻 %d / 56"%data.read.size()) if saved else "没能保存，请重试。")

func motion(v: Vector3,dt: float) -> Vector3:
	if not host.controls.driving: return v
	var p: Vector3 = host.feet
	for n in _cells.get(_cell(p),[]):
		var r: Dictionary = rooms[n]
		var front: Vector3 = r.face
		if r.yard or v.dot(front)>=0: continue
		var off: Vector3 = p-r.entry
		var ds := off.dot(front)
		if ds<0 or ds+v.dot(front)*dt>1.22 or (off-front*ds).length()>1.19: continue
		if _barrier<=0:
			host.tell("三轮停在外面吧。按 E 下车，走进门。")
			_barrier = 3.0
		return v-front*v.dot(front)
	return v
