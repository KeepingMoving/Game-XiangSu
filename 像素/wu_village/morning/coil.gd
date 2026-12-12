extends Node3D

signal arrived(notch: int)
signal obstructed
const Shop = preload("workshop.gd")
const Kit = preload("props.gd")
const Settings = preload("coil_settings.gd")
@export var settings: Settings = preload("coil_settings.tres")
var gate = preload("coil_rules.gd").new()
var track := Curve3D.new()
var weight := Node3D.new()
var roll: Node3D
var wheel := Node3D.new()
var wedge: Node3D
var roller: StaticBody3D
var stage := 0
var moving := false
var progress := 0.0
var fallen := false
var parked := false
var _water := 0.0
var _blocked := false
var _drop := 0.0
var _from := Vector3.ZERO
var _last := Vector3.ZERO

func _ready() -> void:
	gate.limits = settings
	add_child(weight)
	roll = Shop.steel(weight,"cb802b")
	roller = Kit.obstacle(weight,Vector3.ZERO,Vector3(0.82,1.25,1.16),["reach","align","wedge"])
	track.add_point(settings.start,Vector3.ZERO,Vector3(-0.18,0,-4.5))
	track.add_point(settings.finish,Vector3(4.05,0,0.4))
	Shop.rail(self,track,settings.finish)
	Shop.scale_and_cart(self)
	add_child(wheel)
	wheel.position = settings.wheel
	wheel.rotation.y = -2.17
	Shop.winch(wheel)
	var kit := Kit.new()
	for i in 4:
		kit.block(Vector3(0,0.055+i*0.09,i*0.047),Vector3(0.7,0.096,0.44-i*0.09),"c95c28")
	wedge = kit.build(self,"Chock")
	wedge.position = settings.finish+Vector3(-0.68,0,-0.08)
	wedge.rotation.y = -1.73

func _point(t: float) -> Vector3:
	return track.sample_baked(clampf(t,0,1)*track.get_baked_length()) + Vector3.UP*0.79

func _place(t: float) -> void:
	weight.position = _point(t)
	var direction := _point(t+0.01) - _point(t-0.01)
	weight.rotation.y = atan2(-direction.x,-direction.z)
	roll.rotation.x = -t*track.get_baked_length()/0.675

func carry(pos: Vector3, yaw: float) -> void:
	if not fallen:
		weight.position = pos
		weight.rotation.y = yaw

func restore(s: Dictionary) -> void:
	fallen = s.fallen
	parked = s.parked
	stage = s.notch
	_drop = 0
	roller.collision_layer = 1 if fallen else 0
	wedge.visible = parked
	reset_motion()
	_water = 0.0
	wheel.get_node("Water").hide()

func drop() -> void:
	fallen = true
	_from = weight.position
	_drop = 0.5

func reset_motion() -> void:
	moving = false
	_blocked = false
	progress = 0.0
	gate.reset()
	if fallen:
		_place(stage/3.0)
	_last = weight.position

func is_obstructed() -> bool:
	return moving and _blocked

func turn(left: bool) -> bool:
	if moving or stage >= 3 or _water > 0 or _drop > 0 or not fallen:
		return false
	if left:
		moving = true
		progress = 0
	else:
		_water = 1.05
	return true

func update_motion(delta: float, player: Vector3) -> void:
	if _drop > 0:
		_drop = maxf(0.0,_drop - delta)
		var t := 1-_drop/0.5
		weight.position = _from.lerp(_point(0),t) + Vector3.UP*sin(PI*t)*0.88
		roll.rotation.x = -t*6.28
		if _drop == 0:
			_place(0)
			roller.collision_layer = 1
	if _water > 0:
		_water = maxf(0,_water-delta)
		wheel.get_node("Right").rotation.x = -_water*TAU
		wheel.get_node("Pump").position.x = sin(_water*47)*0.04
		wheel.get_node("Water").visible = _water > 0
		wheel.get_node("Water").position.y = fmod(_water,0.12)
	if moving:
		var t := minf(1,progress + delta/settings.turn_seconds)
		var fraction := (stage+smoothstep(0,1,t))/3.0
		var near := _point(fraction) - player
		if Vector2(near.x,near.z).length() < 1.03:
			if not _blocked:
				obstructed.emit()
			_blocked = true
			return
		_blocked = false
		progress = t
		_place(fraction)
		wheel.get_node("Left").rotation.x = t * TAU
		if progress >= 1:
			moving = false
			stage += 1
			arrived.emit(stage)
	if stage == 3 and not parked:
		var v := _last.distance_to(weight.position)/delta
		var dist := weight.position-settings.finish
		gate.sample(Vector2(dist.x,dist.z).length(),v,v/0.675,delta)
	_last = weight.position

func points(aligned: bool) -> Dictionary:
	var out := {"freight":Vector3(13.8,1.23,14.4)}
	if not fallen:
		out.reach = weight.position
	elif not parked and _drop == 0:
		out.reset = wheel.to_global(Vector3(0,1.43,0.25))
		if stage == 3:
			out.wedge = wedge.position + Vector3.UP*0.49
		elif not aligned:
			out.align = weight.position
		else:
			out.left = wheel.to_global(Vector3(-1.01,1,0))
			out.right = wheel.to_global(Vector3(1.01,1,0))
	return out
