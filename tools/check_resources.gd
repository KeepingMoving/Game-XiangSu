extends SceneTree

var resource_count: int = 0
var scene_count: int = 0


func _initialize() -> void:
	var icon_path := str(ProjectSettings.get_setting("application/config/icon", ""))
	if icon_path.is_empty():
		push_error("Missing application/config/icon")
		quit(1)
		return
	var icon := ResourceLoader.load(icon_path) as Texture2D
	if icon == null or icon.get_width() <= 0 or icon.get_height() <= 0:
		push_error("Invalid project icon: " + icon_path)
		quit(1)
		return
	if not _check_directory("res://"):
		quit(1)
		return
	var main_path := str(ProjectSettings.get_setting("application/run/main_scene", ""))
	if not main_path.is_empty() and not (ResourceLoader.load(main_path) is PackedScene):
		push_error("Invalid application/run/main_scene: " + main_path)
		quit(1)
		return
	print("PROJECT_CHECK scenes=%d resources=%d main=%d" % [
		scene_count, resource_count, int(not main_path.is_empty())])
	quit(0)


func _check_directory(directory: String) -> bool:
	var entries := ResourceLoader.list_directory(directory)
	entries.sort()
	for entry in entries:
		if entry.begins_with("."):
			continue
		var path := directory.path_join(entry)
		if entry.ends_with("/"):
			if not _check_directory(path):
				return false
			continue
		var resource := ResourceLoader.load(path)
		if resource == null:
			push_error("Could not load " + path)
			return false
		resource_count += 1
		if resource is PackedScene:
			scene_count += 1
	return true
