extends CharacterBody3D

signal defeated(enemy_kind: String)
signal rage_started
signal feedback(message: String)

const Voxel := preload("res://remnant/actors/voxel.gd")
const Sound := preload("res://remnant/actors/sound.gd")
const Dart := preload("res://remnant/actors/bronze_dart.gd")
const VERDIGRIS := Color("#43685b")
const BRONZE := Color("#ae8251")
const GOLD := Color("#e4b86a")
const CHARCOAL := Color("#222e30")
const LINEN := Color("#b6aa87")
const LACQUER := Color("#814339")
const JADE := Color("#86f2cf")
const RUST := Color("#f17d52")

var kind := "puppet"
var target: CharacterBody3D
var hp := 36
var max_hp := 36
var is_alerted := false
var enraged := false

var _model := Node3D.new()
var _clock := 0.0
var _awake := true
var _awake_assigned := false
var _dark := false
var _dead := false
var _spawn := Vector3.ZERO
var _last_noise := Vector3.ZERO
var _search_left := 0.0
var _cooldown := 1.0
var _windup := 0.0
var _action := ""
var _strike_direction := Vector3.FORWARD
var _burst_left := 0.0
var _guard_open := 0.0
var _hint_delay := 0.0
var _steer_left := 0.0
var _steer := Vector3.ZERO
var _move_direction := Vector3.ZERO
var _flash := 0.0
var _phase_index := 0
var _telegraphs: Array[MeshInstance3D] = []
var _masks: Array[Node3D] = []
var _mask_shapes: Array[CollisionShape3D] = []
var _mask_hp: Array[int] = [24, 24, 24]
var _summoned: Array[CharacterBody3D] = []
var _summon_count := 0
var _step_parts: Array[Node3D] = []
var _eyes: Array[MeshInstance3D] = []
var _last_eye_color := Color.TRANSPARENT
var _body_height := 1.7
var _speed := 2.6
var _core: MeshInstance3D


func _ready() -> void:
	add_to_group("remnant_enemies")
	collision_layer = 4
	collision_mask = 1 | 2
	floor_snap_length = 0.38
	_spawn = global_position
	_clock = fposmod(global_position.x * 0.89 + global_position.z * 0.33, TAU)
	add_child(_model)
	var radius := 0.38
	match kind:
		"dog":
			hp = 28
			radius = 0.41
			_body_height = 0.92
			_speed = 4.6
			_make_dog()
		"guard":
			hp = 95
			radius = 0.59
			_body_height = 2.28
			_speed = 2.15
			_make_guard()
		"boss":
			hp = 255
			radius = 0.69
			_body_height = 2.85
			_speed = 2.4
			if not _awake_assigned:
				_awake = false
			_make_boss()
		_:
			_make_puppet()
	max_hp = hp
	var body := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = radius
	capsule.height = _body_height
	body.shape = capsule
	body.position.y = _body_height * 0.5
	add_child(body)
	_animate()


func set_awake(value: bool) -> void:
	_awake_assigned = true
	_awake = value
	if not value:
		is_alerted = false
		velocity = Vector3.ZERO


func set_dark(value: bool) -> void:
	_dark = value
	if value and kind == "puppet" and is_instance_valid(target):
		if global_position.distance_to(target.global_position) < 15.0:
			hear_noise(target.global_position, 16.0)


func hear_noise(pos: Vector3, strength: float) -> void:
	if not _awake or _dead:
		return
	var sensitivity := 1.25 if kind == "dog" else 0.74
	if kind == "boss" or global_position.distance_to(pos) > strength * sensitivity:
		return
	_last_noise = pos
	_search_left = 4.4 if kind == "dog" else 2.7
	if kind == "dog":
		is_alerted = true


func aim_point() -> Vector3:
	return global_position + Vector3.UP * (_body_height * 0.66)


func take_hit(amount: int) -> void:
	receive_strike(amount, aim_point(), "direct")


func receive_strike(amount: int, point: Vector3, source: String) -> void:
	if _dead or not _awake or amount <= 0:
		return
	var damage := amount
	is_alerted = true
	if is_instance_valid(target):
		_last_noise = target.global_position
		_search_left = 6.0
		var facing := (-global_basis.z).dot(_flat(_last_noise - global_position).normalized())
		if kind == "guard" and facing > 0.2 and _guard_open <= 0.0 and source != "direct":
			if source == "relic":
				_guard_open = 2.1
				feedback.emit("重甲卫 · 铜盾受热，背核暴露")
			else:
				damage = maxi(2, roundi(damage * 0.3))
				if _hint_delay <= 0.0:
					feedback.emit("盾面弹开攻击 · 横移绕背，或在冲锋后反击")
					_hint_delay = 3.0
	if kind == "boss" and not enraged and source != "direct":
		var mask_hit := false
		for i in _masks.size():
			if _mask_hp[i] > 0 and _masks[i].global_position.distance_to(point) < 0.65:
				_mask_hp[i] -= amount
				mask_hit = true
				damage = 7
				if _mask_hp[i] <= 0:
					_masks[i].hide()
					_mask_shapes[i].set_deferred("disabled", true)
					damage = 20
					feedback.emit("青铜面具破碎")
				break
		if not mask_hit and _mask_hp[0] > 0 and _guard_open <= 0.0:
			damage = maxi(4, roundi(amount * 0.5))
			if _hint_delay <= 0.0:
				feedback.emit("祭司护面 · 击碎环绕面具，或等待核心发亮")
				_hint_delay = 3.5
	hp = maxi(0, hp - damage)
	_flash = 0.18
	if hp == 0:
		_die()
	elif kind == "boss" and hp <= max_hp / 2 and not enraged:
		enraged = true
		_clear_telegraphs()
		_windup = 0.0
		_burst_left = 0.0
		_cooldown = 1.3
		for i in _masks.size():
			_masks[i].hide()
			_mask_shapes[i].set_deferred("disabled", true)
		rage_started.emit()
		feedback.emit("神树狂怒 · 远离点亮的树根")


func _physics_process(delta: float) -> void:
	if _dead or not _awake or not is_instance_valid(target) or not target.get("control_enabled") or int(target.get("hp")) <= 0:
		return
	_clock += delta
	_hint_delay = maxf(0.0, _hint_delay - delta)
	_cooldown = maxf(0.0, _cooldown - delta)
	_guard_open = maxf(0.0, _guard_open - delta)
	_flash = maxf(0.0, _flash - delta)
	_search_left = maxf(0.0, _search_left - delta)
	_steer_left = maxf(0.0, _steer_left - delta)
	_move_direction = Vector3.ZERO
	var offset := _flat(target.global_position - global_position)
	var distance := offset.length()
	var visible_target := distance < 23.0 and _has_sight()
	var illuminated := kind == "puppet" and _illuminated(visible_target, distance)
	if _windup > 0.0:
		_windup -= delta
		if _windup <= 0.0:
			_execute()
	elif _burst_left > 0.0:
		_burst_left -= delta
		_move_direction = _strike_direction * (9.0 if kind != "dog" else 7.4)
		if distance < 1.72:
			target.call("take_hit", 15 if kind != "dog" else 8)
			_burst_left = 0.0
	else:
		if kind == "boss":
			_boss_think(distance, visible_target)
		else:
			_hunt(distance, visible_target, illuminated)
	if _move_direction.length_squared() > 0.001 and _burst_left <= 0.0:
		_face(_move_direction, delta * (3.4 if kind == "guard" else 7.0))
	velocity.x = _move_direction.x
	velocity.z = _move_direction.z
	if not is_on_floor():
		velocity.y = maxf(-22.0, velocity.y - delta * 18.0)
	move_and_slide()
	_animate()


func _has_sight() -> bool:
	var end := target.global_position + Vector3.UP * 1.11
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(aim_point(), end, 1))
	return hit.is_empty()


func _illuminated(visible_target: bool, distance: float) -> bool:
	if not visible_target or distance > 15.0 or not target.get("lamp_on"):
		return false
	var view: Camera3D = target.get("camera")
	return view != null and (-view.global_basis.z).dot(view.global_position.direction_to(aim_point())) > 0.89


func _hunt(distance: float, visible_target: bool, illuminated: bool) -> void:
	var visual_range := 10.0
	if kind == "dog":
		visual_range = 4.4
	elif kind == "puppet":
		visual_range = 13.0 if _dark else 6.5
	if visible_target and (distance < visual_range or (is_alerted and distance < 15.5)):
		if not is_alerted and kind == "puppet":
			Sound.play(self, "scrape", -18.0)
		is_alerted = true
		_last_noise = target.global_position
		_search_left = 3.8
	if not is_alerted and _search_left <= 0.0:
		return
	if _search_left <= 0.0:
		is_alerted = false
		return
	if kind == "puppet" and illuminated:
		if distance > 1.45:
			return
	if visible_target and _cooldown <= 0.0:
		if kind == "guard" and distance < 7.8:
			_prepare("sweep" if distance < 2.25 else "rush", 0.84)
			return
		if kind == "dog" and distance < 3.1:
			_prepare("pounce", 0.39)
			return
		if kind == "puppet" and distance < 1.75:
			_prepare("claw", 0.48)
			return
	if global_position.distance_to(_last_noise) > 0.95:
		_move_direction = _steer_towards(_last_noise) * (_speed * (0.17 if illuminated else 1.0))


func _steer_towards(goal: Vector3) -> Vector3:
	var desired := _flat(goal - global_position).normalized()
	if desired.length_squared() < 0.01:
		return Vector3.ZERO
	var from := global_position + Vector3.UP * 0.48
	if _steer_left > 0.0:
		return _steer
	var space := get_world_3d().direct_space_state
	for angle in [0.0, 0.56, -0.56, 1.07, -1.07, 1.52, -1.52]:
		var direction := desired.rotated(Vector3.UP, angle)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + direction * 1.22, 1))
		if hit.is_empty():
			_steer = direction
			_steer_left = 0.22 if angle != 0.0 else 0.10
			return direction
	return Vector3.ZERO


func _boss_think(distance: float, visible_target: bool) -> void:
	if distance > 22.0 or not visible_target:
		return
	is_alerted = true
	var direction := _flat(target.global_position - global_position).normalized()
	_face(direction, 0.1)
	if _cooldown > 0.0:
		if distance > 8.8 and global_position.distance_to(_spawn) < 3.8:
			_move_direction = _steer_towards(target.global_position) * 1.1
		return
	if enraged:
		if _phase_index % 2 == 0 or distance >= 7.8:
			_prepare("root", 1.02)
		else:
			_prepare("rush", 0.82)
	else:
		if _phase_index % 3 == 2 and _mask_hp[2] > 0 and _summon_count < 2:
			_prepare("wake", 0.95)
		elif _mask_hp[1] > 0:
			_prepare("fan", 0.85)
		else:
			_prepare("root", 1.0)
	_phase_index += 1


func _prepare(action: String, duration: float) -> void:
	_action = action
	_windup = duration
	_strike_direction = _flat(target.global_position - global_position).normalized()
	if _strike_direction.length_squared() < 0.001:
		_strike_direction = -global_basis.z
	_face(_strike_direction, 1.0)
	_clear_telegraphs()
	var length := 1.9
	match action:
		"rush", "pounce":
			length = 6.6 if action == "rush" else 3.7
		"root", "fan":
			length = 12.0
		"wake":
			length = 2.6
	for i in (3 if action == "fan" else 1):
		var direction := _strike_direction.rotated(Vector3.UP, (i - 1) * 0.23 if action == "fan" else 0.0)
		var origin := global_position + Vector3.UP * 0.075
		var stripe := Voxel.beam(get_parent(), origin + direction * 0.42, origin + direction * length, 0.09 if action != "root" else 0.29, RUST)
		_telegraphs.append(stripe)
	if kind == "guard" or kind == "boss":
		Sound.play(self, "warning", -18.0)


func _execute() -> void:
	_clear_telegraphs()
	var offset := _flat(target.global_position - global_position)
	var facing := _strike_direction.dot(offset.normalized())
	var distance := offset.length()
	match _action:
		"sweep", "claw":
			if distance < (2.6 if _action == "sweep" else 1.95) and facing > 0.35 and _has_sight():
				target.call("take_hit", 13 if _action == "sweep" else 7)
			_guard_open = 1.55
		"rush", "pounce":
			_burst_left = 0.50 if _action == "rush" else 0.37
			_guard_open = 2.0
		"root":
			if distance < 12.4 and offset.dot(_strike_direction) > 0.0 and offset.cross(_strike_direction).length() < 0.95 and _has_sight():
				target.call("take_hit", 15)
			var origin := global_position + Vector3.UP * 0.24
			for i in 8:
				var pos := origin + _strike_direction * (0.85 + i * 1.42)
				var thorn := Voxel.box(get_parent(), get_parent_node_3d().to_local(pos), Vector3(0.26, 0.52 + 0.24 * (i % 3), 0.25), BRONZE)
				thorn.rotation.z = 0.25 if i % 2 == 0 else -0.28
				Voxel.expire(thorn, 0.48)
			_guard_open = 1.6
		"fan":
			for i in 5:
				var dart := Dart.new()
				dart.target = target
				var direction := (target.global_position + Vector3.UP * 1.16 - aim_point()).normalized()
				dart.direction = direction.rotated(Vector3.UP, (i - 2) * 0.155)
				dart.position = get_parent_node_3d().to_local(aim_point()) + dart.direction * 0.85
				get_parent().add_child(dart)
			_guard_open = 1.65
		"wake":
			_summon_puppet()
			_guard_open = 1.65
	_cooldown = 2.45 if kind == "boss" else (2.1 if kind == "guard" else 1.14)


func _summon_puppet() -> void:
	if _summon_count >= 2:
		return
	_summon_count += 1
	var puppet: CharacterBody3D = get_script().new()
	puppet.set("kind", "puppet")
	puppet.set("target", target)
	var spawn_point := _spawn + Vector3(1.9 if _summon_count == 1 else -1.9, 0.2, 0.6)
	puppet.position = get_parent_node_3d().to_local(spawn_point)
	get_parent().add_child(puppet)
	puppet.call("set_dark", true)
	_summoned.append(puppet)
	feedback.emit("唤醒面具 · 祭场人偶苏醒")


func _face(direction: Vector3, weight: float) -> void:
	rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), clampf(weight, 0.0, 1.0))


func _clear_telegraphs() -> void:
	for node in _telegraphs:
		if is_instance_valid(node):
			node.queue_free()
	_telegraphs.clear()


func _die() -> void:
	_dead = true
	_clear_telegraphs()
	for puppet in _summoned:
		if is_instance_valid(puppet):
			puppet.queue_free()
	for i in 6:
		var pos := global_position + Vector3(sin(i * 2.8) * 0.45, 0.18 + i * 0.14, cos(i * 2.8) * 0.46)
		var shard := Voxel.box(get_parent(), get_parent_node_3d().to_local(pos), Vector3(0.22, 0.26, 0.17), GOLD if i % 3 == 0 else VERDIGRIS)
		var tw := shard.create_tween()
		tw.tween_property(shard, "position", shard.position + Vector3(sin(i) * 0.5, -0.12, cos(i) * 0.5), 0.24)
		tw.tween_property(shard, "scale", Vector3.ONE * 0.01, 0.43)
		tw.tween_callback(shard.queue_free)
	defeated.emit(kind)
	queue_free()


func _flat(value: Vector3) -> Vector3:
	return Vector3(value.x, 0.0, value.z)


func _part(at: Vector3 = Vector3.ZERO) -> Node3D:
	var part := Node3D.new()
	part.position = at
	_model.add_child(part)
	return part


func _face_plate(parent: Node3D, at: Vector3, size: float, tint: Color) -> void:
	var face := Node3D.new()
	face.position = at
	face.scale = Vector3.ONE * size
	parent.add_child(face)
	Voxel.box(face, Vector3.ZERO, Vector3(0.52, 0.36, 0.21), tint)
	Voxel.box(face, Vector3(0, -0.22, -0.035), Vector3(0.32, 0.15, 0.16), tint)
	Voxel.box(face, Vector3(0, -0.035, -0.145), Vector3(0.082, 0.19, 0.11), GOLD)
	for s in [-1.0, 1.0]:
		var brow := Voxel.box(face, Vector3(s * 0.15, 0.09, -0.135), Vector3(0.22, 0.06, 0.045), CHARCOAL)
		brow.rotation.z = s * 0.19
		var eye := Voxel.box(face, Vector3(s * 0.14, 0.02, -0.145), Vector3(0.105, 0.044, 0.035), JADE, true)
		_eyes.append(eye)


func _make_puppet() -> void:
	for s in [-1.0, 1.0]:
		var leg := _part(Vector3(s * 0.12, 0.85, 0))
		Voxel.box(leg, Vector3(0, -0.38, 0), Vector3(0.13, 0.72, 0.15), CHARCOAL)
		Voxel.box(leg, Vector3(0, -0.77, -0.04), Vector3(0.16, 0.12, 0.23), BRONZE)
		_step_parts.append(leg)
		var arm := _part(Vector3(s * 0.25, 1.32, 0))
		arm.rotation.z = s * 0.11
		Voxel.box(arm, Vector3(0, -0.31, -0.04), Vector3(0.105, 0.57, 0.12), LINEN)
		Voxel.box(arm, Vector3(0, -0.61, -0.05), Vector3(0.12, 0.13, 0.13), BRONZE)
	Voxel.box(_model, Vector3(0, 1.12, 0), Vector3(0.40, 0.44, 0.22), LINEN)
	Voxel.box(_model, Vector3(0, 0.86, 0), Vector3(0.27, 0.14, 0.2), BRONZE)
	Voxel.box(_model, Vector3(-0.12, 1.1, -0.127), Vector3(0.047, 0.37, 0.035), LACQUER)
	_face_plate(_model, Vector3(0, 1.57, 0), 0.72, LINEN)
	_core = Voxel.box(_model, Vector3(0, 1.21, -0.13), Vector3(0.08, 0.08, 0.025), JADE, true)


func _make_dog() -> void:
	Voxel.box(_model, Vector3(0, 0.51, 0.055), Vector3(0.39, 0.36, 0.88), VERDIGRIS)
	Voxel.box(_model, Vector3(0, 0.61, -0.19), Vector3(0.46, 0.34, 0.34), BRONZE)
	for x in [-0.19, 0.19]:
		for z in [-0.26, 0.33]:
			var leg := _part(Vector3(x, 0.48, z))
			Voxel.box(leg, Vector3(0, -0.22, 0), Vector3(0.12, 0.42, 0.13), CHARCOAL)
			Voxel.box(leg, Vector3(0, -0.405, -0.05), Vector3(0.15, 0.10, 0.2), BRONZE)
			_step_parts.append(leg)
	for s in [-1.0, 1.0]:
		var ear := Voxel.box(_model, Vector3(s * 0.20, 0.91, -0.32), Vector3(0.10, 0.26, 0.1), GOLD)
		ear.rotation.z = -s * 0.31
	_face_plate(_model, Vector3(0, 0.72, -0.39), 0.88, BRONZE)
	Voxel.box(_model, Vector3(0, 0.58, -0.57), Vector3(0.23, 0.15, 0.25), CHARCOAL)
	var tail := Voxel.box(_model, Vector3(0, 0.65, 0.59), Vector3(0.11, 0.13, 0.40), BRONZE)
	tail.rotation.x = -0.38
	_core = Voxel.box(_model, Vector3(0, 0.7, 0.14), Vector3(0.085, 0.035, 0.39), JADE, true)


func _make_guard() -> void:
	for s in [-1.0, 1.0]:
		var leg := _part(Vector3(s * 0.23, 1.05, 0))
		Voxel.box(leg, Vector3(0, -0.48, 0), Vector3(0.29, 0.85, 0.36), VERDIGRIS)
		Voxel.box(leg, Vector3(0, -0.76, -0.14), Vector3(0.34, 0.29, 0.29), BRONZE)
		_step_parts.append(leg)
		Voxel.box(_model, Vector3(s * 0.48, 1.76, 0), Vector3(0.41, 0.28, 0.51), BRONZE)
	Voxel.box(_model, Vector3(0, 1.43, 0), Vector3(0.81, 0.74, 0.53), VERDIGRIS)
	Voxel.box(_model, Vector3(0, 1.54, -0.30), Vector3(0.52, 0.28, 0.15), BRONZE)
	Voxel.box(_model, Vector3(0, 1.03, 0), Vector3(0.76, 0.17, 0.57), BRONZE)
	_face_plate(_model, Vector3(0.0, 2.07, 0), 1.09, BRONZE)
	Voxel.box(_model, Vector3(0, 2.26, 0), Vector3(0.59, 0.095, 0.32), VERDIGRIS)
	Voxel.box(_model, Vector3(-0.45, 1.32, -0.41), Vector3(0.65, 1.13, 0.14), GOLD)
	Voxel.box(_model, Vector3(-0.45, 1.32, -0.5), Vector3(0.56, 1.01, 0.08), VERDIGRIS)
	for s in [-1.0, 1.0]:
		Voxel.box(_model, Vector3(-0.45, 1.32 + s * 0.31, -0.55), Vector3(0.40, 0.05, 0.03), BRONZE)
	Voxel.box(_model, Vector3(0.55, 1.30, -0.14), Vector3(0.19, 0.60, 0.28), CHARCOAL)
	Voxel.box(_model, Vector3(0.55, 1.22, -0.46), Vector3(0.12, 0.13, 0.74), GOLD)
	_core = Voxel.box(_model, Vector3(0, 1.46, 0.29), Vector3(0.38, 0.34, 0.1), JADE, true)


func _make_boss() -> void:
	for i in 4:
		Voxel.box(_model, Vector3(0.0, 0.45 + i * 0.23, 0), Vector3(0.43 + i * 0.12, 0.21, 0.42 + 0.055 * i), LACQUER if i % 2 == 0 else VERDIGRIS)
	Voxel.box(_model, Vector3(0, 1.66, 0), Vector3(0.88, 0.91, 0.62), CHARCOAL)
	for s in [-1.0, 1.0]:
		Voxel.box(_model, Vector3(s * 0.4, 1.67, 0), Vector3(0.21, 0.84, 0.74), BRONZE)
		Voxel.box(_model, Vector3(s * 0.65, 1.96, 0), Vector3(0.46, 0.26, 0.48), VERDIGRIS)
		var arm := Voxel.box(_model, Vector3(s * 0.78, 1.60, 0.03), Vector3(0.20, 0.71, 0.25), BRONZE)
		arm.rotation.z = s * 0.25
		Voxel.box(_model, Vector3(s * 0.22, 2.78, 0), Vector3(0.12, 0.37, 0.15), GOLD)
	_face_plate(_model, Vector3(0, 2.42, 0), 1.32, VERDIGRIS)
	_core = Voxel.box(_model, Vector3(0, 1.70, -0.35), Vector3(0.29, 0.33, 0.14), JADE, true)
	_core.rotation.z = PI * 0.25
	for i in 3:
		var mask := _part()
		var tints := [GOLD, BRONZE, LACQUER]
		_face_plate(mask, Vector3.ZERO, 1.09, tints[i])
		Voxel.box(mask, Vector3(0, 0.26, 0), Vector3(0.18, 0.16, 0.14), tints[i])
		_masks.append(mask)
		var collider := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.58, 0.62, 0.26)
		collider.shape = shape
		add_child(collider)
		_mask_shapes.append(collider)


func _animate() -> void:
	var pace := minf(1.0, _move_direction.length() / 2.5)
	for i in _step_parts.size():
		_step_parts[i].rotation.x = sin(_clock * (12.0 if kind == "dog" else 7.8) + i * PI) * (0.28 if kind == "guard" else 0.47) * pace
	if kind == "boss":
		_model.position.y = sin(_clock * 1.9) * 0.10
		for i in _masks.size():
			var angle := _clock * 0.67 + TAU * i / 3.0
			_masks[i].position = Vector3(cos(angle) * 1.17, 1.72 + sin(angle * 2.0) * 0.30, sin(angle) * 1.17)
			_masks[i].rotation.y = -angle + PI * 0.5
			_mask_shapes[i].position = _model.position + _masks[i].position
			_mask_shapes[i].rotation.y = _masks[i].rotation.y
	_model.rotation.x = -0.11 if _windup > 0.0 else 0.0
	if _flash > 0.0:
		_model.rotation.z = sin(_flash * 68.0) * _flash * 0.45
	else:
		_model.rotation.z = 0.0
	var eye_color := RUST if _windup > 0.0 or enraged else JADE
	if _flash > 0.0:
		eye_color = Color("#fff3c8")
	if eye_color == _last_eye_color:
		return
	_last_eye_color = eye_color
	if _core:
		_core.material_override = Voxel.material(eye_color, true)
	for eye in _eyes:
		eye.material_override = Voxel.material(eye_color, true)
