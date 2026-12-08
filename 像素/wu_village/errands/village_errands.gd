extends RefCounted

const CARGO_POINTS: Array[StringName] = [&"cargo_a", &"cargo_b"]
const WORK_POINTS: Array[StringName] = [&"work_a", &"work_b", &"work_c"]
enum Cargo { AVAILABLE, ACTIVE, DELIVERED }
enum Cycle { NONE, PAID, DUTY }

var cargo := Cargo.AVAILABLE
var cycle := Cycle.NONE
var _cargo_seen: Dictionary[StringName, bool] = {}
var _work_seen: Dictionary[StringName, bool] = {}
var _duty_accounts: Array[StringName] = []


func begin_cargo() -> bool:
	if cargo != Cargo.AVAILABLE:
		return false
	cargo = Cargo.ACTIVE
	return true


func cargo_count() -> int:
	return _cargo_seen.size()


func cargo_needed(id: StringName) -> bool:
	return cargo == Cargo.ACTIVE and CARGO_POINTS.has(id) and not _cargo_seen.has(id)


func mark_cargo(id: StringName) -> bool:
	if not cargo_needed(id):
		return false
	_cargo_seen[id] = true
	return true


func cargo_ready() -> bool:
	return cargo == Cargo.ACTIVE and cargo_count() == CARGO_POINTS.size()


func finish_cargo() -> bool:
	if not cargo_ready():
		return false
	cargo = Cargo.DELIVERED
	return true


func begin_cycle(kind: Cycle, owed_accounts: Array[StringName]) -> void:
	cycle = kind
	if cycle == Cycle.DUTY:
		_duty_accounts.assign(owed_accounts)


func work_count() -> int:
	return _work_seen.size()


func work_needed(id: StringName) -> bool:
	return cycle != Cycle.NONE and WORK_POINTS.has(id) and not _work_seen.has(id)


func mark_work(id: StringName) -> bool:
	if not work_needed(id):
		return false
	_work_seen[id] = true
	return true


func work_ready() -> bool:
	return cycle != Cycle.NONE and work_count() == WORK_POINTS.size()


func duty_accounts() -> Array[StringName]:
	return _duty_accounts.duplicate()


func clear_cycle() -> void:
	cycle = Cycle.NONE
	_work_seen.clear()
	_duty_accounts.clear()
