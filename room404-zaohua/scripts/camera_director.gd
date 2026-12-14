extends Camera3D
const VIEWS := {
	"room":[Vector3(2.62,2.33,2.48),Vector3(-.49,1.1,-1.85)],
	"landlady":[Vector3(-.25,1.81,.32),Vector3(.058,1.77,3.22)],
	"promise":[Vector3(-.48,2.14,1.72),Vector3(.02,2.27,3.21)],
	"shoes":[Vector3(1.496,.87,2.14),Vector3(1.87,.141,3.371)],
	"door":[Vector3(1.32,1.5,1.25),Vector3(-.12,1.36,3.88)],
	"tv":[Vector3(.73,1.51,-.74),Vector3(.21,1.53,-3.29)],
	"breaker":[Vector3(2.21,1.59,1.6),Vector3(3.89,1.42,2.3)],
	"ads":[Vector3(-.46,.79,1.88),Vector3(.0,.24,3.18)],
	"supper":[Vector3(.547,1.72,1.32),Vector3(-.13,.943,-.368)],
	"desk":[Vector3(1.92,1.481,.417),Vector3(3.52,.92,1.06)],
	"bed":[Vector3(-.95,1.53,1.42),Vector3(-3.1,.64,-.61)]
}
var _base: Transform3D
var _time: float = 0
var _last: String = ""

func frame(s: Dictionary, player_camera: Camera3D, spots: Dictionary, dt: float) -> void:
	_time += dt
	if _last!=s.panel:
		_base = global_transform if current else player_camera.global_transform
		_last = s.panel
	if s.panel in ["play","boss","peek"] and not s.hiding:
		if not player_camera.current: player_camera.make_current()
		return
	if not current: make_current()
	if s.panel in ["menu","win","fail"]:
		projection = PROJECTION_ORTHOGONAL
		var aspect: float = get_viewport().get_visible_rect().size.aspect()
		var angle: float = .71+deg_to_rad(4.)*sin(_time*.29)
		var side := Vector3(cos(angle),0,-sin(angle))
		var middle := Vector3(0,1.12,0)
		size = 12.45*maxf(1.,1.76/aspect)
		if s.panel=="win": size *= lerpf(.54,1.,smoothstep(0.,3.,s.elapsed))
		middle -= side*size*aspect*(.151 if s.panel!="win" else .166)
		position = middle+Vector3(sin(angle),.79,cos(angle))*15.
		look_at(middle)
		return
	projection = PROJECTION_PERSPECTIVE
	fov = 65
	if s.hiding:
		position = Vector3(-2.68,1.55,2.67)
		look_at(Vector3(.25,1.32,2.34))
	elif s.panel=="intro":
		var view: Array = VIEWS.get(s.intro_shot,VIEWS.room)
		var t:float=smoothstep(.0,1.,s.intro_t)
		var target:Vector3=view[1]
		var base:Vector3=view[0]
		var dx:=base.direction_to(target).cross(Vector3.UP)
		var move:=.102 if s.intro_shot not in ["shoes","supper"] else .179
		position=base.lerp(target,t*move)+dx*(t-.5)*(.15 if s.intro_shot=="promise" else .34)
		fov=60.-t*3.
		if s.intro_shot=="shoes":
			position+=dx*(t-.5)*.68
			target+=dx*(t-.5)*.17
		elif s.intro_shot=="supper":
			var shift:=smoothstep(.25,.86,s.intro_t)
			target=target.lerp(Vector3(.92,1.14,-3.47),shift)
			position=position.lerp(Vector3(1.34,1.581,-1.94),shift)
		look_at(target)
	elif s.panel in ["sleep","morning"]:
		var t: float = smoothstep(0.,.7,s.elapsed) if s.panel=="sleep" else 1.-smoothstep(.24,2.,s.elapsed)
		var up := Basis(Vector3.RIGHT,1.47)
		transform = _base.interpolate_with(Transform3D(up,Vector3(-3.2,.85,-1.1)),t) if s.panel=="sleep" else player_camera.global_transform.interpolate_with(_base,t)
	elif s.panel=="death":
		var focus: Vector3 = spots.get(s.death_tag,Vector3(0,1.4,3.31))
		if s.death_tag=="boss": focus = s.boss.get("pos",focus)+Vector3.UP*1.86
		var away: Vector3 = (_base.origin-focus).normalized()
		if away.length()<.1 or absf(away.y)>.99: away = Vector3.FORWARD
		var close_up := Transform3D(Basis.looking_at(-away),focus+away*.89)
		transform = _base.interpolate_with(close_up,smoothstep(0.,.5,s.elapsed))
		fov = 64.-smoothstep(.4,1.45,s.elapsed)*22.
		rotate_object_local(Vector3.BACK,sin(s.elapsed*27.)*.027)
	elif s.panel=="escape":
		var end := Vector3(7.24,1.87,-.23)
		transform = _base.interpolate_with(Transform3D(Basis.looking_at(Vector3(7.8,1.46,-3.5)-end),end),smoothstep(0.,1.15,s.elapsed))
		fov = 72.-smoothstep(0.,2.5,s.elapsed)*12.
	elif s.panel=="betrayal":
		position = Vector3(.12,1.61,1.87)
		var aim := Vector3(.2,1.19,-3.35)
		if s.elapsed>3: aim = Vector3(3.81,1.35,-.4)
		if s.elapsed>6: aim = Vector3(.12,1.58,3.81)
		look_at(aim)
		rotate_object_local(Vector3.BACK,TAU*smoothstep(11.,13.7,s.elapsed)+sin(s.elapsed*25)*.019)
