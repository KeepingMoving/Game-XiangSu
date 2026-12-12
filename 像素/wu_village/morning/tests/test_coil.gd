extends SceneTree

var failures := 0

func check(ok: bool, key: String) -> void:
	if not ok:
		push_error(key)
		failures += 1

func _initialize() -> void:
	var path := "res://wu_village/morning/coil_rules.gd"
	if not ResourceLoader.exists(path):
		print("FAIL No physical wedge gate")
		quit(1)
		return
	var rules = load(path).new()
	check(not rules.can_wedge(true, 0.99), "too early")
	check(not rules.can_wedge(false, 1.0), "outside")
	check(rules.can_wedge(true, 1.0), "steady second")
	for i in 60:
		rules.sample(0.0, 0.0, 0.0, 1.0/60.0)
	check(rules.ready_to_wedge(), "fixed ticks")
	for motion in [Vector3(0.56,0,0),Vector3(0,0.06,0),Vector3(0,0,0.11)]:
		rules.sample(motion.x,motion.y,motion.z,0.02)
		rules.sample(0,0,0,0.99)
		check(not rules.ready_to_wedge(), "must restart on motion")
		rules.sample(0,0,0,0.02)
		check(rules.ready_to_wedge(), "recover")
	rules.reset()
	check(not rules.ready_to_wedge(), "reset")
	print("coil gate failures=", failures)
	quit(int(failures > 0))
