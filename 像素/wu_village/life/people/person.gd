extends Node3D
## Articulated traveller and neighbours. Local -Z faces forward. The caller owns travel,
## time, inventory and collisions. Only the visual rig and its props move here.

const ReadingBench := preload("reading_corner.gd")
const Gear := preload("equipment.gd")
# Page order is also the save-game identity. Never sort this by appearance or name.
const MODELS := [
	preload("models/00_visitor.glb"),
	preload("models/01_youfu.glb"),
	preload("models/02_jianguo.glb"),
	preload("models/03_guilan.glb"),
	preload("models/04_xiumei.glb"),
	preload("models/05_chuncheng.glb"),
	preload("models/06_manman.glb"),
	preload("models/07_xiaoman.glb"),
	preload("models/08_chuansheng.glb"),
	preload("models/09_dachuan.glb"),
	preload("models/10_shuangxi.glb"),
	preload("models/11_lanzhou.glb"),
	preload("models/12_ouhua.glb"),
	preload("models/13_shitou.glb"),
	preload("models/14_qingzhi.glb"),
	preload("models/15_xiangshang.glb"),
	preload("models/16_xiaodeng.glb"),
	preload("models/17_wangyue.glb"),
	preload("models/18_youyu.glb"),
	preload("models/19_qing.glb"),
	preload("models/20_xiang.glb"),
	preload("models/21_changshun.glb"),
]
const SEATED := ["sit", "tea", "rest", "fish", "read"]
const BOTH_HANDS := ["serve", "wash", "hold", "carry", "sweep"]

var _index := 0
var _model: Node3D
var _rig: Node3D
var _chest: Node3D
var _head: Node3D
var _eyes: Node3D
var _mouth: Node3D
var _bag: Node3D
var _gear: Gear
var _corner: ReadingBench
var _bench: Node3D
var _serve: Node3D
var _arms: Array[Node3D] = []
var _elbows: Array[Node3D] = []
var _hands: Array[Node3D] = []
var _thighs: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _feet: Array[Node3D] = []
var _stature := 1.0
var _clock := 0.0
var _stride := 0.0
var _action := ""
var _duration := 0.0


func setup(index: int) -> void:
	if index < 0 or index >= MODELS.size():
		push_error("Life person index outside 0–21: %d" % index)
		return
	_setup_model(index,MODELS[index])


func visiting(costume: PackedScene) -> void:
	_setup_model(0,costume)


func _setup_model(index: int,costume: PackedScene) -> void:
	if _model:
		_model.free()
		_arms.clear()
		_elbows.clear()
		_hands.clear()
		_thighs.clear()
		_knees.clear()
		_feet.clear()
	else:
		_gear = Gear.new()
		_gear.name = "Tools"
		add_child(_gear)
		_serve = Marker3D.new()
		_serve.name = "Serve"
		add_child(_serve)
	_index = index
	_model = costume.instantiate()
	add_child(_model)
	_rig = _model.get_node("Rig")
	_stature = _rig.scale.y
	_chest = _rig.get_node("Chest")
	_head = _chest.get_node("Head")
	_eyes = _head.get_node("Eyes")
	_mouth = _head.get_node("Mouth")
	_bag = _chest.get_node_or_null("Satchel")
	for suffix: String in ["L", "R"]:
		var arm := _chest.get_node("UpperArm" + suffix) as Node3D
		var elbow := arm.get_node("Elbow" + suffix) as Node3D
		_arms.append(arm)
		_elbows.append(elbow)
		_hands.append(elbow.get_node("Hand" + suffix))
		var thigh := _rig.get_node("Thigh" + suffix) as Node3D
		var knee := thigh.get_node("Knee" + suffix) as Node3D
		_thighs.append(thigh)
		_knees.append(knee)
		_feet.append(knee.get_node("Foot" + suffix))
	_clock = index * 0.71
	_stride = 0.0
	_action = ""
	pose("idle", 0.0, 0.0)


static func empty_seat() -> Node3D:
	return ReadingBench.new(true)


func _reading() -> ReadingBench:
	if not _corner:
		_corner = ReadingBench.new()
		_corner.visible = _action == "read"
		add_child(_corner)
	return _corner


## The returned 3D nodes follow the pose. The caller can attach visitors to "nest".
func socket(key: String) -> Node3D:
	match key:
		"head": return _head
		"hand_l": return _hands[0]
		"hand_r": return _hands[1]
		"rod_tip": return _gear.tip()
		"serve": return _serve
		"seat":
			if _bench and _bench.visible:
				return _bench
			return _reading().socket("seat")
		"coil", "nest", "rim", "paper", "curtain":
			return _reading().socket(key)
	return null


func set_reading(roll_m: float, page: float, foot: float) -> void:
	_reading().set_reading(roll_m, page, foot)


func set_curtain(pull: float) -> void:
	_reading().set_curtain(pull)


func _switch(action: String) -> void:
	_action = action
	_duration = 0.0
	_gear.select(_index, action)
	if action == "read":
		_reading().show()
	elif _corner:
		_corner.hide()
	var on_bench := action in SEATED and action != "read"
	if on_bench and not _bench:
		_bench = ReadingBench.stool()
		add_child(_bench)
	if _bench:
		_bench.visible = on_bench


func show_stool(needed: bool) -> void:
	if _bench: _bench.visible=needed and _action in SEATED and _action!="read"


func hold_bars(left: Vector3,right: Vector3) -> void:
	_chest.rotation.x=-0.19
	_reach(0,to_local(left)/_stature)
	_reach(1,to_local(right)/_stature)


func pose(action: String, velocity: float, delta: float) -> void:
	if not _rig:
		return
	if _action != action:
		_switch(action)
	_clock += delta
	_duration += delta
	var beat := sin(_clock * 3.35)
	var seated := action in SEATED
	var pace := 0.0 if seated else clampf(absf(velocity) / 3.15, 0.0, 1.25)
	if pace > 0.0:
		_stride = fmod(_stride + delta * (5.45 + 4.8 * pace), TAU)
	var swing := sin(_stride) * pace
	var hips := 0.4 / _stature + 0.09 if seated else 0.73 - 0.075 * swing * swing
	_chest.position = Vector3(0.024 * swing, hips + beat * 0.006, 0)
	_chest.rotation = Vector3(-0.08 * pace, 0.11 * swing, -0.038 * swing)
	_head.rotation = Vector3(0.025 * beat, -0.10 * swing + 0.07 * sin(_clock * 1.3), 0)
	_eyes.scale.y = 0.13 if fmod(_clock, 3.8) > 3.67 else 1.0
	_mouth.scale.y = 1.0
	if _bag:
		_bag.rotation = Vector3(-absf(swing) * 0.15, 0, -0.06 + 0.13 * swing)
	for i in 2:
		var side := i * 2.0 - 1.0
		_leg(i, side, hips, swing, pace, seated)
		_arms[i].rotation = Vector3(-0.68 * swing * side + 0.028 * beat, 0, 0.087 * side)
		_elbows[i].rotation = Vector3(0.10 + 0.37 * pace, 0, 0)
		_hands[i].rotation = Vector3.ZERO
	_gesture(action, beat)
	var left := _hand(0)
	var right := _hand(1)
	_gear.place(action, left, right, beat)
	_serve.position = (left + right) * 0.5 if action in BOTH_HANDS else right


## Use the imported knee and ankle offsets. Solve the hip and knee in the walking plane.
func _leg(i: int, side: float, hips: float, swing: float, pace: float, seated: bool) -> void:
	var reach := 0.28 * swing * side
	var lift := maxf(cos(_stride) * side, 0.0) * 0.13 * pace
	var yaw := 0.0
	var toe := -lift * 0.9
	if seated:
		reach = 0.37
		yaw = -side * 0.23
		if i == 1 and _action == "read":
			lift = 0.47 * _corner.foot
			reach -= 0.077 * _corner.foot
			yaw -= 0.07 * _corner.foot
			toe = 0.86 * _corner.foot
	var segment := -_knees[i].position.y
	var drop := hips - 0.12 - lift
	var bend := acos(clampf(Vector2(reach, drop).length() / (segment * 2.0), 0.0, 1.0))
	var slope := atan2(reach, drop)
	_thighs[i].position.y = hips
	_thighs[i].rotation = Vector3(slope + bend, yaw, 0)
	_knees[i].rotation.x = -2.0 * bend
	_feet[i].rotation.x = bend - slope + toe


func _hand(i: int) -> Vector3:
	var wrist := _elbows[i].transform * _hands[i].position
	return (_chest.transform * (_arms[i].transform * wrist)) * _stature


## Solve in rig space so no parent transforms or world positions change.
func _reach(i: int, target: Vector3, pole := Vector3(0, -1, 0.23)) -> void:
	var shoulder := _chest.transform * _arms[i].position
	var delta := target - shoulder
	var length := -_elbows[i].position.y
	var axis := delta.normalized()
	var half := minf(delta.length() * 0.5, length)
	var outward := pole + Vector3(i * 0.55 - 0.275, 0, 0)
	var bend := outward.slide(axis).normalized() * sqrt(maxf(0.0, length * length - half * half))
	var upper := Basis(Quaternion(Vector3.DOWN, (axis * half + bend).normalized()))
	var lower := Basis(Quaternion(Vector3.DOWN, (axis * half - bend).normalized()))
	_arms[i].basis = _chest.basis.inverse() * upper
	_elbows[i].basis = upper.inverse() * lower
	_hands[i].basis = lower.inverse()


func _gesture(action: String, beat: float) -> void:
	var pulse := cos(_clock * 3.35)
	var y := _chest.position.y
	match action:
		"read":
			_chest.rotation.x = 0.045
			_head.rotation = Vector3(-0.16 + beat * 0.024, -0.30 + 0.06 * pulse, -0.07)
			var centre := _corner.socket("coil").position
			_reach(0, (centre + Vector3.DOWN * 1.26) / _stature, Vector3.LEFT)
			_reach(1, Vector3(0.67, 0.87, -0.38) / _stature)
		"point":
			_head.rotation.x=0.28
			_reach(1,Vector3(0.23,y+0.84,-0.51),Vector3(0.2,-0.42,0))
		"shelter":
			_chest.rotation.x = -0.21
			_head.rotation = Vector3(-0.22,-0.15,0.06*beat)
			_reach(1,Vector3(0.05,y+0.91,-0.24),Vector3.RIGHT)
			_reach(0,Vector3(-0.06,y+0.38,-0.29))
		"wave":
			_head.rotation.z = -0.09
			_reach(1, Vector3(0.45 + 0.10*sin(_clock*8), y + 0.82, -0.16), Vector3.RIGHT)
		"talk":
			_head.rotation.x = 0.09 * sin(_clock * 6.5)
			_mouth.scale.y = 1.7 + 0.74 * sin(_clock * 19)
			_reach(1, Vector3(0.32 + 0.09 * pulse, y + 0.24 + 0.14 * beat, -0.37))
		"sit", "rest":
			_chest.rotation.x = -0.11 if action == "sit" else 0.12
			if action == "rest":
				_eyes.scale.y = 0.13
				_head.rotation = Vector3(-0.28 + beat * 0.06, 0.1, -0.17)
			_reach(0, Vector3(-0.19, y + 0.12, -0.31))
			_reach(1, Vector3(0.19, y + 0.12, -0.31))
		"fish":
			_head.rotation.y = -0.17
			_reach(0, Vector3(-0.19, y + 0.12, -0.31))
			_reach(1, Vector3(0.27, y + 0.22 + 0.06 * beat, -0.44))
		"tea":
			var sip := smoothstep(-0.25, 0.85, beat)
			_head.rotation.x = -0.05 + sip * 0.12
			_reach(0, Vector3(-0.19, y + 0.12, -0.31))
			_reach(1, Vector3(0.35 - 0.34 * sip, y + 0.23 + 0.30 * sip, -0.37 + 0.23 * sip))
		"serve", "carry", "wash", "hold":
			var spread := 0.16 if action == "hold" else 0.236
			var high := y + (0.36 if action == "hold" else 0.24)
			if action == "wash":
				high += 0.13 * beat
				_chest.rotation.x = -0.15
			var reach := 0.42 + (0.105 * pulse if action == "wash" else 0.0)
			_reach(0, Vector3(-spread, high, -reach))
			_reach(1, Vector3(spread, high, -reach))
		"throw":
			var follow := smoothstep(0.035, 0.26, _duration)
			_chest.rotation.y = -0.34 + 0.66 * follow
			_head.rotation.x = 0.16
			_reach(0, Vector3(-0.45, y + 0.17, -0.27 + 0.55 * follow))
			_reach(1, Vector3(0.43, y + 0.76 - 0.16 * follow, 0.16 - 0.65 * follow), Vector3.RIGHT)
		"cook":
			_chest.rotation.x = -0.10
			_head.rotation.x = -0.25
			_reach(0, Vector3(-0.25, y + 0.25, -0.36))
			_reach(1, Vector3(0.22 + 0.12 * beat, y + 0.40, -0.39 + 0.09 * pulse))
		"sweep":
			var x := 0.135 + 0.225 * beat
			_chest.rotation = Vector3(-0.23, -0.30 * beat, 0)
			_head.rotation.x = -0.26
			_reach(1, Vector3(x, 0.925 / _stature, -0.39))
			_reach(0, Vector3(x, 1.24 / _stature, -0.39))
		"trade":
			_reach(1, Vector3(0.18, y + 0.48 + beat * 0.04, -0.48))
		"play":
			if _index == 18:
				_reach(0, Vector3(-0.23, y + 0.24, -0.39))
				_reach(1, Vector3(0.23, y + 0.24, -0.39))
			else:
				_head.rotation.x = 0.32 if _index in [1, 7, 19] else 0.03
				_reach(1, Vector3(0.34, y + 0.44 + 0.12 * beat, -0.42))
		"repair", "write":
			var high := 0.55 if action == "write" else 0.16
			_chest.rotation.x = 0.0 if action == "write" else -0.23
			_reach(1, Vector3(0.29 + pulse * 0.09, y + high + 0.13 * beat, -0.48))
		"water":
			_chest.rotation.x = -0.12
			_reach(1, Vector3(0.33, y + 0.18 + 0.07 * beat, -0.35))
