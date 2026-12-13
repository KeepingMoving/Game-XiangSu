extends RefCounted

const VERSION := 1
const RECEIPTS := 17

var unlocked: Array[int] = []
var tutorial_done := false
var won := false
var _path := ""


func read(path: String) -> void:
	_path = path
	unlocked.clear()
	tutorial_done = false
	won = false
	if _path.is_empty():
		return
	var data := _parse(path)
	if data.is_empty():
		data = _parse(path + ".bak")
	if data.is_empty():
		return
	tutorial_done = data.tutorial_done
	won = data.won
	for value: Variant in data.unlocked:
		var id := int(value)
		if id not in unlocked:
			unlocked.append(id)


func _parse(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK or not json.data is Dictionary:
		return {}
	var data: Dictionary = json.data
	if not (data.get("version") is float or data.get("version") is int):
		return {}
	if data.version != VERSION or not data.get("unlocked") is Array:
		return {}
	if not data.get("tutorial_done") is bool or not data.get("won") is bool:
		return {}
	for id: Variant in data.unlocked:
		if not (id is float or id is int) or id < 0 or id >= RECEIPTS or id != floorf(id):
			return {}
	return data


func save() -> void:
	if _path.is_empty():
		return
	var staging := _path + ".tmp"
	var file := FileAccess.open(staging, FileAccess.WRITE)
	if file == null:
		push_warning("404 档案无法创建，进度仅本次有效。%s" % error_string(FileAccess.get_open_error()))
		return
	var saved := file.store_string(JSON.stringify({
		"version": VERSION, "tutorial_done": tutorial_done, "won": won, "unlocked": unlocked,
	}))
	file.flush()
	var status := file.get_error()
	file.close()
	if not saved or status != OK:
		push_warning("404 档案写入失败，旧存档仍保留。")
		return
	if not _parse(_path).is_empty():
		status = DirAccess.rename_absolute(_path, _path + ".bak")
		if status != OK:
			push_warning("404 档案备份失败。%s" % error_string(status))
			return
	status = DirAccess.rename_absolute(staging, _path)
	if status != OK:
		push_warning("404 档案替换失败。%s" % error_string(status))
