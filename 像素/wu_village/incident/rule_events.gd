extends RefCounted

const Run = preload("res://wu_village/session/village_run.gd")
const Tuning = preload("res://wu_village/session/village_tuning.gd")

var warning_center := Vector3.ZERO
var warning_radius := 0.0
var anomaly_seconds := 0.0

var _tuning: Tuning
var _gaze := 0.0
var _dog_cooldown := 0.0
var _chicken_cooldown := 0.0
var _road_cooldown := 0.0
var _duty_seen := false
var _duty_queued := false
var _duty_wait := 0.0
var _ancestor_seconds := 0.0
var _warning_kind: StringName = &""
var _warning_seconds := 0.0


func _init(values: Tuning) -> void:
	_tuning = values


func has_warning() -> bool:
	return _warning_kind != &""


func cancel_warning(state: Run, outcome: StringName = &"pulse_cancelled") -> void:
	match _warning_kind:
		&"dog": state.incident_results[&"e03"] = outcome
		&"duty": state.incident_results[&"e08"] = outcome
	_warning_kind = &""
	_duty_queued = false
	_gaze = 0.0


func request(state: Run, action: StringName, center := Vector3.ZERO) -> StringName:
	if state.reason != &"" or state.heat >= 4:
		return &"unavailable"
	match action:
		&"red_rope":
			if not state.remember_incident(&"e04"):
				return &"event_done"
			state.add_attention(1)
			return &"rope_moved"
		&"ancestor_scroll":
			if not state.remember_incident(&"e05"):
				return &"event_done"
			state.add_attention(1)
			anomaly_seconds = 3.0
			return &"sky_changed"
		&"chicken":
			if has_warning() or _chicken_cooldown > 0.0:
				return &"event_cooldown"
			_chicken_cooldown = _tuning.event_cooldown
			_warn(&"chicken", center, _tuning.chicken_radius)
			return &"chicken_warning"
	return &"unavailable"


func road_boundary(state: Run, entered: bool) -> StringName:
	if not entered or state.elapsed < Run.STATION_CLOSE or state.heat >= 4 or state.reason != &"":
		return &""
	if _road_cooldown > 0.0:
		return &""
	_road_cooldown = 5.0
	state.remember_incident(&"e09")
	return &"road_folded"


func tick(state: Run, delta: float, looking_at_dog: bool, player_at: Vector3,
		dog_at := Vector3.ZERO) -> StringName:
	if state.reason != &"":
		return &""
	anomaly_seconds = maxf(0.0, anomaly_seconds - delta)
	_dog_cooldown = maxf(0.0, _dog_cooldown - delta)
	_chicken_cooldown = maxf(0.0, _chicken_cooldown - delta)
	_road_cooldown = maxf(0.0, _road_cooldown - delta)
	if state.heat >= 3 and not _duty_seen:
		_duty_seen = true
		_duty_queued = true
		_duty_wait = 1.1
	if state.heat >= 4:
		cancel_warning(state)
		if state.ancestor_waiting:
			return &""
		if _ancestor_seconds <= 0.0:
			_ancestor_seconds = _tuning.ancestor_delay
			return &"ancestor_pending"
		_ancestor_seconds -= delta
		if _ancestor_seconds <= 0.00001:
			state.ancestor_waiting = true
			state.remember_incident(&"e10")
			return &"ancestor_meeting"
		return &""
	_ancestor_seconds = 0.0
	if not looking_at_dog or _dog_cooldown > 0.0:
		_gaze = 0.0
	_duty_wait = maxf(0.0, _duty_wait - delta)
	if has_warning():
		_warning_seconds -= delta
		if _warning_seconds <= 0.00001:
			return _resolve_warning(state, player_at)
		return &""
	if _duty_queued and is_zero_approx(_duty_wait):
		_duty_queued = false
		state.remember_incident(&"e08")
		_warn(&"duty", dog_at, _tuning.dog_radius)
		return &"duty_warning"
	if not looking_at_dog or _dog_cooldown > 0.0:
		return &""
	var previous := _gaze
	_gaze += delta
	if _gaze >= 3.0:
		_gaze = 0.0
		_dog_cooldown = _tuning.event_cooldown
		state.remember_incident(&"e03")
		state.add_attention(1)
		_warn(&"dog", dog_at, _tuning.dog_radius)
		return &"dog_warning"
	return &"gaze_warning" if previous < 1.5 and _gaze >= 1.5 else &""


func _warn(kind: StringName, center: Vector3, radius: float) -> void:
	_warning_kind = kind
	_warning_seconds = _tuning.event_windup
	warning_center = center
	warning_radius = radius


func _resolve_warning(state: Run, player_at: Vector3) -> StringName:
	var kind := _warning_kind
	_warning_kind = &""
	var offset := player_at - warning_center
	var hit := Vector2(offset.x, offset.z).length() <= warning_radius
	if kind == &"chicken":
		state.remember_incident(&"e06")
		state.add_attention(1)
	var id := &"e06" if kind == &"chicken" else (&"e03" if kind == &"dog" else &"e08")
	state.incident_results[id] = &"pulse_hit" if hit else &"pulse_dodged"
	return StringName("%s_%s" % [kind, "hit" if hit else "dodged"])
