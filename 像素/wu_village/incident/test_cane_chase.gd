extends RefCounted


func run(tests: SceneTree) -> void:
	var rules: Script = load("res://wu_village/incident/chase_rules.gd")
	if rules == null:
		tests.check(false, "R04–R06 chase rules present")
		return
	var chase = rules.new()
	chase.start()
	tests.check(chase.advance(0.4, true, 1.4) == &"", "R04 no early capture")
	tests.check(chase.advance(0.3, false, 1.4) == &"", "R04 walls reset capture")
	tests.check(chase.advance(0.5, true, 1.4) == &"captured", "R04 capture on actual contact")
	chase.start()
	tests.check(chase.advance(2.1, true, 13.0) == &"", "R05 distance alone not enough")
	tests.check(chase.advance(2.0, false, 13.0) == &"searching", "R05 break sight starts search")
	tests.check(chase.advance(11.9, false, 13.0) == &"", "R05 search takes 12 seconds")
	tests.check(chase.advance(0.1, true, 8.0) == &"chasing", "R06 seen again restarts chase")
	tests.check(chase.advance(2.0, false, 13.0) == &"searching"
		and chase.advance(12.0, false, 13.0) == &"escaped", "R05 full new search can escape")
	chase.start()
	tests.check(chase.advance(0.5, false, 1.0, true) == &"searching", "R06 safe fallback when route fails")
