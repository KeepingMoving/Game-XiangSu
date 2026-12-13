extends SceneTree
## P1 的 lighting 验收，用非零退出码和运行时错误双重检查。
var failures := 0
var finished := false

var game

func ticks(n: int) -> void:
	for i in n: await physics_frame

func key(k: int,down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.pressed = down
	root.push_input(e,true)

func tap(k: int) -> void:
	key(k,true)
	key(k,false)

func mouse(pt: Vector2,down: bool,button:=MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.position = pt
	e.pressed = down
	root.push_input(e,true)

func point(p: Vector3) -> Vector2:
	var e := InputEventMouseMotion.new()
	e.position = game.eye.screen(p)
	e.relative = Vector2(8,3)
	root.push_input(e,true)
	return e.position

func target(id: String,hold:=false) -> void:
	await ticks(3)
	if not game.focus.spots.has(id):
		check(false,"Missing "+id)
		return
	point(game.focus.spots[id].p)
	await ticks(3)
	var count := 0
	while game.focus.target!=id and count<game.focus.nearby.size():
		tap(KEY_Z)
		await ticks(2)
		count += 1
	check(game.focus.target==id,"Expected "+id+" actual "+game.focus.target)
	key(KEY_E,true)
	if hold: await ticks(75)
	key(KEY_E,false)
	await ticks(2)

func go(p: Vector3,yaw:=0.0,tilt:=0.22) -> void:
	game.move_to(p)
	game.controls.velocity_y = 0
	game.eye.yaw = yaw
	game.eye.tilt = tilt
	await ticks(5)

func start_life(dir: String="") -> void:
	game = load("res://wu_village/life/life.tscn").instantiate()
	game.life_dir = dir
	root.add_child(game)
	await ticks(8)

func _initialize() -> void:
	run.call_deferred()

func check(valid: bool, reason: String) -> void:
	if not valid:
		push_error(reason)
		failures += 1

func run() -> void:

	await exercise()
	check(finished, "Incomplete exercise")
	print("P1 lighting failures ",failures)
	quit(int(failures != 0))

func exercise() -> void:
	await start_life("")
	if not "light" in game:
		check(false,"No light cycle")
		game.free()
		return
	var sun = game.street.get_node("MorningLight")
	var light = game.light
	check(light.lamps.size()>=6 and light.leaves.size()>=16,"Practical lights and leaves")
	var before: Vector3 = sun.rotation
	var c: Color = sun.light_color
	await go(Vector3(25,0,-16.8))
	await ticks(16)
	check(light.steam[4].visible and light.coals.visible,"Kitchen warmth")
	var rise: Vector3 = light.steam[4].position
	game.guide.pause()
	await ticks(22)
	check(light.steam[4].position==rise,"Freeze when paused")
	game.ui.dismiss()
	await ticks(22)
	check(light.steam[4].position!=rise,"Steam in motion")
	game.diary.advance(900)
	await ticks(7)
	check(before.distance_to(sun.rotation)>0.5 and c!=sun.light_color,"Noon cool sun")
	var noon: float = sun.light_energy
	game.diary.advance(1010)
	await ticks(16)
	check(sun.light_energy<noon*0.43 and light.lamps.kitchen_lamp.light_energy>0.8,"Warm lanterns after dusk")
	await go(Vector3(-30,0,43))
	check(light.pond.visible and light.lamps.pond_lamp.visible,"Water effects")
	game.free()
	finished = true
