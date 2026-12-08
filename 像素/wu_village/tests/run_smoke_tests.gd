extends SceneTree

var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var suite_paths := [
		"res://wu_village/session/test_village_run.gd",
		"res://wu_village/session/test_local_life.gd",
		"res://wu_village/session/test_village_guidance.gd",
		"res://wu_village/incident/test_cane_chase.gd",
		"res://wu_village/incident/test_rule_events.gd",
		"res://wu_village/player/test_village_input.gd",
	]
	for path: String in suite_paths:
		var suite: Script = load(path)
		if suite == null:
			check(false, "missing suite " + path)
			continue
		suite.new().run(self)
	print("WU_VILLAGE: %d assertions, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL ", label)
