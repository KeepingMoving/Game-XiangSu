extends RefCounted

const DEFAULT_PATH := "user://wu_village_profile.json"
const FORMAT_VERSION := 1
const VOUCHER_JOBS: Array[StringName] = [&"west_field", &"first_catch", &"bean_sign"]
const MARKET_FARE := 1
const SENSITIVITY_MIN := 0.5
const SENSITIVITY_MAX := 2.0

var muted: bool:
	get:
		return _muted
var sensitivity: float:
	get:
		return _sensitivity
var volume: float:
	get:
		return _volume
var effect_volume: float:
	get:
		return _effect_volume
var low_quality: bool:
	get:
		return _low_quality
var fullscreen: bool:
	get:
		return _fullscreen
var reduced_motion: bool:
	get:
		return _reduced_motion
var rules: Array[StringName]:
	get:
		return _rules.duplicate()
var incidents: Array[StringName]:
	get:
		return _incidents.duplicate()
var endings: Array[StringName]:
	get:
		return _endings.duplicate()

var _path: String
var _muted := false
var _sensitivity := 1.0
var _volume := 1.0
var _effect_volume := 1.0
var _low_quality := false
var _fullscreen := false
var _reduced_motion := false
var _rules: Array[StringName] = []
var _incidents: Array[StringName] = []
var _endings: Array[StringName] = []
var _voucher_jobs: Array[StringName] = []
var market_pass := false
var vouchers: int:
	get:
		return maxi(0, _voucher_jobs.size() - (MARKET_FARE if market_pass else 0))


func _init(path: String = DEFAULT_PATH) -> void:
	_path = path
	if _path.is_empty():
		return

	var data := _read_profile(_path)
	if data.is_empty():
		data = _read_profile(_path + ".bak")
	if data.is_empty():
		return

	_muted = _bool_preference(data.get("muted"), _muted)
	_sensitivity = _bounded_number(data.get("sensitivity"), _sensitivity,
		SENSITIVITY_MIN, SENSITIVITY_MAX)
	_volume = _bounded_number(data.get("volume"), _volume, 0.0, 1.0)
	_effect_volume = _bounded_number(data.get("effect_volume"), _effect_volume, 0.0, 1.0)
	_low_quality = _bool_preference(data.get("low_quality"), _low_quality)
	_fullscreen = _bool_preference(data.get("fullscreen"), _fullscreen)
	_reduced_motion = _bool_preference(data.get("reduced_motion"), _reduced_motion)
	_rules = _read_ids(data.get("rules"))
	_incidents = _read_ids(data.get("incidents"))
	_endings = _read_ids(data.get("endings"))
	for job: StringName in _read_ids(data.get("voucher_jobs")):
		if VOUCHER_JOBS.has(job):
			_voucher_jobs.append(job)
	market_pass = _bool_preference(data.get("market_pass"), false)


func reward_village_job(job: StringName) -> bool:
	if not VOUCHER_JOBS.has(job) or _voucher_jobs.has(job):
		return false
	_voucher_jobs.append(job)
	_save()
	return true


func buy_market_pass() -> bool:
	if market_pass or vouchers < MARKET_FARE:
		return false
	market_pass = true
	_save()
	return true


func set_preferences(muted_value: bool, sensitivity_value: float, volume_value: Variant = null,
		fullscreen_value: Variant = null, reduced_motion_value: Variant = null,
		effect_volume_value: Variant = null, low_quality_value: Variant = null) -> void:
	var new_sensitivity := _bounded_number(sensitivity_value, _sensitivity,
		SENSITIVITY_MIN, SENSITIVITY_MAX)
	var new_volume := _bounded_number(volume_value, _volume, 0.0, 1.0)
	var new_effect_volume := _bounded_number(effect_volume_value, _effect_volume, 0.0, 1.0)
	var new_low_quality := _bool_preference(low_quality_value, _low_quality)
	var new_fullscreen := _bool_preference(fullscreen_value, _fullscreen)
	var new_reduced_motion := _bool_preference(reduced_motion_value, _reduced_motion)
	if _muted == muted_value and _sensitivity == new_sensitivity and _volume == new_volume \
			and _fullscreen == new_fullscreen and _reduced_motion == new_reduced_motion \
			and _effect_volume == new_effect_volume and _low_quality == new_low_quality:
		return

	_muted = muted_value
	_sensitivity = new_sensitivity
	_volume = new_volume
	_effect_volume = new_effect_volume
	_low_quality = new_low_quality
	_fullscreen = new_fullscreen
	_reduced_motion = new_reduced_motion
	_save()


func remember_rule(id: StringName) -> void:
	_remember(_rules, id)


func remember_incident(id: StringName) -> void:
	_remember(_incidents, id)


func remember_ending(id: StringName) -> void:
	_remember(_endings, id)


func _remember(entries: Array[StringName], id: StringName) -> void:
	if id.is_empty() or entries.has(id):
		return
	entries.append(id)
	_save()


func _save() -> void:
	if _path.is_empty():
		return

	var temp_path := _path + ".tmp"
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		push_warning("吴家村档案无法打开临时文件（%s）" % error_string(FileAccess.get_open_error()))
		return

	var data := {
		"version": FORMAT_VERSION,
		"muted": _muted,
		"sensitivity": _sensitivity,
		"volume": _volume,
		"effect_volume": _effect_volume,
		"low_quality": _low_quality,
		"fullscreen": _fullscreen,
		"reduced_motion": _reduced_motion,
		"rules": _rules,
		"incidents": _incidents,
		"endings": _endings,
		"voucher_jobs": _voucher_jobs,
		"market_pass": market_pass,
	}
	var stored := file.store_string(JSON.stringify(data))
	file.flush()
	var write_error := file.get_error()
	file.close()
	if not stored or write_error != OK:
		push_warning("吴家村档案无法写入临时文件")
		return

	# Keep the previous valid profile recoverable between the two renames.
	if not _read_profile(_path).is_empty():
		var backup_error := DirAccess.rename_absolute(_path, _path + ".bak")
		if backup_error != OK:
			push_warning("吴家村档案无法保留上一次存档（%s）" % error_string(backup_error))
			return

	var replace_error := DirAccess.rename_absolute(temp_path, _path)
	if replace_error != OK:
		push_warning("吴家村档案无法完成保存（%s）" % error_string(replace_error))


static func _read_profile(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK or not parser.data is Dictionary:
		return {}

	var data: Dictionary = parser.data
	var version: Variant = data.get("version")
	if (version is float or version is int) and float(version) == float(FORMAT_VERSION):
		return data
	return {}


static func _read_ids(value: Variant) -> Array[StringName]:
	var entries: Array[StringName] = []
	if value is Array:
		for entry: Variant in value:
			if entry is String and not entry.is_empty():
				var id := StringName(entry)
				if not entries.has(id):
					entries.append(id)
	return entries


static func _bool_preference(value: Variant, fallback: bool) -> bool:
	return value if value is bool else fallback


static func _bounded_number(value: Variant, fallback: float, lower: float, upper: float) -> float:
	if value is int or value is float:
		var number := float(value)
		if is_finite(number):
			return clampf(number, lower, upper)
	return fallback
