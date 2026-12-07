extends RefCounted

# Alternating snapshots keep the last complete transaction available if a write is interrupted.
var path: String = ""
var revision: int = 0


func read(save_path: String) -> Dictionary:
	path = save_path
	revision = 0
	var latest: Dictionary = {}
	if path.is_empty():
		return latest
	for candidate: String in [path, path + ".prev"]:
		if not FileAccess.file_exists(candidate):
			continue
		var file := FileAccess.open(candidate, FileAccess.READ)
		if file == null:
			continue
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		if not parsed is Dictionary or not parsed.get("data") is Dictionary:
			continue
		var data: Dictionary = parsed.data
		if int(data.get("version", 0)) != 11 or not data.get("stock") is Array:
			continue
		var number := int(parsed.get("revision", 0))
		if number > revision:
			revision = number
			latest = data
	return latest


func write(profile: Dictionary) -> bool:
	if path.is_empty():
		return true
	var next := revision + 1
	var destination := path if (next % 2 == 1) else path + ".prev"
	var file := FileAccess.open(destination, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({"revision": next, "data": profile}, "", true, true))
	file.flush()
	var success := file.get_error() == OK
	file.close()
	if success:
		revision = next
	return success
