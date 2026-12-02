extends SceneTree

var resource_count: int = 0
var scene_count: int = 0


func _initialize() -> void:
	# 静音工程仍需向调用方报告检查结果。真实主进程另用启用诊断的副本。
	var muted_errors := not Engine.print_error_messages
	Engine.print_to_stdout = true
	Engine.print_error_messages = true
	if muted_errors:
		_prepare_diagnostic_copy()
		return
	var icon_path := str(ProjectSettings.get_setting_with_override("application/config/icon"))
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
	var main_path := str(ProjectSettings.get_setting_with_override("application/run/main_scene"))
	if not main_path.is_empty() and not (ResourceLoader.load(main_path) is PackedScene):
		push_error("Invalid application/run/main_scene: " + main_path)
		quit(1)
		return
	print("PROJECT_CHECK scenes=%d resources=%d main=%d" % [
		scene_count, resource_count, int(not main_path.is_empty())])
	quit(0)


func _prepare_diagnostic_copy() -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.size() != 1 or FileAccess.file_exists(arguments[0]) or arguments[0].get_file() != "project.godot":
		push_error("Could not enable diagnostics for the project copy.")
		quit(1)
		return
	# 保存引擎已经合并的设置，保留用户覆盖的最终值及平台变体。
	# 副本会重新导入资源，且只在本轮验证中启用控制台诊断。
	for property in ProjectSettings.get_property_list():
		var key := String(property.name)
		match key.get_slice(".", 0):
			"application/run/disable_stdout", "application/run/disable_stderr":
				ProjectSettings.set_setting(key, false)
			"application/config/project_settings_override":
				ProjectSettings.set_setting(key, "")
	var error := ProjectSettings.save_custom(arguments[0])
	if error != OK:
		push_error("Saving diagnostic project settings failed: " + error_string(error))
		quit(1)
		return
	print("PROJECT_CHECK NEEDS_DIAGNOSTIC_COPY")
	quit(0)


func _check_directory(directory: String) -> bool:
	if FileAccess.file_exists(directory.path_join(".gdignore")):
		return true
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
