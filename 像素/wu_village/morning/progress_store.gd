extends RefCounted
## 两个槽各有一份已校验的上一快照。只把完整的临时文件提升为正式存档。

const ROOT := "user://wu_village_v24/morning/"
const VERSION := "WU_MORNING/1"
const MAX_SIZE := 1048576
var _root: String
var _template: Dictionary


func _init(path: String, template: Dictionary) -> void:
	_root = ProjectSettings.globalize_path(path)
	_template = template


func _hash(bytes: PackedByteArray) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(bytes)
	return context.finish().hex_encode()


func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"error": ERR_FILE_NOT_FOUND}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"error": ERR_CANT_OPEN}
	if file.get_length() > MAX_SIZE:
		return {"error": ERR_FILE_CORRUPT}
	var header := file.get_line()
	if header.begins_with("WU_MORNING/") and header != VERSION:
		return {"error": ERR_FILE_UNRECOGNIZED}
	if header != VERSION:
		return {"error": ERR_FILE_CORRUPT}
	var checksum := file.get_line()
	var bytes := file.get_buffer(file.get_length() - file.get_position())
	if bytes.is_empty() or _hash(bytes) != checksum:
		return {"error": ERR_FILE_CORRUPT}
	# bytes_to_var 不还原对象，保留随机种子的整数精度。
	var saved: Variant = bytes_to_var(bytes)
	if not saved is Dictionary or not _consistent(saved):
		return {"error": ERR_FILE_CORRUPT}
	return {"error": OK, "state": saved}


func _consistent(s: Dictionary) -> bool:
	for key in _template:
		if not s.has(key) or typeof(s[key]) != typeof(_template[key]):
			return false
	if s.run_id == "" or s.quest_id != _template.quest_id or s.position.size() != 3:
		return false
	for coordinate in s.position:
		if not (coordinate is int or coordinate is float) or not is_finite(coordinate):
			return false
	if s.phase not in ["available", "active", "ready", "completed"]:
		return false
	if s.mode not in ["world", "choice", "reply", "preview", "receipt"]:
		return false
	if s.notch < 0 or s.notch > 3 or (s.parked and s.notch != 3):
		return false
	if (s.phase == "ready" or s.phase == "completed") and not (s.parked and s.starter != ""):
		return false
	return s.shovel == (1 if s.starter != "" else 0)


func restore(slot: int) -> Dictionary:
	if slot not in [0, 1]:
		return {"error": ERR_INVALID_PARAMETER}
	var path := _root.path_join("slot%d.sav" % slot)
	var current := _read(path)
	if current.error in [OK, ERR_FILE_UNRECOGNIZED, ERR_CANT_OPEN]:
		return current
	var backup := _read(path + ".bak")
	if backup.error == OK:
		backup.backup = true
		return backup
	return backup if current.error == ERR_FILE_NOT_FOUND else current


func _stage(path: String, snapshot: Dictionary) -> Error:
	var payload := var_to_bytes(snapshot)
	if payload.is_empty() or payload.size() + 100 > MAX_SIZE:
		return ERR_INVALID_DATA
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_line(VERSION)
	file.store_line(_hash(payload))
	file.store_buffer(payload)
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK:
		return error
	return _read(path).error


func commit(slot: int, snapshot: Dictionary) -> Error:
	if slot not in [0, 1] or not _consistent(snapshot):
		return ERR_INVALID_PARAMETER
	var error := DirAccess.make_dir_recursive_absolute(_root)
	if error != OK:
		return error
	var path := _root.path_join("slot%d.sav" % slot)
	var previous := _read(path)
	if previous.error in [ERR_FILE_UNRECOGNIZED, ERR_CANT_OPEN]:
		return previous.error
	var pending := path + ".pending"
	error = _stage(pending, snapshot)
	if error != OK:
		return error
	# 从备份恢复时不能将损坏的主档复制回备份。
	if previous.error == OK:
		var backup := path + ".bak"
		error = _stage(backup + ".pending", previous.state)
		if error == OK:
			error = DirAccess.rename_absolute(backup + ".pending", backup)
		if error != OK:
			return error
	return DirAccess.rename_absolute(pending, path)
