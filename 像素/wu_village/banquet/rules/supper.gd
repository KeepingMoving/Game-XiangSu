extends RefCounted
## No scene or input dependencies. A prediction runs the same 120 Hz steps on
## a separate segment. Only a real descending crossing publishes a score.
const Settings := preload("throw_settings.gd")
const STEP := 1.0/120.0
# Positions are in the existing Old Village world, never translated to a yard.
# POND is only a test fallback. Live play uses water_check from the terrain.
const POND := Rect2(-24.2,44.55,2,2)
const LIFT := Vector3(6,0,4)
const UNCLE := Vector3(-30,0,42)
const GUEST := Vector3(-27.24,4.54,31.98)
const BELOW_EAVES := Vector3(-26.25,0,32)
const COOK := Vector3(25,0,-16.5)
const CAT := Vector3(32,0,10)
const LEAF_RADIUS := 1.48
const BASE := [2,3,4]
const LOW_SPOTS := [Vector3(23,1.42,-12),Vector3(22.1,1.42,-12.9),Vector3(24,1.42,-11.1),Vector3(23.6,1.42,-13)]
const LEAF_SPOTS := [Vector3(-23,0,33),Vector3(-23.3,0,32.6),Vector3(-23.4,0,33.2),Vector3(-23.7,0,33)]
const EAVES := [30.4,29.85,30.95,30.4]

class Segment:
	var pos: Vector3
	var velocity: Vector3
	var bounced := false
	var ended := false
	var hit := -1

var water_check: Callable
var settings: Settings
var mode := "ready"
var ball := Vector3.ZERO
var leaf := Vector3.ZERO
var bowls: Array[Vector3] = [Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
var served: Array[bool] = [false,false,false]
var methods: Array[String] = ["","",""]
var bonuses := {}
var points := 0
var earned := 0
var throws := 0
var pot := 1
var wide := false
var pause_left := 0.0
var complete := false
var cat_used := false
var bounced := false
var last_path := PackedVector3Array()
var _path := PackedVector3Array()
var _segment: Segment
var _phase := 0.0
var _remainder := 0.0
var _by_steel := false
var _before_cat := false


func _init(config: Settings = null) -> void:
	settings = config if config else Settings.new()
	_place()


func _place() -> void:
	var variant := (pot-1) % LOW_SPOTS.size()
	leaf = LEAF_SPOTS[variant]
	bowls[0] = LOW_SPOTS[variant]
	bowls[1] = Vector3(-28,4.93,EAVES[variant])
	_phase = fmod((pot-1)*2.40,TAU)
	bowls[2] = _whale(_phase)
	pause_left = 0.0


func _whale(phase: float) -> Vector3:
	return Vector3(2.5 + sin(phase)*2.4,5.55,-0.5)


func hold_whale() -> void:
	pause_left = settings.wait_seconds


func radius(index: int) -> float:
	return settings.mouth_radius[index] + (settings.extra_radius if wide else 0.0)


func buy_ring() -> bool:
	if wide or points < 2: return false
	wide = true
	points -= 2
	return true


func next_pot() -> bool:
	if not complete: return false
	recall()
	served.fill(false)
	methods.fill("")
	bonuses.clear()
	earned = 0
	throws = 0
	pot += 1
	complete = false
	last_path.clear()
	_place()
	return true


func move_leaf(at: Vector3) -> bool:
	if mode != "ready" or not at.is_finite() or maxf(absf(at.x),absf(at.z)) > 112.0:
		return false
	leaf = Vector3(at.x,0,at.z)
	return true


func origin(player: Vector3, lifted: bool) -> Vector3:
	if mode == "cat": return ball
	return Vector3(player.x,settings.hand + (settings.lift_height if lifted else 0.0),player.z)


func aim_height(lifted: bool) -> float:
	return bowls[1].y if lifted or mode == "cat" else bowls[0].y


func _start(player: Vector3, aim: Vector3, lifted: bool) -> Segment:
	var shot := Segment.new()
	shot.pos = origin(player,lifted)
	var high := mode == "cat" or lifted
	var t := settings.high_time if high else settings.low_time
	var reach := settings.high_range if high else settings.low_range
	var plane := aim_height(lifted)
	if high and (is_equal_approx(aim.y,bowls[0].y) or is_equal_approx(aim.y,bowls[2].y)):
		plane = aim.y
	var distance := aim - shot.pos
	distance.y = 0
	shot.velocity = distance.limit_length(reach) / t
	shot.velocity.y = (plane-shot.pos.y)/t + settings.gravity*t*0.5
	if mode == "cat":
		# At the start/end of the arc the cat hasn't gained enough lift.
		# The broad middle is the useful window. No target snapping.
		var rise := smoothstep(settings.hand,settings.hand+0.94,shot.pos.y)
		var cap := lerpf(6.2,settings.cat_max_rise_speed,rise)
		shot.velocity.y = minf(shot.velocity.y,cap)
	return shot


static func _flat_sq(a: Vector3, b: Vector3) -> float:
	var dx := a.x-b.x
	var dz := a.z-b.z
	return dx*dx + dz*dz


func _advance(shot: Segment, old_whale: Vector3, new_whale: Vector3) -> void:
	var previous := shot.pos
	shot.pos += shot.velocity*STEP
	shot.pos.y -= settings.gravity*STEP*STEP*0.5
	shot.velocity.y -= settings.gravity*STEP
	if shot.pos.y >= previous.y: return
	for i in 3:
		if served[i]: continue
		var h := bowls[i].y
		if previous.y <= h or shot.pos.y > h: continue
		var fraction := (previous.y-h)/(previous.y-shot.pos.y)
		var contact := previous.lerp(shot.pos,fraction)
		var bowl: Vector3 = bowls[i] if i != 2 else old_whale.lerp(new_whale,fraction)
		if _flat_sq(contact,bowl) <= radius(i)**2:
			shot.hit = i
			shot.pos = contact
			shot.ended = true
			return
	if shot.pos.y > 0: return
	shot.pos = previous.lerp(shot.pos,previous.y/(previous.y-shot.pos.y))
	shot.pos.y = 0
	if not shot.bounced and _flat_sq(shot.pos,leaf) <= LEAF_RADIUS**2:
		shot.bounced = true
		shot.velocity *= settings.retained
		shot.velocity.y = settings.bounce_speed
	else:
		shot.ended = true


func _water(pos: Vector3) -> bool:
	if water_check.is_valid(): return water_check.call(pos)
	return POND.has_point(Vector2(pos.x,pos.z))


func preview(player: Vector3, aim: Vector3, lifted: bool) -> Dictionary:
	var result := {"path":PackedVector3Array(),"bounce":-1,"hit":-1,"water":false}
	if not _allowed(player,aim): return result
	var shot := _start(player,aim,lifted)
	var path := PackedVector3Array([shot.pos])
	var whale := bowls[2]
	for i in 600:
		var future := _whale(_phase + maxf(0.0,(i+1)*STEP-pause_left)*settings.whale_rate)
		_advance(shot,whale,future)
		whale = future
		path.append(shot.pos)
		if shot.bounced and result.bounce < 0:
			result.bounce = path.size()-1
		if shot.ended:
			result.hit = shot.hit
			result.water = shot.hit < 0 and _water(shot.pos)
			break
	result.path = path
	return result


func _allowed(player: Vector3, aim: Vector3) -> bool:
	return not complete and mode != "flying" and aim.is_finite() and player.is_finite()


func launch(player: Vector3, aim: Vector3, lifted: bool) -> bool:
	if not _allowed(player,aim): return false
	if mode == "ready":
		throws += 1
		_by_steel = lifted
		_before_cat = false
		cat_used = false
		# last_path owns the previous stroke until another one lands.
		_path = PackedVector3Array()
	_segment = _start(player,aim,lifted)
	ball = _segment.pos
	if not cat_used: _path.append(ball)
	bounced = false
	mode = "flying"
	return true


func catch_cat() -> bool:
	if mode != "flying" or cat_used: return false
	cat_used = true
	_before_cat = bounced
	mode = "cat"
	return true


func recall() -> void:
	cat_used = false
	bounced = false
	_by_steel = false
	_before_cat = false
	mode = "ready"
	_segment = null
	_path = PackedVector3Array()
	_remainder = 0.0


func tick(delta: float) -> Dictionary:
	var event := {}
	if not is_finite(delta) or delta <= 0: return event
	_remainder += delta
	while _remainder + 1e-10 >= STEP:
		_remainder -= STEP
		var old := bowls[2]
		_phase += maxf(0.0,STEP-pause_left)*settings.whale_rate
		pause_left = maxf(0,pause_left-STEP)
		bowls[2] = _whale(_phase)
		if mode != "flying": continue
		_advance(_segment,old,bowls[2])
		ball = _segment.pos
		_path.append(ball)
		if _segment.bounced and not bounced:
			bounced = true
			event = {"type":"bounce","index":-1,"where":ball,"gain":0}
		if _segment.ended:
			event = _settle(_segment.hit)
	return event


func _bonus(label: String, amount: int) -> void:
	if bonuses.has(label): return
	bonuses[label] = amount
	earned += amount


func _settle(index: int) -> Dictionary:
	last_path = _path
	mode = "ready"
	var old := earned
	var kind := "miss"
	if index >= 0:
		kind = "serve"
		served[index] = true
		earned += BASE[index]
		var tags := PackedStringArray()
		if _by_steel: tags.append("钢卷")
		if _before_cat or bounced: tags.append("笑弹")
		if cat_used: tags.append("猫接")
		methods[index] = "直抛" if tags.is_empty() else "＋".join(tags)
		if _before_cat: _bonus("先弹再接",1)
		if not served.has(false):
			complete = true
			if methods[0] != methods[1] and methods[0] != methods[2] and methods[1] != methods[2]:
				_bonus("三种手法",2)
			if throws == 3: _bonus("三投全中",1)
	elif _water(ball):
		kind = "pond"
		hold_whale()
		_bonus("投塘",1)
	cat_used = false
	var gain := earned-old
	points += gain
	return {"type":kind,"index":index,"where":ball,"gain":gain}
