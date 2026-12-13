extends "res://wu_village/banquet/orbit.gd"
## 复用旧村的树冠遮挡、瞄准投影和相机体积查询。
const SHOULDER := 1.23
const GAZE := 1.54
@export_range(2.1,6.2) var boom := 3.95
var mode := "third"
var before_yard := "third"
var point := Vector3.INF
var focus_at := Vector3.ZERO
var in_wall := false
var confined := false
var _align := false
var neighbours: Dictionary={}
var visitors: Dictionary={}
var steady := false
var serving := false
var _pull_back := 0.0
var _shoulder := SHOULDER
var _other_side := false
var companion_at := Vector3.INF
var reading_at := Vector3.INF
var _reading_left := false
var _work_left := false

func _ready() -> void:
	super()
	canopy_shader = preload("../../banquet/canopy.gdshader")
	sensitivity = 0.0043
	tilt = 0.235
	fov = 58
	size = 19.5

func switch(view: String,at: Vector3) -> void:
	if view=="yard" and mode!="yard": before_yard = mode
	point = at
	_align = view!="yard" and mode!="yard" and at.is_finite()
	mode = view
	overview = view=="yard"
	_arm = 1.0

func turn(relative: Vector2) -> void:
	_align = false
	yaw = wrapf(yaw-relative.x*sensitivity,-PI,PI)
	tilt = clampf(tilt+relative.y*sensitivity,-0.94,1.22)

# 只处理旅客身后的遮挡。镜头向另一侧绕，乡亲保留可见、可碰撞和可交谈状态。
func _margin(pivot: Vector3,arm: Vector3) -> float:
	var origin:=pivot-Vector3.UP*0.24
	var eye_end:=pivot+arm
	var limit:=arm.length_squared()+4.0
	var best:=1.35
	for actor in neighbours.values():
		var p: Vector3=actor.p
		if origin.distance_squared_to(p)>limit: continue
		var head:=p+Vector3.UP*1.49
		var nearest:=Geometry3D.get_closest_point_to_segment(head,origin,eye_end)
		if origin.distance_squared_to(nearest)<0.20: continue
		best=minf(best,head.distance_to(nearest))
	return best

# 旁观人干活时，最近的正面人物和背包分居两侧。赶路的路人不牵动镜头。
func _work_side(pivot: Vector3,right: Vector3) -> float:
	var best := 3.36
	var side := INF
	var ahead := Vector3.FORWARD.rotated(Vector3.UP,yaw)
	for r in neighbours.values():
		var delta: Vector3 = r.p - pivot
		if delta.length_squared()>17 or r.speed>0.02 or r.act in ["read","idle","rest"]: continue
		var forward := delta.dot(ahead)
		if forward<0.6 or forward>best: continue
		var across := delta.dot(right)
		if absf(across)>1.43: continue
		side = across
		best = forward
	for spot: Vector3 in visitors.values():
		var delta:=spot-pivot
		if delta.length_squared()>17: continue
		var forward:=delta.dot(ahead)
		var across:=delta.dot(right)
		if forward<0.55 or forward>best or absf(across)>1.42: continue
		best=forward
		side=across
	if is_inf(side):
		_work_left=false
		return SHOULDER
	if side < -0.08: _work_left=true
	if side > 0.24: _work_left=false
	var spread := lerpf(2.51,SHOULDER,smoothstep(0.05,0.67,absf(side)))
	return -spread if _work_left else spread

func _offset(pivot: Vector3,back: Vector3,right: Vector3,dt: float) -> float:
	if confined or neighbours.is_empty():
		_other_side=false
		_shoulder=SHOULDER
		return 0.42 if confined else _shoulder
	if steady and dt>0: return _shoulder
	var main:=_margin(pivot,back+right*SHOULDER)
	if main>1.16: _other_side=false
	elif main<0.85 or _other_side:
		var left:=_margin(pivot,back-right*SHOULDER)
		if left<main-0.16: _other_side=false
		elif left>main+0.28: _other_side=true
	var want: float=-SHOULDER if _other_side else SHOULDER
	# 站到报纸右边会用自己的背包挡住大爷。两侧保留重叠区，走动时平滑换肩。
	if companion_at.distance_squared_to(pivot)<12 and not _other_side:
		# 同行物离开摊位时让出锅边一侧。只换肩，不锁定玩家转向。
		var companion:=companion_at-pivot
		if companion.dot(Vector3.FORWARD.rotated(Vector3.UP,yaw))>0.36:
			want=2.21 if companion.dot(right)>-0.16 else -2.21
	elif reading_at.distance_squared_to(pivot)<12 and main>1.0 and _margin(pivot,back-right*SHOULDER)>1.0:
		var d:=reading_at-pivot
		var forward:=d.dot(Vector3.FORWARD.rotated(Vector3.UP,yaw))
		var side:=d.dot(right)
		if forward>0.35 and forward<3.05 and absf(side)<1.58:
			if side<0.19: _reading_left=true
			elif side>0.45: _reading_left=false
			if _reading_left: want=-2.54
			else: want=lerpf(1.80,SHOULDER,smoothstep(0.45,0.78,side))
		else: _reading_left=false
	elif not serving and not _other_side and main>1.0 and absf(tilt)<0.57:
		var desired := _work_side(pivot,right)
		if desired>0 or _margin(pivot,back+right*desired)>1.0: want=desired
	_shoulder=move_toward(_shoulder,want,dt*5.4) if dt>0 else want
	return _shoulder

func track(feet: Vector3,dt: float) -> void:
	var pivot := feet+Vector3.UP*GAZE
	var facing := Vector3.FORWARD.rotated(Vector3.UP,yaw)
	in_wall = false
	if overview:
		projection = PROJECTION_ORTHOGONAL
		position = feet+Vector3(0,29,20).rotated(Vector3.UP,yaw)
		focus_at = feet+Vector3.UP*0.55
		look_at(focus_at)
	else:
		projection = PROJECTION_PERSPECTIVE
		if _align and point.distance_squared_to(pivot)>0.03:
			var offset := point-pivot
			yaw = atan2(-offset.x,-offset.z)
			tilt = clampf(-asin(offset.normalized().y),-0.94,1.22)
			facing = Vector3.FORWARD.rotated(Vector3.UP,yaw)
		var dir := facing*cos(tilt)-Vector3.UP*sin(tilt)
		position = pivot
		if mode!="first":
			var right := Vector3.RIGHT.rotated(Vector3.UP,yaw)
			if not steady or dt<=0.0:
				var more := 0.85 if serving else 0.0
				_pull_back = move_toward(_pull_back,more,dt*5.8) if dt>0 else more
			var length := minf(boom,2.92) if confined else boom+_pull_back
			var arm := -dir*length+right*_offset(pivot,-dir*length,right,dt)
			_probe.transform = Transform3D(Basis.IDENTITY,pivot)
			_probe.motion = arm
			var found := get_world_3d().direct_space_state.cast_motion(_probe)[0]
			_arm = minf(_arm+dt*2.5,found) if dt>0 else found
			in_wall = arm.length()*maxf(0.0,_arm-0.015)<(2.15 if confined else 1.05)
			position += arm*maxf(_arm-0.015,0.0)
		focus_at = pivot+dir*4.6
		if _align and point.distance_squared_to(pivot)>0.03: focus_at = point
		look_at(focus_at)
	_align = false
	_canopy.set_shader_parameter("eye",position)
	_canopy.set_shader_parameter("focus",pivot+facing*1.45)

func cursor_at(pixel: Vector2,max_dist:=55.0) -> Vector3:
	var from := project_ray_origin(pixel)
	var to := from+project_ray_normal(pixel)*max_dist
	var query := PhysicsRayQueryParameters3D.create(from,to,3)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.get("position",to)
