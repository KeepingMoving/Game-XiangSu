extends CharacterBody3D

signal defeated(enemy_kind: String)
signal rage_started
signal feedback(message: String)
signal behavior(event: String, amount: float)

const Voxel := preload("res://remnant/actors/voxel.gd")
const Cast := preload("res://remnant/actors/bronze_detail.gd")
const Sound := preload("res://remnant/actors/sound.gd")
const TUNING = preload("res://remnant/actors/station_combat.tres")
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
var visit := 1
var affixes: Array = []
var perception := preload("res://remnant/actors/perception.gd").new()
var _stun := 0.0
var _armor := 0
var _puppet_mask: int = TUNING.puppet_mask_hp
var _damage_factor := 1.0
var _light_lock := 0.0
var _light_sample := 0.0
var _noted: Dictionary = {}
var _last_source := ""
var _pending_roots := false
var _patrol_phase := 0.0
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
			hp = TUNING.dog_hp
			radius = 0.41
			_body_height = 0.92
			_speed = 5.5
			_make_dog()
		"guard":
			hp = TUNING.guard_hp
			radius = 0.59
			_body_height = 2.28
			_speed = 1.8
			_make_guard()
		"boss":
			hp = TUNING.boss_hp[visit-1]
			_mask_hp.fill(TUNING.boss_mask_hp[visit-1])
			radius = 0.69
			_body_height = 2.85
			_speed = 2.4
			if not _awake_assigned:
				_awake = false
			_make_boss()
		_:
			hp = TUNING.puppet_hp
			_speed = 5.0
			_make_puppet()
	if kind != "boss":
		hp = roundi(hp * TUNING.normal_hp[visit-1])
		_damage_factor = TUNING.normal_damage[visit-1]
	Cast.ornament(_model,kind)
	if kind == "puppet" and "armored" in affixes:
		_armor = 45
		Voxel.box(_model,Vector3(0,1.11,-0.15),Vector3(0.45,0.42,0.10),BRONZE)
	if kind == "puppet" and "anti_light" in affixes:
		Voxel.box(_model,Vector3(0,1.72,0),Vector3(0.43,0.06,0.24),GOLD)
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


func configure_visit(number: int, traits: Array) -> void:
	visit = clampi(number,1,3)
	affixes = traits.duplicate()

func set_dark(value: bool) -> void:
	_dark = value
	if value and kind == "puppet":
		# The pulse wakes dormant forms, but supplies no target coordinates.
		_patrol_phase += 1.4

func _note(id: String) -> void:
	if _noted.has(id): return
	_noted[id] = true
	behavior.emit("note:"+id,1.0)

func hear_noise(pos: Vector3, strength: float) -> void:
	if not _awake or _dead or kind == "boss": return
	var radius := strength * (1.2 if kind == "dog" and "sound" in affixes else 1.0)
	var distance := global_position.distance_to(pos)
	if radius <= 0.0 or distance > radius: return
	var query := PhysicsRayQueryParameters3D.create(aim_point(),pos+Vector3.UP*0.8,1)
	var damping := 0.46 if not get_world_3d().direct_space_state.intersect_ray(query).is_empty() else 1.0
	var energy := minf(60, strength*1.5) * (1.0-distance/radius) * damping
	if kind == "dog": energy *= 1.35
	perception.observe(pos, energy)
	if kind=="dog" and strength>=35 and perception.stage>=1:
		_note("J_BR_005")
	_last_noise = perception.last_point
	_search_left = perception.search_left

func weak_points() -> Array[Vector3]:
	var points: Array[Vector3] = []
	if kind=="puppet": points.append(to_global(Vector3(0,1.57,-0.02)))
	if kind=="boss":
		for i in _masks.size():
			if _mask_hp[i] > 0: points.append(_masks[i].global_position)
		if points.is_empty(): points.append(_core.global_position)
	if kind=="guard": points.append(_core.global_position)
	return points

func pointer_target(view: Camera3D, cursor: Vector2, fallback: Vector3) -> Vector3:
	var best := fallback
	var limit := (12.0 if view.get("focus") else 8.0) * view.get_viewport().get_visible_rect().size.y / 648.0
	for point in weak_points():
		var distance := view.unproject_position(point).distance_to(cursor)
		if distance<limit:
			best=point
			limit=distance
	return best


func aim_point() -> Vector3:
	return global_position + Vector3.UP * (_body_height * 0.66)


func take_hit(amount: int) -> void:
	receive_strike(amount, aim_point(), "direct")


func receive_strike(amount: int, point: Vector3, source: String) -> void:
	if _dead or not _awake or amount <= 0: return
	var damage := amount
	_last_source = source
	if is_instance_valid(target):
		perception.observe(target.global_position,100.0)
		is_alerted = true
	if source == "spirit":
		_stun = 2.0
		return
	if source == "magnet":
		_guard_open = 3.0
		_stun = 0.5
		return
	if source == "relic":
		if "fire_resist" in affixes: damage = roundi(damage*0.7)
		_guard_open = 2.2
		_stun = 0.55
	if source == "melee": _stun = maxf(_stun,0.34)
	if kind=="guard" and is_instance_valid(target) and source=="shot":
		var facing := (-global_basis.z).dot(_flat(target.global_position-global_position).normalized())
		if _guard_open<=0 and facing>cos(deg_to_rad(50)):
			_note("J_BR_006")
			_hint("铜盾跳弹 · 绕到背面节点，或以磁暴扰盾")
			Sound.play(self,"impact",-19)
			return
		if facing < -0.3 and point.distance_to(_core.global_position) < 0.72: damage *= 3
	if kind=="puppet" and source in ["shot","melee"]:
		var face := to_global(Vector3(0,1.57,0))
		if source=="shot" and point.distance_to(face)<0.46:
			_puppet_mask -= damage
			if _puppet_mask <= 0:
				_note("J_BR_004")
				damage = hp
		elif _armor>0:
			var stopped := mini(_armor,damage)
			_armor -= stopped
			damage -= stopped
	if kind=="boss" and source!="direct":
		var shield := false
		var broken := false
		for i in _masks.size():
			if _mask_hp[i]<=0: continue
			shield=true
			if _masks[i].global_position.distance_to(point)<0.69 or (source=="melee" and not broken):
				_mask_hp[i] = maxi(0,_mask_hp[i]-damage)
				_flash=0.18
				if _mask_hp[i]==0:
					_masks[i].hide()
					_mask_shapes[i].set_deferred("disabled",true)
					feedback.emit("护盾面具碎裂 · 剩余 %d 面" % weak_mask_count())
				broken=true
				break
		if shield:
			if not broken: _hint("祭司护盾 · 三面环绕铜面分别可击破")
			return
		if enraged and point.distance_to(_core.global_position)<0.57: damage=roundi(damage*1.5)
	damage = mini(hp,damage)
	hp -= damage
	_flash=0.18
	behavior.emit("damage",float(damage))
	if source=="relic": behavior.emit("fire_damage",float(damage))
	if hp<=0:
		if source=="melee": behavior.emit("melee_kill",1)
		_die()
	elif kind=="boss" and hp<=max_hp/2 and not enraged:
		enraged=true
		_clear_telegraphs()
		_windup=0
		_burst_left=0
		_cooldown=1.3
		rage_started.emit()
		feedback.emit("神树狂怒 · 离开地面铜纹")

func weak_mask_count() -> int:
	var result := 0
	for health in _mask_hp:
		if health>0: result+=1
	return result

func _hint(message: String) -> void:
	if _hint_delay>0: return
	_hint_delay=2.5
	feedback.emit(message)


func _physics_process(delta: float) -> void:
	if _dead or not _awake or not is_instance_valid(target) or not target.get("control_enabled") or int(target.get("hp")) <= 0:
		return
	if _stun>0:
		_light_lock=0.0
		_stun=maxf(0,_stun-delta)
		_windup=0
		_burst_left=0
		_clear_telegraphs()
		velocity.x=0
		velocity.z=0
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
	var illuminated: bool = kind=="puppet" and distance<14.0 and target.torch_reaches(aim_point())
	if not illuminated: _light_lock=0.0
	if _windup > 0.0:
		_windup -= delta
		if _windup <= 0.0:
			_execute()
	elif _burst_left > 0.0:
		_burst_left -= delta
		_move_direction = _strike_direction * (9.0 if kind != "dog" else 7.4)
		if distance < 1.72 and _has_sight():
			target.call("take_hit", roundi((TUNING.dog_damage if kind=="dog" else TUNING.guard_damage)*_damage_factor))
			_burst_left = 0.0
	else:
		if kind == "boss":
			_boss_think(distance, visible_target)
		else:
			_hunt(delta, distance, visible_target, illuminated)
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


func light_suppressed() -> bool:
	return kind=="puppet" and _light_lock>0.0 and ("anti_light" not in affixes or _light_lock>1.5)

func _can_engage() -> bool:
	if is_alerted: return true
	var count:=0
	for entry in get_tree().get_nodes_in_group("remnant_enemies"):
		if entry!=self and entry.is_alerted and not entry.is_queued_for_deletion(): count+=1
	return count<10

func _hunt(dt: float, distance: float, visible_target: bool, illuminated: bool) -> void:
	var previous_stage := perception.stage
	var sees := visible_target and (distance<=2.5 or (distance < (6.0 if kind=="dog" else 9.0) and (not _dark or illuminated)))
	if sees:
		perception.observe(target.global_position,100.0 if distance<2.0 else dt*50.0)
	elif illuminated:
		perception.observe(target.global_position,dt*8.0)
	perception.tick(dt,sees or illuminated)
	if kind=="puppet" and visible_target and distance<9: _note("J_BR_002")
	if illuminated:
		_light_lock+=dt
		_light_sample+=dt
		_note("J_BR_003")
		if _light_sample>=1:
			behavior.emit("light_seconds",_light_sample)
			_light_sample=0
	if is_alerted and perception.stage<2: is_alerted=false
	if perception.stage==3 and _can_engage(): is_alerted=true
	if previous_stage!=perception.stage and perception.stage>=2:
		Sound.play(self,"scrape",-23)
	var slowed := light_suppressed()
	if is_alerted and visible_target and _cooldown<=0:
		if kind=="guard" and distance<2.6:
			_prepare("sweep",0.82)
			return
		if kind=="dog" and distance<3.2:
			_prepare("pounce",0.47)
			return
		if kind=="puppet" and distance<1.65:
			_prepare("claw",0.58)
			return
	if perception.stage>=1 and perception.search_left>0:
		var speed := _speed if is_alerted else minf(_speed,2.2)
		var goal := perception.last_point
		if global_position.distance_to(goal)>0.84:
			_move_direction=_steer_towards(goal)*(0.80 if slowed else speed)
	elif kind!="puppet" or _dark or "patrol" in affixes:
		_patrol_phase += dt*0.38
		var offset := Vector3(sin(_patrol_phase),0,cos(_patrol_phase))*(2.4 if kind=="dog" else 1.3)
		_move_direction=_steer_towards(_spawn+offset)*(0.8 if slowed else 1.1)
	_last_noise=perception.last_point
	_search_left=perception.search_left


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
		if _pending_roots or _phase_index % 2 == 0 or distance >= 7.8:
			_prepare("root", 1.2)
			_pending_roots = visit==3 and not _pending_roots and _phase_index%3==0
		else:
			_prepare("rush", 0.82)
	else:
		if _phase_index % 3 == 2 and weak_mask_count()>0 and _summon_count < visit+1:
			_prepare("wake", 0.95)
		elif not enraged:
			_prepare("fan", 0.85)
		else:
			_prepare("root", 1.2)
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
	for i in (3 if action in ["fan","root"] else 1):
		var spread := 0.25 if action=="root" else 0.23
		var direction := _strike_direction.rotated(Vector3.UP, (i-1)*spread if action in ["fan","root"] else 0.0)
		var origin := global_position + Vector3.UP * 0.075
		var stripe := Voxel.beam(get_parent(), origin + direction * 0.42, origin + direction * length, 0.09 if action != "root" else 0.29, RUST)
		_telegraphs.append(stripe)
	if kind in ["guard","boss","dog","puppet"]:
		Sound.play(self, "warning", -18.0)


func _execute() -> void:
	_clear_telegraphs()
	var offset := _flat(target.global_position - global_position)
	var facing := _strike_direction.dot(offset.normalized())
	var distance := offset.length()
	match _action:
		"sweep", "claw":
			if distance < (2.6 if _action == "sweep" else 1.95) and facing > 0.35 and _has_sight():
				target.call("take_hit",roundi((TUNING.guard_damage if _action=="sweep" else TUNING.puppet_damage)*_damage_factor),"bleed" if _action=="claw" else "")
			_guard_open = 1.55
		"rush", "pounce":
			_burst_left = 0.50 if _action == "rush" else 0.37
			_guard_open = 2.0
		"root":
			if distance < 12.4 and facing > cos(0.29) and _has_sight():
				target.call("take_hit",TUNING.root_damage[visit-1])
			var origin := global_position + Vector3.UP * 0.24
			for lane in [-1,0,1]:
				var direction:=_strike_direction.rotated(Vector3.UP,lane*0.25)
				for i in 6:
					var pos := origin + direction*(1.0 + i*1.86)
					var thorn := Voxel.box(get_parent(),get_parent_node_3d().to_local(pos),Vector3(0.27,0.65+(i%3)*0.2,0.27),BRONZE)
					thorn.rotation.z=0.25 if i%2==0 else -0.25
					Voxel.expire(thorn,0.48)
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
	if _summon_count>=visit+1 or not _can_spawn(): return
	var space := get_world_3d().direct_space_state
	var camera: Camera3D = target.get("camera")
	for i in 8:
		var direction := Vector3.FORWARD.rotated(Vector3.UP,TAU*float(i+_summon_count)/8.0)
		var spot := _spawn + direction*9.5
		if spot.distance_to(target.global_position)<3: continue
		var line := PhysicsRayQueryParameters3D.create(spot+Vector3.UP*2.0,spot-Vector3.UP,1)
		var floor_hit := space.intersect_ray(line)
		if floor_hit.is_empty() or floor_hit.normal.y<0.85: continue
		spot=floor_hit.position+Vector3.UP*0.10
		var wall := PhysicsRayQueryParameters3D.create(_spawn+Vector3.UP,spot+Vector3.UP,1)
		if not space.intersect_ray(wall).is_empty(): continue
		if camera.is_position_in_frustum(spot+Vector3.UP): continue
		_add_summon(spot)
		_summon_count+=1
		feedback.emit("唤醒面具 · 祭场边缘传来关节声")
		return

func _add_summon(spot: Vector3) -> CharacterBody3D:
	var puppet: CharacterBody3D = get_script().new()
	puppet.set("kind","puppet")
	puppet.set("target",target)
	puppet.call("configure_visit",visit,affixes)
	puppet.connect("behavior",func(id: String,n: float): behavior.emit(id,n))
	puppet.position=get_parent_node_3d().to_local(spot)
	get_parent().add_child(puppet)
	puppet.call("set_dark",true)
	_summoned.append(puppet)
	return puppet


func _can_spawn() -> bool:
	var active := 0
	for enemy in get_tree().get_nodes_in_group("remnant_enemies"):
		if enemy.is_alerted and not enemy.is_queued_for_deletion(): active+=1
	return active<10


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
	# A single death is delivered once to nearby witnesses with an unobstructed view.
	for witness in get_tree().get_nodes_in_group("remnant_enemies"):
		if witness==self or witness.is_queued_for_deletion() or witness.kind=="boss": continue
		if global_position.distance_squared_to(witness.global_position)>100: continue
		var check:=PhysicsRayQueryParameters3D.create(aim_point(),witness.aim_point(),1)
		if get_world_3d().direct_space_state.intersect_ray(check).is_empty():
			witness.perception.observe(global_position,40)
	defeated.emit(kind)
	queue_free()


func snapshot() -> Dictionary:
	var summons: Array = []
	for puppet in _summoned:
		if is_instance_valid(puppet) and not puppet.is_queued_for_deletion():
			summons.append(puppet.call("snapshot"))
	return {"pos":[position.x,position.y,position.z],"yaw":rotation.y,"hp":hp,"awake":_awake,
		"enraged":enraged,"mask_hp":_mask_hp.duplicate(),"puppet_mask":_puppet_mask,"armor":_armor,
		"alert":perception.value,"stage":perception.stage,"search":perception.search_left,
		"suspect":[perception.last_point.x,perception.last_point.y,perception.last_point.z],
		"phase":_phase_index,"summons":summons,"summon_count":_summon_count,"stun":_stun,
		"cooldown":_cooldown,"guard_open":_guard_open,"noted":_noted.duplicate()}

func restore_snapshot(data: Dictionary) -> void:
	if data.is_empty(): return
	var pos: Array = data.get("pos",[])
	if pos.size()==3: position=Vector3(pos[0],pos[1],pos[2])
	rotation.y=float(data.get("yaw",rotation.y))
	hp=clampi(int(data.get("hp",max_hp)),0,max_hp)
	_awake=bool(data.get("awake",_awake))
	enraged=bool(data.get("enraged",false))
	_puppet_mask=int(data.get("puppet_mask",30))
	_armor=int(data.get("armor",_armor))
	var masks: Array=data.get("mask_hp",[])
	for i in mini(masks.size(),_masks.size()):
		_mask_hp[i]=int(masks[i])
		_masks[i].visible=_mask_hp[i]>0
		_mask_shapes[i].set_deferred("disabled",_mask_hp[i]<=0)
	perception.value=clampf(float(data.get("alert",0)),0,100)
	perception.stage=clampi(int(data.get("stage",0)),0,3)
	perception.search_left=float(data.get("search",0))
	var suspect: Array=data.get("suspect",[])
	if suspect.size()==3: perception.last_point=Vector3(suspect[0],suspect[1],suspect[2])
	is_alerted=perception.stage>=3
	_phase_index=int(data.get("phase",0))
	_stun=float(data.get("stun",0))
	_cooldown=maxf(0.5,float(data.get("cooldown",1.0)))
	_guard_open=float(data.get("guard_open",0))
	_summon_count=int(data.get("summon_count",0))
	_noted=data.get("noted",{}).duplicate()
	for puppet in _summoned:
		if is_instance_valid(puppet): puppet.queue_free()
	_summoned.clear()
	for cached: Dictionary in data.get("summons",[]):
		var coords: Array=cached.get("pos",[])
		if coords.size()==3:
			var saved_puppet:=_add_summon(get_parent_node_3d().to_global(Vector3(coords[0],coords[1],coords[2])))
			saved_puppet.call("restore_snapshot",cached)
	# Rejoining a telegraph always gives the player its windup again.
	_clear_telegraphs()
	_windup=0
	_burst_left=0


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
	Cast.chased_mask(face,tint)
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
		Cast.joints(leg,"puppet_leg")
		_step_parts.append(leg)
		var arm := _part(Vector3(s * 0.25, 1.32, 0))
		arm.rotation.z = s * 0.11
		Voxel.box(arm, Vector3(0, -0.31, -0.04), Vector3(0.105, 0.57, 0.12), LINEN)
		Voxel.box(arm, Vector3(0, -0.61, -0.05), Vector3(0.12, 0.13, 0.13), BRONZE)
		Cast.joints(arm,"puppet_arm")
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
			Cast.joints(leg,"hound")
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
		Cast.joints(leg,"guard")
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
	if light_suppressed() and _windup<=0.0:
		_model.rotation.x = -0.18 + 0.018*sin(_clock*18.0)
	if _flash > 0.0:
		_model.rotation.z = sin(_flash * 68.0) * _flash * 0.45
	else:
		_model.rotation.z = 0.0
	var eye_color := RUST if _windup > 0.0 or enraged else (JADE if is_alerted or kind=="boss" else [BRONZE, GOLD, JADE, JADE][perception.stage] as Color)
	if light_suppressed() and _windup<=0.0: eye_color=Color("#c1ffdf")
	if _flash > 0.0:
		eye_color = Color("#fff3c8")
	if eye_color == _last_eye_color:
		return
	_last_eye_color = eye_color
	if _core:
		_core.material_override = Voxel.material(eye_color, true)
	for eye in _eyes:
		eye.material_override = Voxel.material(eye_color, true)
