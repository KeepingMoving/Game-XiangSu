extends Node

signal darkness_changed(dark: bool)
signal changed
signal tripped
signal corruption_changed(enabled: bool)
signal restored
var circuits: Dictionary = {}
var overload: float = 0.0
var elapsed: float = 0.0
var level: int = 0
var incense: int = 0
var limit: int = 2
var insured: bool = false
var night: int = 1
var dark_seconds: float = 0.0
var tv_seconds: float = 0.0
var tv_off: float = 0.0

func reset(day: int) -> void:
	night = day
	circuits = {"light":true,"tv":day < 3 or day == 7,"altar":day >= 3 and day < 7}
	overload = 0
	elapsed = 0
	incense = 0
	level = 0
	limit = 3 if day==1 else 2
	insured = day < 3 or day == 7
	dark_seconds = 0
	tv_seconds = 0
	tv_off = 0
	corruption_changed.emit(false)
	darkness_changed.emit(false)
	changed.emit()

func toggle(key: String) -> void:
	if not circuits.has(key):
		return
	circuits[key] = not circuits[key]
	if key == "light":
		darkness_changed.emit(not circuits.light)
	if key == "altar" and not circuits.altar:
		incense = 0
	_check_load()
	changed.emit()

func _check_load() -> void:
	if limit >= 3 or false in circuits.values():
		overload = 0
	elif overload <= 0:
		overload = DeviceAdapter.deadline(4)

func permit_three() -> void:
	limit = 3
	_check_load()

func blackout()->void:
	circuits.light=false
	circuits.tv=false
	circuits.altar=false
	incense=0
	overload=0.
	level=2
	elapsed=DeviceAdapter.deadline(25.)
	corruption_changed.emit(true)
	darkness_changed.emit(true)
	changed.emit()

func bless(reward:bool=true) -> void:
	elapsed = 0.0
	level = 0
	incense = 0
	corruption_changed.emit(false)
	if reward: restored.emit()

func offer() -> bool:
	if not circuits.altar:
		return false
	incense += 1
	if incense < 3:
		return false
	bless()
	return true

func decay_left() -> float:
	return maxf(0,DeviceAdapter.deadline(25)-elapsed)

func tick(dt: float) -> void:
	if overload > 0:
		overload = maxf(0,overload-dt)
		if overload <= 0.00001:
			overload = 0
			tripped.emit()
	dark_seconds = dark_seconds+dt if not circuits.light else 0.0
	if circuits.tv:
		tv_seconds += dt
		tv_off = 0
	else:
		tv_off += dt
	if not insured and not circuits.altar:
		elapsed += dt
		if level < 2 and decay_left() < 0.00001:
			level = 2
			corruption_changed.emit(true)
		elif level == 0 and elapsed >= DeviceAdapter.deadline(12):
			level = 1
