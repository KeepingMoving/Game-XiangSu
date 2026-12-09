extends "res://wu_village/first_day/morning_activity.gd"

enum Stage { OFFER, AIM, CAST, DRIFT, PROBED, SNAG, FINISHED }
enum Catch { NONE, SANDAL, RAY }

@export var close_minute: int = 11 * 60
@export_range(0.3, 2.0, 0.05) var cast_seconds: float = 0.70
@export_range(0.3, 4.0, 0.05) var settle_seconds: float = 0.90
@export_range(3.0, 10.0, 0.1) var handback_distance: float = 5.6

@onready var _borrow: Marker3D = $BorrowRod
@onready var _shallow_cast: Marker3D = $ShallowCast
@onready var _moon_cast: Marker3D = $MoonCast
@onready var _stone: Marker3D = $ReleaseStone
@onready var _rock: Marker3D = $ShoeRock
@onready var _reeds: Marker3D = $ShallowWater
@onready var _seam: Marker3D = $MoonWater
@onready var _fisher: MeshInstance3D = $Jianguo
@onready var _rod := $RodAndLine
@onready var _angling_camera: Camera3D = $AnglingCamera

var stage := Stage.OFFER
var catch_kind := Catch.NONE
var player_finished := false
var _time := 0.0
var _stage_time := 0.0
var _minute := 480
var _visitor := Vector3.ZERO
var _cast_origin := Vector3.ZERO
var _last_float := Vector3.ZERO
var _finish_origin := Vector3.ZERO
var _exploration_camera: Camera3D


func _ready() -> void:
	_last_float = _reeds.position
	_pose()


func tick_activity(delta: float, minute: int, at: Vector3) -> void:
	_minute = minute
	_visitor = to_local(at)
	_time = fmod(_time + delta, 86400.0)
	_stage_time += delta
	if not is_finished():
		if minute >= close_minute:
			_finish(false, _near_bank(_visitor))
		elif stage != Stage.OFFER and not _near_bank(_visitor):
			_finish(false, true)
		elif stage == Stage.CAST and _stage_time >= cast_seconds + settle_seconds:
			_enter(Stage.DRIFT)
	_pose()
	_frame_bank()


func primary(at: Vector3) -> void:
	if primary_hint(at).is_empty():
		return
	_visitor = to_local(at)
	match stage:
		Stage.OFFER:
			_enter(Stage.AIM)
			_take_camera()
			feedback.emit("吴建国把面饵捏上钩：“家里葱都切好了。就差一条这么大的。”")
		Stage.AIM:
			catch_kind = _cast_choice(_visitor)
			_cast_origin = _player_hand()
			_enter(Stage.CAST)
			feedback.emit("面饵落水。等漂站稳，看它先往哪儿动。")
		Stage.DRIFT:
			if catch_kind == Catch.SANDAL:
				_enter(Stage.PROBED)
				feedback.emit("轻提一寸，黑鞋袢露了头。鞋尖顶着苇茎，右手边的浅石旁没有草。")
			else:
				_enter(Stage.SNAG)
				feedback.emit("竿梢弯下，水里的月牙也窄了。线兜在尾叉上，越收越紧。")
		Stage.PROBED:
			if _at_stone(_visitor):
				_finish(true, true)
			else:
				_enter(Stage.SNAG)
				feedback.emit("鞋尖抵住苇根，整根竿梢弯了下来。先送出一点线。")
		Stage.FINISHED:
			feedback.emit(result_text())
	_pose()
	_frame_bank()


func secondary(at: Vector3) -> void:
	if secondary_hint(at).is_empty():
		return
	_visitor = to_local(at)
	if stage == Stage.OFFER or _at_gear(_visitor):
		_finish(false, true)
	elif catch_kind == Catch.SANDAL:
		if stage == Stage.DRIFT:
			_enter(Stage.SNAG)
			feedback.emit("竿一拔，旧拖鞋翻出黑底，鞋袢却勒紧了苇根。")
		elif stage == Stage.SNAG:
			_enter(Stage.PROBED)
			feedback.emit("线一松，草弹开了。带着鞋往右侧浅石走，那儿能下抄网。")
	elif catch_kind == Catch.RAY:
		if _at_stone(_visitor):
			_finish(true, true)
		else:
			_enter(Stage.DRIFT)
			feedback.emit("松了点线，尾叉还横着。右侧浅石和水里的月牙在一边。")
	_pose()
	_frame_bank()


func primary_hint(at: Vector3) -> String:
	var p := to_local(at)
	match stage:
		Stage.OFFER:
			return "借建国的竿" if _near(p, _borrow.position, 1.70) else ""
		Stage.AIM:
			match _cast_choice(p):
				Catch.SANDAL: return "向芦根抛竿"
				Catch.RAY: return "向月影抛竿"
		Stage.DRIFT:
			if _near_bank(p):
				return "轻提试漂" if catch_kind == Catch.SANDAL else "收紧钓线"
		Stage.PROBED:
			if _near_bank(p):
				return "侧带抄鞋" if _at_stone(p) else "原地提竿"
		Stage.FINISHED:
			return "看岸边的痕迹" if _near(p, _borrow.position, 2.1) or _at_stone(p) else ""
	return ""


func secondary_hint(at: Vector3) -> String:
	var p := to_local(at)
	if not _near_bank(p) or is_finished():
		return ""
	if stage == Stage.OFFER:
		return "陪建国看漂" if _near(p, _borrow.position, 1.70) else ""
	if _at_gear(p):
		return "把竿交还建国"
	if stage == Stage.DRIFT:
		return "猛提收线" if catch_kind == Catch.SANDAL else "压竿送线"
	if stage == Stage.SNAG:
		return "降竿松线"
	return ""


func objective() -> String:
	match stage:
		Stage.OFFER: return "后山鱼塘 · 顺北岔到塘岸，找吴建国借竿"
		Stage.AIM: return "选落点 · 沿岸走，左边是芦根，右边是月影"
		Stage.CAST: return "等漂站稳 · 留意线往哪边走"
		Stage.DRIFT:
			return "读漂 · 草边的漂歪了，风停它也停" if catch_kind == Catch.SANDAL else "月影横漂 · 看尾叉与亮缝，沿岸找角度"
		Stage.SNAG:
			return "鞋尖挂苇 · 降竿给线留点余量" if catch_kind == Catch.SANDAL else "月牙收窄 · 往右侧浅石换位，压竿送线"
		Stage.PROBED: return "鞋尖顶着草 · 横移到右侧浅石，再用网托起"
		Stage.FINISHED: return result_text()
	return ""


func waypoint() -> Vector3:
	match stage:
		Stage.AIM:
			return _moon_cast.global_position if _visitor.x > -0.1 else _shallow_cast.global_position
		Stage.PROBED, Stage.SNAG: return _stone.global_position
		Stage.DRIFT, Stage.CAST:
			return _seam.global_position if catch_kind == Catch.RAY else _reeds.global_position
		Stage.FINISHED:
			return _rock.global_position if catch_kind == Catch.SANDAL else _seam.global_position
	return _borrow.global_position


func is_finished() -> bool:
	return stage == Stage.FINISHED


func result_text() -> String:
	if not is_finished():
		return ""
	if catch_kind == Catch.RAY:
		return "你亲手放了影鳐，塘里只照着白天。" if player_finished else "建国放了影鳐，钩回来了，锅还是空的。"
	return "你捞起旧拖鞋，倒扣在岸石上。" if player_finished else "建国捞了只旧拖鞋，在岸石上晾着。"


func _near_bank(p: Vector3) -> bool:
	return _near(p, Vector3(0, 0, 0.70), handback_distance)


func _near(p: Vector3, spot: Vector3, radius: float) -> bool:
	return absf(p.y - spot.y) < 2.6 and Vector2(p.x - spot.x, p.z - spot.z).length_squared() <= radius * radius


func _at_gear(p: Vector3) -> bool:
	return _near(p, Vector3(-2.32, 0, 1.23), 0.70)


func _at_stone(p: Vector3) -> bool:
	return _near(p, _stone.position, 0.91)


func _cast_choice(p: Vector3) -> Catch:
	if _near(p, _shallow_cast.position, 1.02):
		return Catch.SANDAL
	if _near(p, _moon_cast.position, 0.95):
		return Catch.RAY
	return Catch.NONE


func _enter(next: Stage) -> void:
	stage = next
	_stage_time = 0.0


func _finish(by_player: bool, announce: bool) -> void:
	if is_finished():
		return
	if catch_kind == Catch.NONE:
		catch_kind = Catch.SANDAL
	_finish_origin = _last_float
	player_finished = by_player
	_enter(Stage.FINISHED)
	if announce:
		feedback.emit(result_text())


func _player_hand() -> Vector3:
	if is_instance_valid(hand_socket):
		return to_local(hand_socket.global_position)
	return _visitor + Vector3(0.23, 1.05, -0.16)


func _pose() -> void:
	var hand := _fisher.position + Vector3(0.22, 0.94, -0.16)
	var hook := _reeds.position
	var tilt := sin(_time * 1.6) * 0.07
	var bend := 0.03
	var slack := 0.1
	var angling := stage != Stage.OFFER and not is_finished()
	var hooked_ray := catch_kind == Catch.RAY
	var cast_target := _seam.position if hooked_ray else _reeds.position
	$CastMark.visible = stage == Stage.AIM and _cast_choice(_visitor) != Catch.NONE
	if angling:
		hand = _player_hand()
		var drift := Vector3(sin(_time * 1.4) * 0.13, sin(_time * 2.7) * 0.035, 0)
		if stage == Stage.AIM:
			var potential := _cast_choice(_visitor)
			hook = hand + Vector3(0.22, -0.52, -0.45)
			$CastMark.position = _seam.position if potential == Catch.RAY else _reeds.position
			$CastMark.scale = Vector3.ONE * (1.2 + sin(_time * 3.1) * 0.12)
		elif stage == Stage.CAST:
			var flight := clampf(_stage_time / cast_seconds, 0, 1)
			hook = _cast_origin.lerp(cast_target, flight) + Vector3.UP * sin(flight * PI) * 1.24
			tilt *= 1.0 - flight
		else:
			hook = cast_target + drift
			if hooked_ray:
				hook.x += sin(_time * 1.7) * 0.40
				tilt = -0.71
			else:
				tilt = -0.32 - absf(sin(_time * 1.4)) * 0.22
				if stage == Stage.PROBED:
					var sideways := clampf((_visitor.x - _shallow_cast.position.x) / 2.9, 0, 1)
					hook = hook.lerp(_rock.position + Vector3(-0.15, -0.07, -0.47), sideways * 0.78)
					hook.y += 0.14
			bend = 1.0 if stage == Stage.SNAG else 0.20
			slack = 0.48 if stage == Stage.PROBED else 0.10
	var retire := clampf(_stage_time / 1.05, 0, 1) if is_finished() else 0.0
	if is_finished():
		var landing := _seam.position if hooked_ray else _rock.position
		hook = _finish_origin.lerp(landing, retire)
		hook.y += sin(retire * PI) * (0.08 if hooked_ray else 0.42)
		if retire >= 1.0:
			hook = hand + Vector3(0.31, -0.43, -0.82)
	_last_float = hook
	_rod.pose(hand, hook, bend, slack, tilt)
	_rod.cork.visible = not is_finished() or retire < 1.0
	var ray_visible := hooked_ray and (stage == Stage.DRIFT or stage == Stage.SNAG
		or (is_finished() and retire < 1.0))
	$ShadowRay.visible = ray_visible
	if ray_visible:
		var tail := hook - Vector3(0.0, 0.0, 1.48)
		$ShadowRay.position = Vector3(tail.x, 0.20 + sin(_time * 2.3) * 0.04, tail.z)
		$ShadowRay.rotation = Vector3(-0.025, sin(_time * 1.2) * 0.11, sin(_time * 2.3) * 0.06)
		if is_finished():
			$ShadowRay.position.z -= retire * 0.75
			$ShadowRay.scale = Vector3.ONE * (1.0 - retire * 0.96)
	$Moon.visible = not (is_finished() and hooked_ray and retire >= 1.0)
	$Moon.scale.x = (0.47 if stage == Stage.SNAG and hooked_ray else 1.0) * (1.0 + 0.035 * sin(_time * 1.6))
	$Sandal.visible = not hooked_ray and (stage == Stage.PROBED or stage == Stage.SNAG or is_finished())
	if $Sandal.visible:
		$Sandal.position = _rock.position if is_finished() and retire >= 1.0 else hook - Vector3.UP * 0.10
		$Sandal.rotation = Vector3(0.22, -0.60, PI * retire)
		if is_finished() and retire >= 1.0:
			$Sandal.position.y += 0.18
	$Net.position = Vector3(-1.39, 0.10, 0.89)
	if stage == Stage.PROBED and _at_stone(_visitor):
		$Net.position = hook + Vector3(0.0, 0.02, 0.38)
	elif is_finished() and not hooked_ray and retire < 1.0:
		$Net.position = hook + Vector3(0.0, 0.0, 0.35)
	# He shifts his seat toward the reeds after the catch, then puts the rod away for lunch.
	if is_finished():
		_fisher.position.z = lerpf(0.57, 0.13, retire)
		if _minute >= 720:
			_fisher.position = Vector3(-2.54, -0.24, 0.20)
			_rod.pose(Vector3(-1.89, 0.10, 1.36), Vector3(-0.35, 0.10, 1.36), 0.30, 0.29, 0.0)


func _take_camera() -> void:
	var active := get_viewport().get_camera_3d()
	if active and active != _angling_camera:
		_exploration_camera = active
		_frame_bank()
		_angling_camera.make_current()


func _frame_bank() -> void:
	if not is_instance_valid(_exploration_camera):
		return
	if is_finished() and (_stage_time >= 1.15 or not _near_bank(_visitor)):
		_restore_camera()
		return
	# Keep exploration yaw so moving along the bank still follows the same stick directions.
	# The higher pitch clears the tourist's shoulders and keeps the float and his rod hand visible.
	var near_water := _last_float
	if stage == Stage.AIM:
		near_water = (_seam.position if _cast_choice(_visitor) == Catch.RAY else _reeds.position)
	var focus := _visitor.lerp(near_water, 0.46)
	focus.y = 0.40
	var behind := global_basis.inverse() * _exploration_camera.global_basis.z
	behind.y = 0.0
	var view_at := focus + behind.normalized() * 3.15 + Vector3.UP * 3.9
	# Roofs flank this compact terrace; the camera stays in the clear space between them.
	view_at.x = clampf(view_at.x, -2.72, 2.70)
	_angling_camera.look_at_from_position(to_global(view_at), to_global(focus), Vector3.UP)


func _restore_camera() -> void:
	if is_instance_valid(_exploration_camera) and _exploration_camera.is_inside_tree():
		_exploration_camera.make_current()
	_exploration_camera = null


func _exit_tree() -> void:
	_restore_camera()
