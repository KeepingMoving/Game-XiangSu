extends RefCounted

const PawnProfile := preload("res://pawn/rules/pawn_profile.gd")
const SEALED_BELL_VALUE := 3
const OPEN_BELL_VALUE := 1

var active := false
var run_seed := 0
var has_stamp := false
var dock_open := false
var has_bell := false
var bell_open := false
var has_name := false
var contract_done := false
var last_payout := 0

var _profile := PawnProfile.new()
var wallet: int:
	get: return _profile.wallet
var ever_cleared: bool:
	get: return _profile.ever_cleared
var last_error: String:
	get: return _profile.last_error


func load_profile(path: String = "user://pawn_profile.cfg") -> bool:
	return not active and _profile.load_from(path)


func start_run(seed_value: int = -1) -> bool:
	if active or not _profile.ready:
		return false
	run_seed = randi() if seed_value == -1 else seed_value
	has_stamp = false
	dock_open = false
	has_bell = false
	bell_open = false
	has_name = false
	contract_done = false
	last_payout = 0
	active = true
	return true


func take_stamp() -> bool:
	if not active or has_stamp:
		return false
	has_stamp = true
	return true


func open_dock() -> bool:
	if not active or not has_stamp or dock_open:
		return false
	dock_open = true
	return true


func take_bell() -> bool:
	if not active or has_bell:
		return false
	has_bell = true
	return true


func unseal_bell() -> bool:
	if not active or not has_bell or bell_open:
		return false
	bell_open = true
	return true


func bell_value() -> int:
	if not has_bell:
		return 0
	return OPEN_BELL_VALUE if bell_open else SEALED_BELL_VALUE


func find_name() -> bool:
	if not active or has_name:
		return false
	has_name = true
	return true


func fulfill_contract() -> bool:
	if not active or not has_name or contract_done:
		return false
	if not _profile.commit(0, true):
		return false
	contract_done = true
	return true


func extract() -> bool:
	if not active or not dock_open:
		return false
	var payout := bell_value()
	if not _profile.commit(payout, false):
		return false
	last_payout = payout
	_end_run()
	return true


func fall() -> bool:
	if not active:
		return false
	_end_run()
	return true


func _end_run() -> void:
	active = false
	has_bell = false
	bell_open = false
