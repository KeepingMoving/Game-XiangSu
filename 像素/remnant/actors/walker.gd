extends CharacterBody3D

signal died
signal noise_emitted(pos: Vector3, strength: float)
signal feedback(message: String)
signal hit_confirmed

const Voxel := preload("res://remnant/actors/voxel.gd")
const Sound := preload("res://remnant/actors/sound.gd")
const MAGAZINE := 12
const COAT := Color("#283838")
const CLOTH := Color("#68513b")
const BRASS := Color("#c09458")
const JADE := Color("#72eece")
const INK := Color("#19292d")
const EMBER := Color("#ffab56")

var hp := 100
var ammo := MAGAZINE
var reserve := 48
var stamina := 100.0
var lamp_on := true
var third_person := false
var control_enabled := true
var load_factor := 0.0
var camera: Camera3D

var _head := Node3D.new()
var _figure := Node3D.new()
var _hands := Node3D.new()
var _lamp := SpotLight3D.new()
var _pitch := 0.0
var _attack_delay := 0.0
var _reload_left := 0.0
var _dash_left := 0.0
var _dash_cooldown := 0.0
var _dash_direction := Vector3.ZERO
var _hit_grace := 0.0
var _clock := 0.0
var _step_delay := 0.0
var _recoil := 0.0
var _swing := 0.0
var _last_mouse_position := Vector2.ZERO
var _has_mouse_position := false
var _fired_while_pressed := false


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4
	floor_snap_length = 0.32
	var body := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.31
	capsule.height = 1.72
	body.shape = capsule
	body.position.y = 0.87
	add_child(body)
	add_child(_figure)
	_make_figure()
	_head.position.y = 1.57
	add_child(_head)
	camera = Camera3D.new()
	camera.near = 0.045
	camera.far = 130.0
	camera.fov = 78.0
	_head.add_child(camera)
	camera.current = true
	camera.add_child(_hands)
	_make_hands()
	_lamp.light_color = Color("#d0f7e9")
	_lamp.light_energy = 3.4
	_lamp.spot_range = 19.0
	_lamp.spot_angle = 29.0
	_lamp.spot_angle_attenuation = 1.6
	_lamp.shadow_enabled = false
	_head.add_child(_lamp)
	_figure.visible = false


func set_control(value: bool) -> void:
	control_enabled = value
	_has_mouse_position = false
	_fired_while_pressed = false
	if not value:
		velocity = Vector3.ZERO
		_dash_left = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if not control_enabled or hp <= 0:
		return
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_look(motion.relative)
		elif Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE):
			if _has_mouse_position:
				_look(motion.position - _last_mouse_position)
			_has_mouse_position = true
			_last_mouse_position = motion.position
		else:
			_has_mouse_position = false
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT:
			if button.pressed:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				_shoot()
				_fired_while_pressed = true
			else:
				_fired_while_pressed = false
		elif button.button_index == MOUSE_BUTTON_RIGHT and button.pressed:
			_melee()
	elif event is InputEventKey:
		var key := event as InputEventKey
		if not key.pressed or key.echo:
			return
		match key.physical_keycode:
			KEY_R:
				_reload()
			KEY_F:
				lamp_on = not lamp_on
				_lamp.visible = lamp_on
				Sound.play(self, "reload", -23.0)
			KEY_V:
				third_person = not third_person
				_figure.visible = third_person
				_hands.visible = not third_person
				_update_camera()
				feedback.emit("越肩视角" if third_person else "第一人称视角")
			KEY_SPACE:
				_dash()
			KEY_X:
				if is_on_floor() and stamina >= 12.0:
					stamina -= 12.0
					velocity.y = 5.3
			KEY_J:
				_shoot()
			KEY_K:
				_melee()


func _look(delta: Vector2) -> void:
	rotate_y(-delta.x * 0.0027)
	_pitch = clampf(_pitch - delta.y * 0.0026, -1.38, 1.38)
	_head.rotation.x = _pitch


func _movement_axis() -> Vector2:
	return Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	).limit_length(1.0)


func _physics_process(delta: float) -> void:
	if not control_enabled or hp <= 0:
		return
	_attack_delay = maxf(0.0, _attack_delay - delta)
	_dash_cooldown = maxf(0.0, _dash_cooldown - delta)
	_hit_grace = maxf(0.0, _hit_grace - delta)
	_step_delay = maxf(0.0, _step_delay - delta)
	if _reload_left > 0.0:
		_reload_left = maxf(0.0, _reload_left - delta)
		if _reload_left == 0.0:
			var count := mini(MAGAZINE - ammo, reserve)
			reserve -= count
			ammo += count
			Sound.play(self, "reload", -19.0)
	if _fired_while_pressed and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and _attack_delay <= 0.0 and ammo > 0:
		_shoot()
	var yaw_axis := float(Input.is_physical_key_pressed(KEY_LEFT)) - float(Input.is_physical_key_pressed(KEY_RIGHT))
	var pitch_axis := float(Input.is_physical_key_pressed(KEY_UP)) - float(Input.is_physical_key_pressed(KEY_DOWN))
	rotate_y(yaw_axis * delta * 1.85)
	_pitch = clampf(_pitch + pitch_axis * delta * 1.28, -1.38, 1.38)
	_head.rotation.x = _pitch
	var axis := _movement_axis()
	var direction := global_basis * Vector3(axis.x, 0.0, axis.y)
	var speed := 5.1 * lerpf(1.0, 0.75, clampf(load_factor, 0.0, 1.0))
	if _dash_left > 0.0:
		_dash_left = maxf(0.0, _dash_left - delta)
		direction = _dash_direction
		speed = 13.2
	else:
		stamina = minf(100.0, stamina + delta * 17.0)
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	if not is_on_floor():
		velocity.y = maxf(-24.0, velocity.y - 17.0 * delta)
	move_and_slide()
	if axis.length_squared() > 0.05 and is_on_floor():
		_clock += delta * 8.6
		if _step_delay <= 0.0:
			_step_delay = 0.42
			Sound.play(self, "step", -23.0)
			noise_emitted.emit(global_position, 2.7)
	_update_camera()
	_recoil = move_toward(_recoil, 0.0, delta * 6.0)
	_swing = move_toward(_swing, 0.0, delta * 4.0)
	var bob := sin(_clock) * minf(1.0, axis.length())
	_hands.position = Vector3(bob * 0.006 - sin(_swing * PI) * 0.13, absf(bob) * 0.004 - minf(_reload_left, 0.4) * 0.15, _recoil * 0.06)
	_hands.rotation = Vector3(_recoil * 0.13 - minf(_reload_left, 0.4) * 0.5, -sin(_swing * PI) * 0.3, bob * 0.015)


func _update_camera() -> void:
	if not third_person:
		camera.position = Vector3.ZERO
		return
	var desired := _head.to_global(Vector3(0.63, 0.31, 2.35))
	var origin := _head.global_position
	var query := PhysicsRayQueryParameters3D.create(origin, desired, 1, [get_rid()])
	var obstruction := get_world_3d().direct_space_state.intersect_ray(query)
	if not obstruction.is_empty():
		var distance := maxf(0.0, origin.distance_to(obstruction.position) - 0.14)
		desired = origin + origin.direction_to(desired) * distance
	camera.global_position = desired
	_figure.visible = origin.distance_to(desired) > 0.72


func target_ray(distance: float) -> Dictionary:
	var center := camera.get_viewport().get_visible_rect().size * 0.5
	var origin := camera.project_ray_origin(center)
	var ray := camera.project_ray_normal(center)
	var aimed := _ray(origin, origin + ray * (distance + (2.4 if third_person else 0.0)))
	var point: Vector3 = aimed.get("position", origin + ray * distance)
	var eyes := _head.global_position
	return _ray(eyes, eyes + eyes.direction_to(point) * minf(distance, eyes.distance_to(point) + 0.08))


func _ray(origin: Vector3, end: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(origin, end, 1 | 4, [get_rid()])
	query.hit_from_inside = true
	return get_world_3d().direct_space_state.intersect_ray(query)


func _shoot() -> void:
	if _attack_delay > 0.0 or _reload_left > 0.0 or hp <= 0:
		return
	if ammo <= 0:
		_reload()
		return
	ammo -= 1
	_attack_delay = 0.23
	_recoil = 1.0
	noise_emitted.emit(global_position, 23.0)
	Sound.play(self, "shot", -10.5)
	var hit := target_ray(46.0)
	var end: Vector3 = hit.get("position", _head.global_position - _head.global_basis.z * 38.0)
	var muzzle := _head.to_global(Vector3(0.27, -0.12, -0.54))
	var tracer := Voxel.beam(get_parent(), muzzle, end, 0.025, EMBER)
	Voxel.expire(tracer, 0.065)
	var actor: Object = hit.get("collider")
	if is_instance_valid(actor) and actor.has_method("receive_strike"):
		actor.call("receive_strike", 15, end, "shot")
		hit_confirmed.emit()
		Sound.play(self, "impact", -20.0)
	if ammo == 0:
		feedback.emit("弹匣空了 · R 装填")


func _melee() -> void:
	if _attack_delay > 0.0 or _reload_left > 0.0:
		return
	_attack_delay = 0.48
	_swing = 1.0
	Sound.play(self, "slash", -17.0)
	noise_emitted.emit(global_position, 3.2)
	if _strike_cone(2.8, 0.52, 23, "melee") > 0:
		hit_confirmed.emit()


func fire_relic() -> void:
	if not control_enabled or hp <= 0:
		return
	_recoil = 0.8
	Sound.play(self, "relic", -12.0)
	noise_emitted.emit(global_position, 7.0)
	var origin := _head.global_position
	for i in 9:
		var spread := Vector3(float(i % 3 - 1) * 0.13, float(i / 3 - 1) * 0.1, -1.0)
		var direction := (_head.global_basis * spread).normalized()
		var hit := _ray(origin, origin + direction * 7.5)
		var end: Vector3 = hit.get("position", origin + direction * 7.5)
		var ray := Voxel.beam(get_parent(), origin + direction * 0.55, end, 0.048, EMBER if i % 2 == 0 else Color("#fb6840"))
		Voxel.expire(ray, 0.15)
	if _strike_cone(8.5, 0.72, 52, "relic") > 0:
		hit_confirmed.emit()


func _strike_cone(reach: float, alignment: float, amount: int, source: String) -> int:
	var count := 0
	var eye := _head.global_position
	for entry in get_tree().get_nodes_in_group("remnant_enemies"):
		var enemy := entry as CharacterBody3D
		if not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
			continue
		var point: Vector3 = enemy.call("aim_point")
		var trace := point - eye
		if trace.length() > reach or (-_head.global_basis.z).dot(trace.normalized()) < alignment:
			continue
		var hit := _ray(eye, point + trace.normalized() * 0.12)
		if hit.get("collider") == enemy:
			enemy.call("receive_strike", amount, point, source)
			count += 1
	return count


func _reload() -> void:
	if _reload_left > 0.0 or ammo == MAGAZINE:
		return
	if reserve == 0:
		feedback.emit("备用弹药已尽 · 右键近战")
		return
	_reload_left = 0.85
	Sound.play(self, "reload", -19.0)
	feedback.emit("正在装填")


func _dash() -> void:
	if stamina < 28.0 or _dash_cooldown > 0.0:
		return
	var axis := _movement_axis()
	if axis.length_squared() < 0.01:
		axis = Vector2.UP
	_dash_direction = (global_basis * Vector3(axis.x, 0.0, axis.y)).normalized()
	_dash_left = 0.21
	_dash_cooldown = 0.55
	stamina -= 28.0
	Sound.play(self, "dash", -17.0)
	noise_emitted.emit(global_position, 5.5)


func take_hit(amount: int) -> void:
	if hp <= 0 or not control_enabled or _dash_left > 0.0 or _hit_grace > 0.0:
		return
	hp = maxi(0, hp - amount)
	_hit_grace = 0.42
	Sound.play(self, "hurt", -14.0)
	feedback.emit("受击  −%d" % amount)
	if hp == 0:
		died.emit()


func supply() -> void:
	hp = mini(100, hp + 38)
	add_ammo(24)
	feedback.emit("现场补给 · 生命与备弹已恢复")


func add_ammo(amount: int) -> void:
	reserve = clampi(reserve + amount, 0, 180)


func _make_hands() -> void:
	Voxel.box(_hands, Vector3(0.275, -0.27, -0.28), Vector3(0.13, 0.15, 0.30), CLOTH)
	Voxel.box(_hands, Vector3(0.25, -0.22, -0.43), Vector3(0.13, 0.11, 0.19), INK)
	Voxel.box(_hands, Vector3(0.245, -0.17, -0.49), Vector3(0.126, 0.125, 0.33), Color("#465454"))
	Voxel.box(_hands, Vector3(0.245, -0.172, -0.66), Vector3(0.09, 0.076, 0.075), BRASS)
	Voxel.box(_hands, Vector3(0.245, -0.101, -0.53), Vector3(0.029, 0.024, 0.19), JADE, true)
	for i in 3:
		Voxel.box(_hands, Vector3(0.245, -0.154, -0.39 - 0.048 * i), Vector3(0.13, 0.057, 0.018), BRASS)


func _make_figure() -> void:
	for side in [-1.0, 1.0]:
		Voxel.box(_figure, Vector3(side * 0.145, 0.36, 0.0), Vector3(0.22, 0.65, 0.23), INK)
		Voxel.box(_figure, Vector3(side * 0.145, 0.10, -0.06), Vector3(0.24, 0.17, 0.32), CLOTH)
		Voxel.box(_figure, Vector3(side * 0.34, 1.07, -0.04), Vector3(0.16, 0.55, 0.23), COAT)
	Voxel.box(_figure, Vector3(0.0, 1.02, 0.0), Vector3(0.54, 0.76, 0.35), COAT)
	Voxel.box(_figure, Vector3(0.0, 1.36, 0.0), Vector3(0.52, 0.13, 0.38), CLOTH)
	Voxel.box(_figure, Vector3(0.0, 1.61, 0.0), Vector3(0.37, 0.4, 0.33), Color("#c69d74"))
	Voxel.box(_figure, Vector3(0.0, 1.78, 0.02), Vector3(0.48, 0.14, 0.44), INK)
	Voxel.box(_figure, Vector3(0.0, 1.07, 0.21), Vector3(0.40, 0.45, 0.19), CLOTH)
	Voxel.box(_figure, Vector3(0.0, 1.15, 0.31), Vector3(0.27, 0.034, 0.024), JADE, true)
	Voxel.box(_figure, Vector3(0.34, 1.02, -0.26), Vector3(0.13, 0.13, 0.31), BRASS)
