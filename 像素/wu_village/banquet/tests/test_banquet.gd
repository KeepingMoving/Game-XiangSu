extends SceneTree

var failures := 0
var exercised := false
var stage

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, info: String) -> void:
	if not condition:
		failures += 1
		push_error(info)

func key(code: int, down := true) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = down
	root.push_input(e,true)

func tap(code: int) -> void:
	key(code)
	key(code,false)

func mouse(pos: Vector2, down: bool, button := MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.position = pos
	e.button_index = button
	e.pressed = down
	root.push_input(e,true)

func click(p: Vector3, button := MOUSE_BUTTON_LEFT) -> void:
	var pos: Vector2 = stage.camera.screen(p)
	mouse(pos,true,button)
	mouse(pos,false,button)

func ticks(n: int) -> void:
	for i in n: await physics_frame

func run() -> void:
	var home = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(home)
	await ticks(2)
	check(home.buttons[3].text == "天上那桌","Missing v5 practice ticket")
	if failures:
		quit(1)
		return
	for n in 3: tap(KEY_DOWN)
	tap(KEY_ENTER)
	for i in 1500:
		if root.has_node("Banquet"): break
		OS.delay_msec(2)
		await process_frame
	stage = root.get_node("Banquet")
	await ticks(4)
	await exercise()
	check(exercised,"Banquet exercises ended prematurely")
	stage.free()
	print("Banquet loop failures ",failures)
	quit(int(failures>0))

func exercise() -> void:
	var s = stage.game
	check(stage.camera.projection == Camera3D.PROJECTION_PERSPECTIVE, "Default camera must be third person")
	check(stage.court.scene_file_path == "res://wu_village/world/street.tscn" and stage.court.global_transform.is_equal_approx(Transform3D.IDENTITY),"Not the original world")
	check(stage.court.get_node("Houses").get_child_count()==56,"Missing old hamlet")
	check(stage.global_transform.is_equal_approx(Transform3D.IDENTITY), "Must not pack all sites around B027")
	check(stage.cast.cook.global_position.distance_to(Vector3(25,0,-16.5)) < 0.1,"Cook at B022")
	check(stage.cast.visitor.global_position.distance_to(Vector3(-27.24,4.54,31.98))<0.1,"Guest at B027")
	check(stage.cast.uncle.global_position.distance_to(Vector3(-30,0,42))<0.1,"Uncle on fishing pier")
	check(stage.cast.lift.global_position.distance_to(Vector3(6,0,4))<0.1,"Grandpa at village square")
	check(stage.cast.cat.global_position.distance_to(Vector3(32,0,10))<1.5,"Cat waits at B003")
	var foliage: MultiMeshInstance3D = stage.court.get_node("ShadeTrees")
	var canopy := foliage.material_override as ShaderMaterial
	check(canopy!=null and canopy.shader!=null,"Third person view needs a clear corridor through the overhanging canopy")
	var eye: Vector3 = stage.camera.global_position
	var begin := Vector2(680,380)
	mouse(begin,true,MOUSE_BUTTON_RIGHT)
	var drag := InputEventMouseMotion.new()
	drag.position = begin+Vector2(65,8)
	drag.relative = Vector2(65,8)
	root.push_input(drag,true)
	mouse(drag.position,false,MOUSE_BUTTON_RIGHT)
	await ticks(3)
	check(eye.distance_to(stage.camera.global_position)>1 and stage.feet == stage.START,"Right drag must orbit without walking")
	key(KEY_W)
	await ticks(9)
	key(KEY_W,false)
	check(stage.feet.distance_to(stage.START)>0.5 and stage.camera.global_position.distance_to(eye)>1,"Follow moving player")
	if canopy:
		var focus: Vector3 = canopy.get_shader_parameter("focus")
		check(focus.distance_to(stage.feet + Vector3.UP*1.45)<0.01,"Canopy focus lagged behind player")
	tap(KEY_M)
	await ticks(2)
	check(stage.menu.page=="route","route menu")
	tap(KEY_1)
	await ticks(5)
	check(s.throws == 0 and s.points == 0,"initial pot")
	var low: Vector2 = stage.camera.screen(s.bowls[0])
	mouse(low,true)
	await ticks(4)
	check(stage.aiming and stage.forecast.hit == 0,"direct forecast")
	mouse(low,false)
	await ticks(80)
	check(s.served[0] and s.points == 2,"direct 2 points")
	tap(KEY_T)
	await ticks(5)
	check(stage.feet.distance_to(s.bowls[1])<11,"reach B027")
	# Check the same projected rectangles that are used by the HUD, including in headless mode.
	var feedback: Rect2 = stage.sight.reserve_label(Rect2(684,155,86,31))
	var dish: Rect2 = stage.sight.reserve_label(Rect2(717,154,108,30))
	var guest: Rect2 = stage.sight.reserve_label(Rect2(620,152,117,29))
	check(feedback.has_area() and dish.has_area() and guest.has_area() and not feedback.intersects(guest) and not dish.intersects(guest),"Serving result and nameplate overlap")
	stage.sight._occupied.clear()
	var head: Vector2 = stage.camera.screen(s.GUEST + Vector3.UP*0.86)
	var roof_label: Vector2 = stage.sight.bowl_label(1,s.bowls[1],false)
	check(not Rect2(roof_label-Vector2(68,26),Vector2(136,52)).has_point(head),"Roof tag covers the guest")
	click(Vector3(-25,1.42,32.5))
	tap(KEY_T)
	check(stage.feet.distance_to(s.bowls[1])<11,"No travel during a shot")
	await ticks(20)
	tap(KEY_C)
	check(stage.camera.overview and s.mode=="flying" and s.served[0],"Switch interrupted play")
	await ticks(5)
	tap(KEY_SPACE)
	check(s.mode=="cat","mid-air catch")
	check("R" in stage._hint(),"Recall hint needed for off-screen cat")
	var held: Vector3 = s.ball
	tap(KEY_M)
	check(s.mode=="cat" and stage.menu.page=="" and s.ball == held,"No routing during catch")
	click(s.bowls[1])
	await ticks(5)
	tap(KEY_SPACE)
	check(s.mode=="flying","cat caught twice")
	await ticks(80)
	check(s.served[1] and s.throws==2,"relay to roof")
	tap(KEY_C)
	tap(KEY_T)
	await ticks(5)
	click(s.LIFT,MOUSE_BUTTON_RIGHT)
	await ticks(110)
	tap(KEY_E)
	await ticks(36)
	check(stage.height > 3.5,"steel")
	tap(KEY_B)
	await ticks(3)
	check(stage.menu.page=="book","open account")
	stage.menu.intent.emit("hold")
	await ticks(2)
	check(s.pause_left>17,"whale will wait")
	click(s.bowls[2])
	await ticks(150)
	check(s.complete and s.earned==12 and stage.menu.page=="done","three dishes twelve points: "+str(s.methods)+str(s.earned))
	if not s.complete: return
	tap(KEY_ENTER)
	await ticks(5)
	check(s.pot==2 and not s.complete and s.points==12,"second pot")
	tap(KEY_B)
	stage.menu.intent.emit("ring")
	check(s.wide and s.points==10,"buy rim")
	tap(KEY_M)
	tap(KEY_2)
	await ticks(5)
	tap(KEY_Q)
	var middle: Vector3 = (stage.feet+s.bowls[1])*0.5
	middle.y = 0
	click(middle)
	check(s.leaf.distance_to(middle)<0.01 and not stage.placing,"move leaf")
	click(s.leaf)
	await ticks(176)
	check(s.served[1] and "笑弹" in s.methods[1],"aim at leaf to bounce")
	tap(KEY_M)
	tap(KEY_4)
	await ticks(4)
	check(stage.near=="uncle","Close enough to speak on pier")
	click(stage.get_node("Porch/PondTip").global_position)
	await ticks(100)
	check(s.pause_left>16 and s.earned==4,"pond at cursor")
	click(stage.get_node("Porch/PondTip").global_position)
	await ticks(100)
	check(s.earned==4,"pond cannot pay twice")
	var spent: int = s.points
	click(s.UNCLE+Vector3(4,1.42,2))
	await ticks(12)
	tap(KEY_R)
	check(s.mode=="ready" and s.points==spent,"recall")
	tap(KEY_M)
	tap(KEY_5)
	await ticks(5)
	check(stage.near == "cat","Cat accessible by B003")
	tap(KEY_E)
	check(stage.reserved,"Reserved seat")
	tap(KEY_M)
	tap(KEY_2)
	await ticks(5)
	click(Vector3(-26.25,0,32),MOUSE_BUTTON_RIGHT)
	await ticks(105)
	check(stage.near == "guest","Speak to seated guest from street")
	tap(KEY_E)
	check(stage.slow,"Guest slows play")
	tap(KEY_E)
	tap(KEY_M)
	tap(KEY_1)
	await ticks(3)
	click(s.COOK,MOUSE_BUTTON_RIGHT)
	await ticks(145)
	check(stage.near=="aunt","Talk to aunt at kitchen")
	key(KEY_W)
	await ticks(5)
	key(KEY_W,false)
	var stopped: Vector3 = stage.feet
	await ticks(5)
	check(stopped==stage.feet and stopped!=stage.START,"release key to stop")
	tap(KEY_H)
	await ticks(2)
	check(stage.menu.page=="help","guide")
	tap(KEY_ESCAPE)
	mouse(low,true)
	stage.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	stage.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)
	mouse(low,false)
	check(not stage.aiming and s.mode=="ready","unfocused shot launched")

	tap(KEY_M)
	tap(KEY_3)
	await ticks(15)
	tap(KEY_E)
	await ticks(36)
	check(stage.lifted and stage.height>3.5,"Lift at the village landing point")
	key(KEY_A)
	await ticks(5)
	key(KEY_A,false)
	await ticks(36)
	check(not stage.lifted and is_zero_approx(stage.height),"Step off the rolls")
	exercised = true
