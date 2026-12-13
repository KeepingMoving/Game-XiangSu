extends RefCounted
## 眼睛只提出候选。拾取还要经过手部距离与视线检测。
const REACH := 2.2
const DELAY := 0.18
var eye: Camera3D
var spots := {}
var target := ""
var peek := ""
var nearby: Array[String] = []
var elapsed := 0.0
var manual := false
var _last := ""
var _pin := ""
var _pin_cursor := Vector2.ZERO

func _init(cam: Camera3D) -> void:
	eye = cam

func offer(source: String,id: String,verb: String,p: Vector3,radius:=0.36,hint:="",rank:=0.0) -> void:
	spots[id] = {"owner":source,"id":id,"verb":verb,"p":p,"r":radius,"hint":hint,"rank":rank}

func clear_line(a: Vector3,b: Vector3) -> bool:
	if a.distance_squared_to(b)<0.04: return true
	var ray := PhysicsRayQueryParameters3D.create(a,b.move_toward(a,0.12),3)
	return eye.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func revealed() -> bool:
	return not target.is_empty() and elapsed+0.0000001>=DELAY

func next(cursor: Vector2) -> void:
	if nearby.is_empty(): return
	_pin_cursor = cursor
	_pin = nearby[(nearby.find(target)+1)%nearby.size()]

func accessible(feet: Vector3,id: String) -> bool:
	if not spots.has(id): return false
	var hand := feet+Vector3.UP*1.2
	var s: Dictionary = spots[id]
	return s.p.distance_to(hand)<=REACH+s.r*0.52 and clear_line(hand,s.p)

func seek(feet: Vector3,cursor: Vector2,delta: float) -> void:
	var best := INF
	var observation := INF
	var nearby_best := INF
	var fallback := ""
	nearby.clear()
	target = ""
	peek = ""
	var hand := feet+Vector3.UP*1.2
	var viewport := eye.get_viewport().get_visible_rect()
	var height := viewport.size.y
	for s in spots.values():
		var d: float = hand.distance_to(s.p)
		if d>14 or eye.is_position_behind(s.p): continue
		var screen := eye.unproject_position(s.p)
		if not viewport.has_point(screen): continue
		var pixels := height/eye.size if eye.projection==Camera3D.PROJECTION_ORTHOGONAL else height/(2.0*tan(deg_to_rad(eye.fov*0.5))*maxf(0.3,eye.position.distance_to(s.p)))
		var dist := cursor.distance_to(screen)
		var tol := maxf(17,pixels*s.r)
		var score: float = dist/tol + 0.025*d - s.rank
		if dist<=tol+26 and score<observation:
			if clear_line(eye.position,s.p):
				peek = s.id
				observation = score
		if d>REACH+s.r*0.52 or not clear_line(hand,s.p) or not clear_line(eye.position,s.p): continue
		nearby.append(s.id)
		if dist<=tol+30 and score<best:
			best = score
			target = s.id
		var nearest: float = d+0.0007*dist-s.rank
		if nearest<nearby_best:
			fallback = s.id
			nearby_best = nearest
	if target=="" and not manual: target = fallback
	if cursor.distance_to(_pin_cursor)>4 or _pin not in nearby: _pin = ""
	if _pin!="": target = _pin
	if _last!=target: elapsed = 0
	elapsed += delta
	_last = target
