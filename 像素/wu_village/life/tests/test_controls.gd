extends SceneTree
## P1 的 controls 验收，用非零退出码和运行时错误双重检查。
var failures := 0
var finished := false
var Press
var Eye
var Focus

func _initialize() -> void:
	run.call_deferred()

func check(valid: bool, reason: String) -> void:
	if not valid:
		push_error(reason)
		failures += 1

func run() -> void:
	if not ResourceLoader.exists("res://wu_village/life/controls/press.gd"):
		push_error("Missing controls/press.gd")
		quit(1)
		return
	Press = load("res://wu_village/life/controls/press.gd")
	if not Press or not Press.can_instantiate():
		quit(1)
		return
	if not ResourceLoader.exists("res://wu_village/life/controls/eye.gd"):
		push_error("Missing controls/eye.gd")
		quit(1)
		return
	Eye = load("res://wu_village/life/controls/eye.gd")
	if not Eye or not Eye.can_instantiate():
		quit(1)
		return
	if not ResourceLoader.exists("res://wu_village/life/controls/focus.gd"):
		push_error("Missing controls/focus.gd")
		quit(1)
		return
	Focus = load("res://wu_village/life/controls/focus.gd")
	if not Focus or not Focus.can_instantiate():
		quit(1)
		return
	await exercise()
	check(finished, "Incomplete exercise")
	print("P1 controls failures ",failures)
	quit(int(failures != 0))

func exercise() -> void:
	var hand = Press.new()
	hand.start(KEY_E,"paper")
	hand.advance(0.219)
	check(hand.finish(KEY_E,"paper")=="tap","Brief E")
	for seconds in [0.22,0.7,1.199]:
		hand.start(KEY_E,"nest")
		hand.advance(seconds)
		check(hand.finish(KEY_E,"nest")=="","Cancel mid-hold")
	hand.start(KEY_E,"paper")
	hand.advance(1.2)
	check(hand.finish(KEY_E,"paper")=="hold" and hand.finish(KEY_E,"paper")=="","Hold once")
	hand.start(KEY_E,"paper")
	hand.advance(0.1)
	check(hand.finish(KEY_E,"steel")=="","Target lock")
	hand.start(MOUSE_BUTTON_LEFT,"dish")
	hand.advance(0.18)
	check(hand.aiming() and hand.finish(MOUSE_BUTTON_LEFT,"dish")=="throw","Long aim")
	hand.start(MOUSE_BUTTON_LEFT,"dish")
	hand.advance(0.179)
	check(hand.finish(MOUSE_BUTTON_LEFT,"dish")=="place","Brief placement")
	hand.start(MOUSE_BUTTON_RIGHT,"")
	hand.advance(0.22)
	check(hand.finish(MOUSE_BUTTON_RIGHT,"")=="observe","Observe")
	hand.start(KEY_R,"rescue")
	hand.advance(2.0)
	check(hand.finish(KEY_R,"rescue")=="recover","Rescue")
	hand.start(KEY_E,"paper")
	hand.clear()
	check(hand.finish(KEY_E,"paper")=="","Lost focus")
	var street = load("res://wu_village/world/street.tscn").instantiate()
	root.add_child(street)
	var eye = Eye.new()
	street.add_child(eye)
	eye.prepare_canopy(street)
	eye.make_current()
	eye.track(Vector3(5.65,0,6.12),0.0)
	await physics_frame
	check(eye.projection==Camera3D.PROJECTION_PERSPECTIVE and eye.position.z>9,"Follow")
	var home := Vector3(6,1.7,4)
	var center: Vector3 = eye.position+eye.project_ray_normal(eye.get_viewport().get_visible_rect().get_center())*10
	var before: Vector2 = eye.screen(center)
	eye.switch("first",center)
	eye.track(Vector3(5.65,0,6.12),0.0)
	check(eye.position.z<6.2 and before.distance_to(eye.screen(center))<1,"First person retains target")
	eye.switch("yard",home)
	eye.track(Vector3(5.65,0,6.12),0.0)
	check(eye.projection==Camera3D.PROJECTION_ORTHOGONAL,"Yard")
	eye.switch("third",home)
	eye.yaw = 0
	eye.track(Vector3(30,0,11.3),0.0)
	check(eye.position.z<12.1,"Wall pushes in camera")
	var focus = Focus.new(eye)
	check(not focus.clear_line(Vector3(30,1,10),Vector3(30,1,20)),"Through a wall")
	check(focus.clear_line(Vector3(6,1,6),Vector3(6,1,4)),"Open path")
	eye.track(Vector3(5.65,0,6.12),0.0)
	focus.offer("people", "1","交谈",Vector3(6,1.3,4),0.5)
	focus.offer("square","paper","翻面",Vector3(5.7,1.1,4.2),0.4)
	var pt: Vector2 = eye.screen(Vector3(5.7,1.1,4.2))
	focus.seek(Vector3(5.65,0,6.12),pt,0.179)
	check(focus.target=="paper" and not focus.revealed(),"No early verb")
	focus.seek(Vector3(5.65,0,6.12),pt,0.001)
	check(focus.revealed(),"Stable verb")
	focus.seek(Vector3(5.65,0,9.0),pt,0.25)
	check(focus.target=="","No remote use")
	street.free()
	finished = true
