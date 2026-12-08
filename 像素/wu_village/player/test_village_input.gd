extends RefCounted


func run(tests: SceneTree) -> void:
	var input_script: Script = load("res://wu_village/player/input_intent.gd")
	if input_script == null:
		tests.check(false, "C02–C06 input intent present")
		return
	var intent = input_script.new()
	var center := Vector2(100, 500)
	tests.check(intent.claim(2, &"move") and not intent.claim(2, &"look")
		and intent.claim(3, &"look") and not intent.claim(4, &"look"), "C02 exclusive contacts")
	intent.drag(2, center + Vector2(3, 0), center, 60.0)
	tests.check(intent.move == Vector2.ZERO, "C02 joystick dead zone")
	intent.drag(2, center + Vector2(120, -120), center, 60.0)
	tests.check(is_equal_approx(intent.move.length(), 1.0) and intent.move.y < 0, "C02 diagonal clamp")
	intent.toggle_sprint()
	intent.add_look(3, Vector2(20, 30))
	tests.check(intent.sprinting and intent.consume_look() == Vector2(20, 30)
		and intent.consume_look() == Vector2.ZERO, "C02/C03 concurrent movement and look")
	intent.press(&"jump")
	intent.press(&"jump")
	tests.check(intent.consume(&"jump") and not intent.consume(&"jump"), "C02 one action edge")
	intent.release(2)
	tests.check(intent.move == Vector2.ZERO and not intent.sprinting, "C03 releasing stick stops sprint")
	intent.press(&"interact")
	intent.reset()
	tests.check(not intent.consume(&"interact") and intent.claim(5, &"look"), "C05/C06 clear prior input")
