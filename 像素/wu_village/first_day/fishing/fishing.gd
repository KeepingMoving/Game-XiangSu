extends "res://wu_village/first_day/morning_activity.gd"

const Catalog := preload("res://wu_village/first_day/fishing/river_catch.gd")
const ShoreLife := preload("res://wu_village/first_day/fishing/shore_life.gd")
const Catch = Catalog.Kind
const REACTION_AT := 1.0
const DECISION_AT := 1.25

enum Stage { OFFER, AIM, CAST, REEL, LANDED, FINISHED }
enum Outcome { OPEN, DRIED, EXAMINED, RELEASED, EMPTY }

@export var close_minute: int = 11 * 60
@export_range(0.3, 2.0, 0.05) var cast_seconds: float = 0.70
@export_range(0.3, 4.0, 0.05) var settle_seconds: float = 0.90
@export_range(3.0, 10.0, 0.1) var handback_distance: float = 5.6
@export_group("控钩")
## Half the width of the moving band as a fraction of the entire track.
@export_range(0.08, 0.16, 0.01) var band_half_width := 0.14
## Seconds for a full metre of progress, if the hook stays inside or outside the band.
@export_range(4.0, 12.0, 0.1) var fill_seconds := 8.0
@export_range(4.0, 15.0, 0.1) var slip_seconds := 8.0

@onready var _borrow: Marker3D = $BorrowRod
@onready var _shallow_cast: Marker3D = $ShallowCast
@onready var _far_cast: Marker3D = $MoonCast
@onready var _reeds: Marker3D = $ShallowWater
@onready var _open_water: Marker3D = $MoonWater
@onready var _rock: Marker3D = $ShoeRock
@onready var _fisher: MeshInstance3D = $Jianguo
@onready var _fisher_seat := _fisher.transform
@onready var _shore: ShoreLife = $ShoreLife
@onready var _rod := $RodAndLine
@onready var _angling_camera: Camera3D = $AnglingCamera

var stage := Stage.OFFER
var catch_kind := Catch.NONE
var player_finished := false
var catch_rng := RandomNumberGenerator.new()
var _current_rng := RandomNumberGenerator.new()
var _outcome := Outcome.OPEN
var _first_record := ""
var _last_record := ""
var _may_borrow_again := false
var _drying_count := 0
var _minute := 480
var _time := 0.0
var _stage_time := 0.0
var _visitor := Vector3.ZERO
var _cast_origin := Vector3.ZERO
var _target := Vector3.ZERO
var _hook_held := false
var _hook_height := 0.5
var _hook_velocity := 0.0
var _band_center := 0.5
var _progress := 0.35
var _phase := 0.0
var _exploration_camera: Camera3D
var _catch_actor: Node3D
var _reacted := false


func _ready() -> void:
	catch_rng.randomize()
	_current_rng.randomize()
	_target = _reeds.position
	_pose()


func is_reeling() -> bool:
	return stage == Stage.REEL


func is_angling() -> bool:
	return stage != Stage.OFFER and stage != Stage.FINISHED


func revealed_model() -> Node3D:
	return _catch_actor if stage == Stage.LANDED else null


func set_hook_held(held: bool) -> void:
	_hook_held = held and is_reeling()


func reel_state() -> Dictionary:
	if not is_reeling():
		return {}
	return {"hook": _hook_height, "center": _band_center, "half_width": band_half_width,
			"progress": _progress, "in_band": _in_band()}


func _in_band() -> bool:
	return absf(_hook_height - _band_center) <= band_half_width


func tick_activity(delta: float, minute: int, at: Vector3) -> void:
	_minute = minute
	_visitor = to_local(at)
	_time = fmod(_time + delta, 86400.0)
	_stage_time += delta
	if stage != Stage.FINISHED:
		if minute >= close_minute or (stage != Stage.OFFER and not _near_bank(_visitor)):
			_hand_back(_near_bank(_visitor))
		elif stage == Stage.CAST and _stage_time >= cast_seconds + settle_seconds:
			_start_reeling()
		elif is_reeling():
			_track_hook(delta)
		elif stage == Stage.LANDED and _stage_time >= REACTION_AT and not _reacted:
			_reacted = true
			feedback.emit(Catalog.ENTRIES[catch_kind].reaction)
	_shore.tick_angler(_fisher, _fisher_seat, delta, catch_kind, stage == Stage.LANDED,
			stage == Stage.FINISHED and _minute >= 720)
	_pose()
	if stage == Stage.FINISHED and (_stage_time >= 1.0 or not _near_bank(_visitor)):
		_restore_camera()


func _start_reeling() -> void:
	_enter(Stage.REEL)
	_phase = _current_rng.randf_range(0.0, TAU)
	_hook_height = 0.5
	_band_center = 0.5
	_hook_velocity = 0.0
	_progress = 0.35
	feedback.emit("浮子猛地一沉。按住升钩，松手降钩，跟住右边的水纹。")


func _track_hook(delta: float) -> void:
	var goal_velocity := 0.76 if _hook_held else -0.68
	_hook_velocity = move_toward(_hook_velocity, goal_velocity, 3.5 * delta)
	_hook_height = clampf(_hook_height + _hook_velocity * delta, 0, 1)
	# Water movement is independent of both the cast site and what will come out.
	_band_center = 0.5 + 0.22 * sin(_stage_time * 0.94) + 0.11 * sin(_stage_time * 1.52 + _phase) * smoothstep(0, 0.9, _stage_time)
	var rate := 1.0 / fill_seconds if _in_band() else -1.0 / slip_seconds
	_progress = clampf(_progress + delta * rate, 0, 1)
	if _progress >= 1.0:
		catch_kind = Catalog.POOL[catch_rng.randi_range(0, Catalog.POOL.size() - 1)]
		_catch_actor = get_node(Catalog.ENTRIES[catch_kind].model)
		_reacted = false
		_enter(Stage.LANDED)
		feedback.emit("%s！%s" % [Catalog.ENTRIES[catch_kind].name, Catalog.ENTRIES[catch_kind].reveal])
	elif _progress <= 0.0:
		_enter(Stage.AIM)
		feedback.emit("竿尖弹直了，谁也没看清水底是什么。面盆里还有饵，再抛一竿。")


func primary(at: Vector3) -> void:
	if primary_hint(at).is_empty():
		return
	_visitor = to_local(at)
	match stage:
		Stage.OFFER:
			_borrow_rod()
		Stage.AIM:
			_target = _cast_water(_visitor).position
			_cast_origin = _player_hand()
			_enter(Stage.CAST)
			feedback.emit("面饵落水，红漂站稳了就等它咬。")
		Stage.LANDED:
			_finish(Outcome.DRIED if catch_kind == Catch.SANDAL else Outcome.EXAMINED, true, true)
		Stage.FINISHED:
			feedback.emit(_bank_observation())
	_pose()


func secondary(at: Vector3) -> void:
	if secondary_hint(at).is_empty():
		return
	_visitor = to_local(at)
	if stage == Stage.FINISHED:
		_borrow_rod()
	elif stage == Stage.LANDED:
		_finish(Outcome.RELEASED, true, true)
	elif stage == Stage.OFFER or _at_gear(_visitor) or stage == Stage.AIM:
		_hand_back(true)
	else:
		_enter(Stage.AIM)
		feedback.emit("你收回空钩。建国递了团新饵，还能再抛。")
	_pose()


func primary_hint(at: Vector3) -> String:
	var p := to_local(at)
	match stage:
		Stage.OFFER:
			return "借建国的竿" if _near(p, _borrow.position, 1.70) else ""
		Stage.AIM:
			if _cast_water(p) != null:
				return "向河里抛竿"
		Stage.REEL:
			return "控钩" if _near_bank(p) else ""
		Stage.LANDED:
			if _near_bank(p) and _stage_time >= DECISION_AT:
				return Catalog.ENTRIES[catch_kind].action
		Stage.FINISHED:
			if _near(p, _borrow.position, 2.1) or _near(p, _rock.position, 2.0):
				return "看岸边的痕迹"
	return ""


func secondary_hint(at: Vector3) -> String:
	var p := to_local(at)
	if not _near_bank(p):
		return ""
	if stage == Stage.FINISHED:
		return "再借竿钓一回" if _may_borrow_again and _minute < close_minute and _near(p, _borrow.position, 1.7) else ""
	if stage == Stage.OFFER:
		return "今早不钓" if _near(p, _borrow.position, 1.70) else ""
	if stage == Stage.LANDED:
		return "松钩放回河里" if _stage_time >= DECISION_AT else ""
	if _at_gear(p) or stage == Stage.AIM:
		return "把竿交还建国"
	return "收回空钩重抛"


func objective() -> String:
	match stage:
		Stage.OFFER: return "北边大河 · 沿北巷到河岸，找吴建国借竿"
		Stage.AIM: return "走到岸沿，朝河里抛竿"
		Stage.CAST: return "等咬钩 · 留意红漂"
		Stage.REEL: return "控钩 · 按住上升，松手下降，跟住水纹"
		Stage.LANDED: return "上岸了 · %s" % Catalog.ENTRIES[catch_kind].name
		Stage.FINISHED: return _bank_observation()
	return ""


func waypoint() -> Vector3:
	match stage:
		Stage.AIM:
			return _far_cast.global_position if _visitor.distance_squared_to(_far_cast.position) < _visitor.distance_squared_to(_shallow_cast.position) else _shallow_cast.global_position
		Stage.CAST, Stage.REEL: return to_global(_target)
		Stage.LANDED: return _rock.global_position
		Stage.FINISHED: return _rock.global_position if _outcome == Outcome.DRIED else _borrow.global_position
	return _borrow.global_position


func is_finished() -> bool:
	return not _first_record.is_empty()


func result_text() -> String:
	return _first_record


func _bank_observation() -> String:
	var on_stone := "岸石上空着。" if _drying_count == 0 else "岸石上晾着 %d 只旧拖鞋。" % _drying_count
	if _outcome == Outcome.DRIED:
		return on_stone + "刚添的那只，鞋跟还在滴水。"
	return on_stone + _last_record


func _outcome_text(by_player: bool) -> String:
	match _outcome:
		Outcome.DRIED:
			return "你捞起的旧拖鞋倒扣在岸石上，滴着河水。" if by_player else "建国捞起一只湿拖鞋，倒扣在岸石上。"
		Outcome.EXAMINED:
			return ("你" if by_player else "建国") + str(Catalog.ENTRIES[catch_kind].kept)
		Outcome.RELEASED:
			return "你在网边松钩，把%s放回了大河。" % Catalog.ENTRIES[catch_kind].name
		Outcome.EMPTY:
			return "建国收回空钩，把剩下的面饵扣进小罐。"
	return ""


func _borrow_rod() -> void:
	catch_kind = Catch.NONE
	_catch_actor = null
	_outcome = Outcome.OPEN
	_enter(Stage.AIM)
	_take_camera()
	feedback.emit("建国给钩上补了一团面饵：“再试试，还有的是工夫。”" if is_finished()
			else "吴建国把竿塞给你：“葱花都切好了。你试试，比我手稳。”")


func _hand_back(announce: bool) -> void:
	if stage == Stage.OFFER:
		# Jianguo has been fishing on his own all morning.
		catch_kind = Catch.SANDAL
		_finish(Outcome.DRIED, false, announce)
	elif stage == Stage.LANDED:
		_finish(Outcome.DRIED if catch_kind == Catch.SANDAL else Outcome.EXAMINED, false, announce)
	else:
		_finish(Outcome.EMPTY, false, announce)


func _finish(outcome: Outcome, by_player: bool, announce: bool) -> void:
	_outcome = outcome
	_last_record = _outcome_text(by_player)
	if not is_finished():
		_first_record = _last_record
		player_finished = by_player
	_may_borrow_again = by_player
	if outcome == Outcome.DRIED:
		_dry_shoe()
	elif outcome == Outcome.EXAMINED and _is_table_fish():
		_shore.stow_fish(_catch_actor as MeshInstance3D)
	_enter(Stage.FINISHED)
	if announce:
		feedback.emit(_last_record)


func _dry_shoe() -> void:
	# Landed shoes remain on this stone even while the player casts a new, unknown line.
	var shoe := MeshInstance3D.new()
	shoe.name = "DryingSandal%d" % (_drying_count + 1)
	shoe.mesh = $Sandal.mesh
	_rock.add_child(shoe)
	var column := _drying_count % 3
	var layer := floorf(_drying_count / 3.0)
	shoe.position = Vector3(column * 0.22, 0.16 + layer * 0.08, column * -0.03)
	shoe.rotation = Vector3(0, -0.60 + column * 0.12, PI)
	_drying_count += 1


func _is_table_fish() -> bool:
	return catch_kind == Catch.CRUCIAN or catch_kind == Catch.CATFISH


func _enter(next: Stage) -> void:
	stage = next
	_stage_time = 0.0
	_hook_held = false


func _near_bank(p: Vector3) -> bool:
	return _near(p, _shallow_cast.position.lerp(_far_cast.position, 0.5), handback_distance)


func _near(p: Vector3, spot: Vector3, radius: float) -> bool:
	return absf(p.y - spot.y) < 2.6 and Vector2(p.x - spot.x, p.z - spot.z).length_squared() <= radius * radius


func _at_gear(p: Vector3) -> bool:
	return _near(p, _borrow.position, 1.05)


func _cast_water(p: Vector3) -> Marker3D:
	if _near(p, _shallow_cast.position, 1.02):
		return _reeds
	if _near(p, _far_cast.position, 1.02):
		return _open_water
	return null


func _player_hand() -> Vector3:
	if is_instance_valid(hand_socket):
		return to_local(hand_socket.global_position)
	return _visitor + Vector3(0.23, 1.05, -0.16)


func _pose() -> void:
	var hand := _fisher.position + Vector3(0.22, 0.94, -0.16)
	if is_angling():
		hand = _player_hand()
	var hook := _reeds.position
	var tilt := sin(_time * 1.6) * 0.07
	var bend := 0.03
	var slack := 0.13
	var water := _cast_water(_visitor)
	$CastMark.visible = stage == Stage.AIM and water != null
	if $CastMark.visible:
		$CastMark.position = water.position
		$CastMark.scale = Vector3.ONE * (1.2 + sin(_time * 3.1) * 0.12)
	var landing := _rock.position + Vector3(-0.49, 0.56, -0.51)
	match stage:
		Stage.AIM:
			hook = hand + Vector3(0.22, -0.52, -0.45)
		Stage.CAST:
			var flight := clampf(_stage_time / cast_seconds, 0, 1)
			hook = _cast_origin.lerp(_target, flight) + Vector3.UP * sin(flight * PI) * 1.24
		Stage.REEL:
			hook = _target.lerp(landing, _progress * 0.53)
			hook.y = _target.y + sin(_time * 3.8) * 0.06
			hook.x += sin(_time * 2.4) * 0.14
			tilt = -0.48 - absf(sin(_time * 2.3)) * 0.18
			bend = 0.25 + (1.0 - _hook_height) * 0.30
		Stage.LANDED:
			hook = landing + Vector3.UP * (0.11 * sin(_time * 2.6))
			bend = 0.78
		Stage.FINISHED:
			hook = hand + Vector3(0.31, -0.43, -0.82)
	_rod.pose(hand, hook, bend, slack, tilt)
	_rod.cork.visible = stage != Stage.LANDED and stage != Stage.FINISHED
	$Moon.visible = catch_kind == Catch.RAY and stage == Stage.LANDED
	var leaving := stage == Stage.FINISHED and _stage_time < 0.90 and _outcome in [Outcome.EXAMINED, Outcome.RELEASED]
	_shore.display(_catch_actor if stage == Stage.LANDED or leaving else null, catch_kind,
			landing, _stage_time, leaving, _outcome == Outcome.EXAMINED and _is_table_fish())
	_pose_net(landing, leaving)
	if stage == Stage.FINISHED and _minute >= 720:
		_rod.pose(Vector3(-1.89, 0.10, 1.36), Vector3(-0.35, 0.10, 1.36), 0.30, 0.29, 0.0)


func _pose_net(landing: Vector3, leaving: bool) -> void:
	var net := $Net as MeshInstance3D
	net.rotation = Vector3.ZERO
	if stage != Stage.LANDED and not leaving:
		net.position = Vector3(-1.39, 0.10, 0.89)
		return
	net.position = landing + Vector3(0, -0.16, 0.25)
	var reach := smoothstep(0.05, 0.75, _stage_time)
	if catch_kind == Catch.LANTERN_JELLY and leaving and _outcome == Outcome.EXAMINED:
		net.position.y += 1.05 * sin(PI * reach)
		net.rotation.z = -0.78 * sin(PI * reach)
	elif catch_kind == Catch.CATFISH:
		net.position.x += 0.17 * sin(_time * 3.8)
		net.rotation.z = -0.36 * reach
	elif catch_kind == Catch.PARASOL_CRAB:
		net.position.x += 0.37 * reach
		net.rotation.z = 0.42 * reach


func _take_camera() -> void:
	var active := get_viewport().get_camera_3d()
	if active and active != _angling_camera:
		_exploration_camera = active
		_angling_camera.make_current()


func _restore_camera() -> void:
	if is_instance_valid(_exploration_camera) and _exploration_camera.is_inside_tree() and _angling_camera.current:
		_exploration_camera.make_current()
	_exploration_camera = null


func _exit_tree() -> void:
	_restore_camera()
