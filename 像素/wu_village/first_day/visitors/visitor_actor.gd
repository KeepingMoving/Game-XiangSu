extends Node3D
## Each walker advances only along the authored pedestrian strip.

@export var pace := 1.0
@export var rest_seconds := 3.0
@export var gait_frequency := 6.0
@export var starting_yaw := 0.0
@onready var figure: Node3D = $Figure
@onready var head: Node3D = $Figure/Head
@onready var left_foot: Node3D = $Figure/LeftFoot
@onready var right_foot: Node3D = $Figure/RightFoot
@onready var tail := get_node_or_null("Figure/Tail") as Node3D
@onready var camera_rig := get_node_or_null("Figure/CameraRig") as Node3D
@onready var left_arm := get_node_or_null("Figure/LeftArm") as Node3D
@onready var right_arm := get_node_or_null("Figure/RightArm") as Node3D
@onready var bubble: Label3D = $Bubble

var _route := PackedVector3Array()
var _index := 0
var _rest := 0.0
var _reverse := false
var _phase := 0.0
var _talk_time := 0.0
var _hold := 0.0


func _ready() -> void:
	figure.rotation.y = starting_yaw
	bubble.visible = false


func set_route(stops: PackedVector3Array) -> void:
	assert(stops.size() > 1)
	_route = stops
	_index = 0
	_reverse = false


func speak(line: String, seconds: float = 3.0) -> void:
	bubble.text = line
	bubble.visible = true
	_talk_time = seconds


func listen(to: Vector3) -> void:
	_hold = 2.8
	face(to,1.0)


func face(world_point: Vector3, weight: float) -> void:
	var offset := to_local(world_point)
	if Vector2(offset.x,offset.z).length_squared() > 0.001:
		figure.rotation.y = lerp_angle(figure.rotation.y, atan2(-offset.x,-offset.z), weight)


func tick(delta: float) -> void:
	_talk_time = maxf(0,_talk_time-delta)
	bubble.visible = _talk_time > 0
	_hold = maxf(0,_hold-delta)
	_rest = maxf(0,_rest-delta)
	var walking := false
	if _hold <= 0 and _rest <= 0 and not _route.is_empty():
		var destination := _route[_index]
		if position.distance_squared_to(destination) < 0.02:
			if _index == _route.size()-1:
				_reverse = true
			elif _index == 0:
				_reverse = false
			_index += -1 if _reverse else 1
			_rest = rest_seconds
		else:
			face(get_parent_node_3d().to_global(destination),minf(1.0,delta*8.0))
			position = position.move_toward(destination,pace*delta)
			walking = true
	_phase = fmod(_phase + delta*(gait_frequency if walking else 2.1),TAU)
	var step := sin(_phase)
	var weight := minf(1.0,delta*11)
	left_foot.rotation.x = lerpf(left_foot.rotation.x,step*0.53 if walking else 0.0,weight)
	right_foot.rotation.x = lerpf(right_foot.rotation.x,-step*0.53 if walking else 0.0,weight)
	figure.position.y = absf(step)*(0.057 if walking else 0.008)
	head.rotation.z = sin(_phase)*(0.044 if walking else 0.030)
	head.rotation.x = cos(_phase)*(0.04 if walking else (0.10 if _talk_time > 0 else 0.023))
	if tail:
		tail.rotation.z = step*0.21
		tail.rotation.x = 0.14*cos(_phase)
	if camera_rig:
		var framing := not walking and _rest > 1.0 and _hold <= 0.0
		camera_rig.position.y = move_toward(camera_rig.position.y,1.02 if framing else 0.55,delta*0.92)
		camera_rig.position.z = -0.19 - (camera_rig.position.y-0.55)*0.48
		var lift := inverse_lerp(0.55,1.02,camera_rig.position.y)
		left_arm.rotation = Vector3(0.52+lift*1.69,0.32,0.20)
		right_arm.rotation = Vector3(0.52+lift*1.69,-0.32,-0.20)
