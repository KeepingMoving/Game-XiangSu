extends CharacterBody3D

signal died
signal noise_emitted(pos: Vector3, strength: float)
signal feedback(message: String)
signal hit_confirmed
signal behavior(event: String, amount: float)

const Voxel := preload("res://remnant/actors/voxel.gd")
const Sound := preload("res://remnant/actors/sound.gd")
const TacticalCamera := preload("res://remnant/actors/tactical_camera.gd")
const Figure := preload("res://remnant/actors/field_figure.gd")
const InspectionLamp := preload("res://remnant/actors/inspection_lamp.gd")
const BRASS := Color("#d2a766")
const EMBER := Color("#ffaf5e")
const MAGAZINE := 6
const TUNING = preload("res://remnant/actors/station_combat.tres")

var controls = preload("res://remnant/actors/controls.gd").new()
var hp := 100
var ammo := MAGAZINE
var reserve := 24
var stamina := 100.0
var lamp_on := true
var control_enabled := true
var pad_axis := Vector2.ZERO
var load_factor := 0.0
var crouched := false
var sprinting := false
var bleeding := false
var weapon_name := "老式左轮"
var has_smg := false
var camera := TacticalCamera.new()
var bleed_left := 0.0
var limp_left := 0.0

var _weapon := 1
var _other_ammo := 0
var _other_reserve := 0
var _figure := Node3D.new()
var _gun := Node3D.new()
var _legs: Array[Node3D] = []
var _eyes := Node3D.new()
var _lamp := InspectionLamp.new()
var _lens: MeshInstance3D
var _stride := 0.0
var _flare := OmniLight3D.new()
var _body := CollisionShape3D.new()
var _shape := CapsuleShape3D.new()
var _attack_delay := 0.0
var _reload_left := 0.0
var _dash_left := 0.0
var _dash_cooldown := 0.0
var _dash_direction := Vector3.FORWARD
var _hit_grace := 0.0
var _clock := 0.0
var _step_delay := 0.0
var _holding_trigger := false
var _bleed_fraction := 0.0
var _recoil := 0.0
var _moved_seconds := 0.0
var _crouched_seconds := 0.0
var _combat_seconds := 0.0
var _combat_left := 0.0
var _sample_timer := 0.0
var _death_guard_left := 0.0
var soul_left := 0.0
var scout_left := 0.0
var _search_light_left := 0.0
var _search_light := OmniLight3D.new()
var _scout := Node3D.new()
var _scout_glow := OmniLight3D.new()

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4
	floor_snap_length = 0.36
	_shape.radius = 0.31
	_shape.height = 1.72
	_body.shape = _shape
	_body.position.y = 0.86
	add_child(_body)
	add_child(_figure)
	_make_figure()
	_eyes.position.y = 1.20
	add_child(_eyes)
	_lamp.position = Vector3(-0.344,-0.028,-0.512)
	_lamp.rotation.x = deg_to_rad(-6.5)
	_eyes.add_child(_lamp)
	_flare.light_color = EMBER
	_flare.omni_range = 5
	_flare.visible = false
	_eyes.add_child(_flare)
	_search_light.light_color = Color("#ffba69")
	_search_light.light_energy = 4.0
	_search_light.omni_range = 8.5
	_search_light.shadow_enabled = true
	_search_light.visible = false
	_eyes.add_child(_search_light)
	_scout.top_level = true
	add_child(_scout)
	Voxel.box(_scout, Vector3.ZERO, Vector3(0.22,0.35,0.22), Color("#b0ffe5"), true)
	_scout_glow.light_color = Color("#a3f1d5")
	_scout_glow.light_energy = 2.0
	_scout_glow.omni_range = 2.9
	_scout.add_child(_scout_glow)
	_scout.hide()
	camera.followed = self
	camera.tilt_degrees = controls.angle
	camera.lead_fraction = controls.lookahead
	add_child(camera)

func set_control(value: bool) -> void:
	control_enabled = value
	camera.focus = false
	_holding_trigger = false
	if not value:
		controls.release_all()
		pad_axis = Vector2.ZERO
		velocity = Vector3.ZERO

func _input(event: InputEvent) -> void:
	if control_enabled and event is InputEventKey and not event.echo:
		controls.observe_key(event)

func _unhandled_input(event: InputEvent) -> void:
	if not control_enabled or hp <= 0 or scout_left > 0:
		return
	if event is InputEventMouseMotion:
		aim_at(event.position)
	elif event is InputEventMouseButton:
		aim_at(event.position)
		if event.button_index == MOUSE_BUTTON_LEFT:
			_holding_trigger = event.pressed
			if event.pressed:
				_shoot()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			camera.focus = event.pressed
	elif event is InputEventKey and event.pressed and not event.echo:
		match controls.resolve(event):
			"reload": request_reload()
			"torch": toggle_torch()
			"melee": _melee()
			"roll": _dash()
			"primary": _switch_weapon(1)
			"secondary": _switch_weapon(2)

func aim_at(screen_position: Vector2) -> void:
	camera.set_cursor(screen_position)
	var offset := _cursor_world() - _eyes.global_position
	if Vector2(offset.x, offset.z).length() > 0.16:
		var previous_pose := _figure.global_rotation.y
		rotation.y = atan2(-offset.x, -offset.z)
		_figure.rotation.y = angle_difference(rotation.y, previous_pose)
	_lamp.global_position = _lens.global_position + aim_direction()*0.022

func _cursor_world() -> Vector3:
	return camera.pointer_world(_eyes.global_position.y, get_rid())

func aim_direction() -> Vector3:
	return -global_basis.z

func _movement_axis() -> Vector2:
	var keyboard := Vector2(
		float(controls.pressed("right")) - float(controls.pressed("left")),
		float(controls.pressed("down")) - float(controls.pressed("up"))
	)
	return (keyboard + pad_axis).limit_length(1.0)

func _physics_process(delta: float) -> void:
	if not control_enabled or hp <= 0:
		return
	_attack_delay = maxf(0.0, _attack_delay - delta)
	_dash_cooldown = maxf(0.0, _dash_cooldown - delta)
	_hit_grace = maxf(0.0, _hit_grace - delta)
	_step_delay = maxf(0.0, _step_delay - delta)
	_death_guard_left = maxf(0.0, _death_guard_left - delta)
	if soul_left > 0:
		soul_left = maxf(0.0, soul_left - delta)
		if soul_left <= 0:
			_lose_health(hp)
			return
	limp_left = maxf(0, limp_left - delta)
	_update_bleeding(delta)
	if hp <= 0: return
	camera.tilt_degrees = controls.angle
	camera.lead_fraction = controls.lookahead
	_search_light_left = maxf(0.0, _search_light_left - delta)
	_search_light.visible = _search_light_left > 0
	if scout_left > 0:
		_update_scout(delta)
		return
	if _reload_left > 0:
		_reload_left = maxf(0.0, _reload_left - delta)
		if _reload_left == 0:
			var count := mini(_magazine() - ammo, reserve)
			reserve -= count
			ammo += count
			Sound.play(self, "reload", -19)
	if _weapon == 2 and _holding_trigger and ammo > 0:
		_shoot()
	var axis := _movement_axis()
	var direction := camera.ground_direction(axis)
	var lowered := controls.pressed("crouch") and _dash_left <= 0
	if lowered != crouched: _set_stance(lowered)
	sprinting = controls.pressed("sprint") and not crouched and not camera.focus and axis.length_squared() > 0.01 and stamina > 0.5
	var speed: float = TUNING.crouch_speed if crouched else (TUNING.sprint_speed if sprinting else TUNING.walking_speed)
	speed *= lerpf(1.0, 0.74, clampf(load_factor, 0, 1))
	if _dash_left > 0:
		_dash_left = maxf(0, _dash_left - delta)
		direction = _dash_direction
		speed = 12.0
	elif sprinting:
		stamina = maxf(0, stamina - 12.0 * delta)
	else:
		stamina = minf(100, stamina + 18.0 * delta * lerpf(1.0,0.75,load_factor))
	var flat := Vector2(velocity.x, velocity.z)
	var desired := Vector2(direction.x, direction.z) * speed
	var response := 52.0 if flat.dot(desired) <= 0.0 else 35.0
	flat = desired if _dash_left > 0.0 else flat.move_toward(desired, delta * response)
	velocity.x = flat.x
	velocity.z = flat.y
	if not is_on_floor(): velocity.y = maxf(-24, velocity.y - 18 * delta)
	move_and_slide()
	var moving := axis.length_squared() > 0.04 and is_on_floor()
	if moving:
		_clock += delta * speed * 2.8
		_moved_seconds += delta
		if crouched: _crouched_seconds += delta
		if _step_delay <= 0:
			_step_delay = 0.33 if sprinting else 0.49
			Sound.play(self, "step", -29 if crouched else -23)
			noise_emitted.emit(global_position, 1.5 if crouched else (9.0 if sprinting else 4.0))
	var stride_target := minf(Vector2(velocity.x,velocity.z).length()/4.2,1.4) if is_on_floor() else 0.0
	_stride = move_toward(_stride,stride_target,delta*7)
	for i in _legs.size():
		var phase := _clock+i*PI
		_legs[i].rotation.x = sin(phase)*0.47*_stride
		_legs[i].position.y = 0.75+maxf(0,cos(phase))*0.055*_stride
	_figure.position.y = absf(sin(_clock))*0.026*_stride
	aim_at(camera.screen_target())
	_figure.rotation.y = lerp_angle(_figure.rotation.y, 0.0, 1.0-exp(-26.0*delta))
	_recoil = maxf(0, _recoil - delta * 8)
	_gun.rotation.x = _recoil * 0.3
	_flare.visible = _recoil > 0.65
	_combat_left = maxf(0, _combat_left - delta)
	if _combat_left > 0: _combat_seconds += delta
	_sample_timer += delta
	if _sample_timer >= 1.0:
		_sample_timer = 0.0
		flush_behavior()

func flush_behavior() -> void:
	if _moved_seconds > 0: behavior.emit("move_seconds", _moved_seconds)
	if _crouched_seconds > 0: behavior.emit("crouch_seconds", _crouched_seconds)
	if _combat_seconds > 0: behavior.emit("combat_seconds", _combat_seconds)
	_moved_seconds = 0
	_crouched_seconds = 0
	_combat_seconds = 0

func _set_stance(value: bool) -> void:
	crouched = value
	_shape.height = 0.84 if value else 1.72
	_body.position.y = _shape.height * 0.5
	_eyes.position.y = 0.76 if value else 1.20
	_figure.scale.y = 0.62 if value else 1.0

func _ray(start: Vector3, end: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(start, end, 1 | 4, [get_rid()])
	query.hit_from_inside = true
	return get_world_3d().direct_space_state.intersect_ray(query)

func target_ray(distance: float) -> Dictionary:
	var start := _eyes.global_position
	var point := _cursor_world()
	var dir := start.direction_to(point)
	return _ray(start, start + dir * distance)

func _shoot() -> void:
	if _attack_delay > 0 or _reload_left > 0 or hp <= 0 or soul_left > 0: return
	if ammo <= 0:
		_reload()
		return
	ammo -= 1
	_attack_delay = 0.38 if _weapon == 1 else 0.12
	_recoil = 1.0
	var power := 40.0 if _weapon == 1 else 35.0
	noise_emitted.emit(global_position, power)
	behavior.emit("shot", 1.0)
	_combat_left = 3.0
	Sound.play(self, "shot", -12)
	var hit := target_ray(46.0)
	var end: Vector3 = hit.get("position", _eyes.global_position + _eyes.global_position.direction_to(_cursor_world()) * 40.0)
	var tracer := Voxel.beam(get_parent(), _eyes.global_position + aim_direction() * 0.30, end, 0.035, EMBER)
	Voxel.expire(tracer, 0.08)
	var actor: Object = hit.get("collider")
	if is_instance_valid(actor) and actor.has_method("receive_strike"):
		actor.call("receive_strike", TUNING.revolver_damage if _weapon == 1 else TUNING.submachine_damage, end, "shot")
		hit_confirmed.emit()
	if ammo == 0: feedback.emit("弹巢已空 · R 装填")

func _melee() -> void:
	if _attack_delay > 0 or _reload_left > 0 or soul_left > 0: return
	_attack_delay = 0.52
	Sound.play(self, "slash", -17)
	noise_emitted.emit(global_position, 3.0)
	var start := _eyes.global_position
	var swing := Voxel.beam(get_parent(), start + aim_direction()*0.35, start + aim_direction()*1.9, 0.08, BRASS)
	Voxel.expire(swing, 0.12)
	if _strike_cone(2.3, 0.36, TUNING.crowbar_damage, "melee") > 0: hit_confirmed.emit()

func fire_relic() -> void:
	if not control_enabled or hp <= 0: return
	Sound.play(self, "relic", -12)
	noise_emitted.emit(global_position, 7)
	var origin := _eyes.global_position
	for i in 7:
		var dir := aim_direction().rotated(Vector3.UP, (i-3)*0.12)
		var hit := _ray(origin, origin + dir*6.5)
		var ray := Voxel.beam(get_parent(), origin + dir*0.45, hit.get("position", origin + dir*6.5), 0.08, EMBER)
		Voxel.expire(ray, 0.25)
	if _strike_cone(7.0, 0.70, 65, "relic") > 0: hit_confirmed.emit()

func spirit_step() -> void:
	_strike_cone(7.5, -1.0, 1, "spirit")
	Sound.play(self, "relic", -13)
	feedback.emit("灵魂冲击 · 近处灵体眩晕")

func gravity_pull() -> void:
	_strike_cone(9.0,-1.0,1,"magnet")
	Sound.play(self, "relic", -13)
	feedback.emit("罗盘磁暴 · 青铜盾牌失稳")

func prime_substitute() -> void:
	_death_guard_left = 30.0
	feedback.emit("替身已备 · 致命伤将留下六秒离魂窗口")

func _strike_cone(reach: float, alignment: float, amount: int, source: String) -> int:
	var count := 0
	var eye := _eyes.global_position
	for enemy in get_tree().get_nodes_in_group("remnant_enemies"):
		if not is_instance_valid(enemy) or enemy.is_queued_for_deletion(): continue
		var point: Vector3 = enemy.aim_point()
		var trace := point - eye
		if trace.length() > reach or aim_direction().dot(trace.normalized()) < alignment: continue
		if _ray(eye, point + trace.normalized()*0.12).get("collider") == enemy:
			enemy.receive_strike(amount, point, source)
			count += 1
	return count

func search_light() -> void:
	_search_light_left = 7.0
	_search_light.visible = true
	Sound.play(self, "relic", -17)
	feedback.emit("胸针照明 · 周围七秒暖光")

func begin_scout() -> void:
	_scout.global_position = global_position + Vector3.UP * 1.02
	_scout.show()
	camera.followed = _scout
	camera.focus = false
	_holding_trigger = false
	_dash_left = 0
	velocity = Vector3.ZERO
	scout_left = 6.0
	feedback.emit("离魂侦察 · WASD 移动玉影，身体留在原地")

func scout_position() -> Vector3:
	return _scout.global_position if scout_left > 0 else _eyes.global_position

func _update_scout(dt: float) -> void:
	scout_left = maxf(0.0, scout_left - dt)
	if scout_left <= 0.0:
		_scout.hide()
		camera.followed = self
		return
	var axis := _movement_axis()
	_move_scout(camera.ground_direction(axis) * 3.6 * dt)

func _move_scout(displacement: Vector3) -> void:
	if displacement.length_squared() < 0.00001:
		return
	var start := _scout.global_position
	var anchor := global_position + Vector3.UP * 1.02
	var finish := anchor + (start + displacement - anchor).limit_length(6.0)
	var space := get_world_3d().direct_space_state
	var test := PhysicsRayQueryParameters3D.create(start, finish, 1)
	test.hit_from_inside = true
	var hit := space.intersect_ray(test)
	if not hit.is_empty():
		if not hit.collider.is_in_group("remnant_spirit_passage"):
			return
		test.exclude = [hit.rid]
		if not space.intersect_ray(test).is_empty():
			return
	_scout.global_position = finish

func fire_wall() -> void:
	var wall := preload("res://remnant/actors/fire_wall.gd").new()
	wall.position = get_parent_node_3d().to_local(global_position + Vector3.UP*0.32)
	wall.rotation.y = rotation.y
	get_parent().add_child(wall)

func _magazine() -> int:
	return MAGAZINE if _weapon == 1 else 30

func is_reloading() -> bool:
	return _reload_left>0.0

func request_reload() -> void:
	if control_enabled and hp>0 and scout_left<=0: _reload()

func _reload() -> void:
	if _reload_left > 0 or ammo == _magazine() or reserve <= 0: return
	_reload_left = 1.10 if _weapon == 1 else 1.45
	Sound.play(self, "reload", -19)
	feedback.emit("正在装填")

func _switch_weapon(slot: int) -> void:
	if slot == _weapon: return
	if slot == 2 and not has_smg:
		feedback.emit("副武器槽空 · 黑鸦车厢有遗留武器")
		return
	var old_ammo := ammo
	var old_reserve := reserve
	ammo = _other_ammo
	reserve = _other_reserve
	_other_ammo = old_ammo
	_other_reserve = old_reserve
	_weapon = slot
	weapon_name = "老式左轮" if slot == 1 else "黑鸦改装冲锋枪"
	_reload_left = 0
	feedback.emit(weapon_name)

func grant_smg() -> void:
	if has_smg: return
	has_smg = true
	_other_ammo = 30
	_other_reserve = 30
	feedback.emit("黑鸦改装冲锋枪 · 2 切换武器")

func _dash() -> void:
	if stamina < TUNING.roll_cost or _dash_cooldown > 0 or limp_left > 0: return
	var axis := _movement_axis()
	_dash_direction = camera.ground_direction(axis) if axis.length_squared() > 0.01 else aim_direction()
	_dash_left = 0.23
	_dash_cooldown = 0.65
	stamina -= TUNING.roll_cost
	Sound.play(self, "dash", -17)
	noise_emitted.emit(global_position, 6)

func take_hit(amount: int, condition := "") -> void:
	if hp <= 0 or not control_enabled or _dash_left > 0 or _hit_grace > 0 or soul_left > 0: return
	_hit_grace = 0.23
	_combat_left = 4.0
	if condition == "bleed":
		bleed_left = 8.0
		bleeding = true
	elif condition == "limp":
		limp_left = 3
	Sound.play(self, "hurt", -14)
	feedback.emit("受击 −%d%s" % [amount," · 流血" if condition == "bleed" else ""])
	_lose_health(amount)

func _lose_health(amount: int) -> void:
	hp = maxi(0, hp - amount)
	if hp <= 0:
		if _death_guard_left > 0:
			_death_guard_left = 0
			soul_left = 6
			hp = 1
			bleed_left = 0
			bleeding = false
			feedback.emit("离魂 · 六秒内进入已开启的出口")
		else: died.emit()

func _update_bleeding(delta: float) -> void:
	if bleed_left <= 0: return
	_bleed_fraction += minf(delta,bleed_left) * 2
	bleed_left = maxf(0,bleed_left - delta)
	bleeding = bleed_left > 0
	var damage := floori(_bleed_fraction)
	if damage > 0:
		_bleed_fraction -= damage
		_lose_health(damage)

func use_bandage() -> bool:
	if hp >= 100 and not bleeding: return false
	bleed_left = 0
	bleeding = false
	_bleed_fraction = 0
	hp = mini(100, hp + 20)
	return true

func supply() -> void:
	add_ammo(18)
	feedback.emit("现场补给 · 获得备用弹药")

func add_ammo(amount: int) -> void:
	reserve = clampi(reserve + amount, 0, 180)

func snapshot() -> Dictionary:
	return {"pos":[position.x,position.y,position.z],"yaw":rotation.y,"hp":hp,"ammo":ammo,"reserve":reserve,
		"weapon":_weapon,"other_ammo":_other_ammo,"other_reserve":_other_reserve,"smg":has_smg,
		"stamina":stamina,"lamp":lamp_on,"bleed":bleed_left,"limp":limp_left,"bruise":_bleed_fraction,
		"soul":soul_left,"guard":_death_guard_left,"scout":scout_left,"search_light":_search_light_left,
		"wisp":[_scout.global_position.x,_scout.global_position.y,_scout.global_position.z]}

func restore_snapshot(data: Dictionary) -> void:
	if data.is_empty(): return
	var pos: Array = data.get("pos",[])
	if pos.size() == 3: position = Vector3(pos[0],pos[1],pos[2])
	rotation.y = float(data.get("yaw",rotation.y))
	hp = clampi(int(data.get("hp",100)),0,100)
	_weapon = int(data.get("weapon",1))
	weapon_name = "老式左轮" if _weapon == 1 else "黑鸦改装冲锋枪"
	ammo = clampi(int(data.get("ammo",6)),0,_magazine())
	reserve = clampi(int(data.get("reserve",24)),0,180)
	has_smg = bool(data.get("smg",false))
	_other_ammo = int(data.get("other_ammo",0))
	_other_reserve = int(data.get("other_reserve",0))
	stamina = clampf(float(data.get("stamina",100)),0,100)
	_set_lamp(bool(data.get("lamp",true)))
	bleed_left = float(data.get("bleed",0))
	bleeding = bleed_left > 0
	limp_left = float(data.get("limp",0))
	_bleed_fraction = float(data.get("bruise",0))
	soul_left = float(data.get("soul",0))
	_death_guard_left = float(data.get("guard",0))
	_search_light_left = float(data.get("search_light",0))
	_search_light.visible = _search_light_left > 0.0
	var wisp: Array = data.get("wisp",[])
	var remaining_scout := float(data.get("scout",0.0))
	if remaining_scout>0 and wisp.size()==3:
		begin_scout()
		scout_left = remaining_scout
		var anchor := global_position + Vector3.UP * 1.02
		var saved := Vector3(wisp[0],wisp[1],wisp[2])
		_scout.global_position = anchor + (saved - anchor).limit_length(6.0)
	else:
		scout_left = 0
		_scout.hide()
		camera.followed = self
	camera.sync_position(0)

func _make_figure() -> void:
	Figure.assemble(_figure,_legs,_gun)
	_lens = Voxel.box(_figure,Vector3(-0.344,1.172,-0.49),Vector3(0.121,0.119,0.022),Color("#ffe5a0"),true)

func _set_lamp(enabled: bool) -> void:
	lamp_on = enabled
	_lamp.visible = enabled
	_lens.visible = enabled

func torch_reaches(point: Vector3) -> bool:
	return lamp_on and _lamp.reaches(point)

func toggle_torch() -> void:
	if not control_enabled or hp<=0 or scout_left>0: return
	_set_lamp(not lamp_on)
	Sound.play(self,"reload",-22)
