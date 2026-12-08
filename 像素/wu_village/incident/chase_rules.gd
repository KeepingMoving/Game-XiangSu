extends RefCounted

const Tuning = preload("res://wu_village/session/village_tuning.gd")
enum Phase { IDLE, CHASE, SEARCH }

var phase := Phase.IDLE
var tuning: Tuning
var _contact := 0.0
var _lost := 0.0
var _search := 0.0


func _init(values: Tuning = null) -> void:
	tuning = values if values != null else Tuning.new()


func start() -> void:
	stop()
	phase = Phase.CHASE


func stop() -> void:
	phase = Phase.IDLE
	_contact = 0.0
	_lost = 0.0
	_search = 0.0


func resume_search() -> void:
	stop()
	phase = Phase.SEARCH


func advance(delta: float, visible: bool, distance: float, route_failed := false) -> StringName:
	if phase == Phase.IDLE:
		return &""
	if phase == Phase.SEARCH:
		if visible and not route_failed:
			start()
			return &"chasing"
		_search += delta
		if _search >= tuning.search_seconds:
			stop()
			return &"escaped"
		return &""
	_contact = _contact + delta if visible and distance <= tuning.catch_distance else 0.0
	if _contact >= tuning.catch_seconds:
		stop()
		return &"captured"
	_lost = _lost + delta if not visible and distance > tuning.lost_distance else 0.0
	if route_failed or _lost >= tuning.lost_seconds:
		phase = Phase.SEARCH
		_search = 0.0
		return &"searching"
	return &""
