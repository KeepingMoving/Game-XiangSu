extends SceneTree
## Exercise the live scene, not a duplicate of the encounter state machine.
const Stage = preload("res://scripts/boss/night_7_boss.gd")
const Graph = preload("res://scripts/boss/waypoint_graph.gd")
const Scene = preload("res://scenes/Corridor_BossArena.tscn")
const Apartment = preload("res://scripts/apartment/room_builder.gd")

var result := 0
var trace: Array[String] = []
var boss: Stage
var player := {"pos":Vector3(0,0,2.54),"forward":Vector3.BACK,"speed":0.,
	"grounded":true,"firing":false,"circuits":{"tv":true,"altar":true,"light":false},
	"mobile":false,"focus":""}


func _initialize() -> void:
	call_deferred("_run")


func _check(value: bool, note: String) -> void:
	if not value:
		printerr("BOSS FAIL ",note)
		result += 1


func _spawn(mobile := false) -> void:
	if boss:
		boss.free()
	trace.clear()
	boss = Scene.instantiate()
	root.add_child(boss)
	boss.event.connect(func(kind: String,_value: Variant) -> void: trace.append(kind))
	player.pos = Vector3(0,0,2.54)
	player.speed = 0.
	player.firing = false
	player.focus = ""
	player.circuits = {"tv":true,"altar":true,"light":false}
	boss.begin(mobile,{"smoke":1,"dumpling":1})


func _elapse(t: float) -> void:
	for i in roundi(t*60.):
		boss.advance(1./60.,player)


func _routes() -> void:
	var graph := Graph.new()
	for open: bool in [false,true]:
		graph.configure(open)
		var locations: Array[Vector2] = [Vector2(0,2.54),Vector2(-6.2,5.64),
			Vector2(7.8,1.2),Vector2(1.74,-2.14),Vector2(-1.86,-1.49)]
		if open:
			locations.append_array([Vector2(-6,-5.4),Vector2(-6,1.34),Vector2(7.28,-5.2)])
		for start: Vector2 in locations:
			for finish: Vector2 in locations:
				var at := start
				for attempt in 36:
					if at.distance_to(finish)<.1:
						break
					var step := graph.next_step(at,finish)
					_check(graph.clear(at,step),"route crossed wall")
					if at==step:
						break
					at = step
				_check(at.distance_to(finish)<.1,"route "+str(start)+" -> "+str(finish)+" stopped at "+str(at))


func _to_three(mobile: bool) -> void:
	_spawn(mobile)
	_check(boss.snapshot().shield==100 and boss.targets.has("boss_meter"),"stage one")
	boss.fire("boss_meter")
	_check(boss.shield==100,"unexposed meter")
	_elapse(2.92)
	_check(boss._vip>0.,"VIP trap")
	for i in 8:
		boss.fire("boss_meter")
		boss.advance(.125,player)
	_check(boss.phase==2 and boss.shield==120,"break meter and wall")
	_elapse(1.6)
	boss.interact("altar")
	_check(boss._stun>5.9 and "smoke" in trace,"altar shortcut")
	for i in 8:
		boss.fire("boss_abacus")
	_check(boss.phase==3,"break ledger")
	_check(boss.timer==(33.6 if mobile else 28.),"deadline")


func _ray(eye: Vector3, key: String) -> String:
	var aim: Vector3 = boss.targets[key]
	var ray := PhysicsRayQueryParameters3D.create(eye,eye+(aim-eye).normalized()*14.,1|8|16)
	ray.collide_with_areas = true
	var hit := root.world_3d.direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		return ""
	var seen:=str(hit.collider.get_meta("tag",""))
	if seen!=key: print("OCCLUSION ",key," by ",seen," from ",eye," at ",hit.position," owner ",hit.collider.get_path())
	return seen


func _live_geometry() -> void:
	var room := Apartment.new()
	root.add_child(room)
	_spawn()
	var state := {"night":7,"phase":1,"panel":"boss","circuits":player.circuits}
	room.present(state,.5)
	await physics_frame
	_check(_ray(Vector3(0,1.6,2.73),"boss_body")=="boss_body","door breach occlusion")
	_elapse(2.92)
	await physics_frame
	var eye := Vector3(0,1.6,2.73)
	_check(_ray(eye,"boss_meter")=="boss_meter","FPS meter")
	for i in 8:
		boss.fire(_ray(eye,"boss_meter"))
	if boss.phase!=2:
		_check(false,"phase 2 via ray")
		room.free()
		return
	state.phase = 2
	room.present(state,.5)
	player.pos = Vector3(-1.36,0,1.34)
	_elapse(1.33)
	await physics_frame
	eye = player.pos+Vector3.UP*1.6
	_check(_ray(eye,"boss_abacus")=="boss_abacus","FPS abacus from west breach")
	for i in 8:
		boss.fire(_ray(eye,"boss_abacus"))
	if boss.phase!=3:
		_check(false,"phase 3 via ray")
		room.free()
		return
	state.phase = 3
	room.present(state,.5)
	player.pos = Vector3(7.8,0,3.23)
	eye = player.pos+Vector3.UP*1.6
	player.speed=0.
	_elapse(2.17)
	await physics_frame
	for side: String in ["boss_shadow","boss_mirror"]:
		if side=="boss_mirror":
			_elapse(.72)
			await physics_frame
		_check(_ray(eye,side)==side,"FPS "+side)
		boss.fire(_ray(eye,side))
		boss.fire(_ray(eye,side))
	_elapse(.62)
	await physics_frame
	player.focus = _ray(eye,"boss_contract")
	_check(player.focus=="boss_contract","FPS contract")
	player.firing = true
	_elapse(2.6)
	_check("win" in trace,"FPS route to contract")
	room.free()


func _run() -> void:
	_routes()
	await _live_geometry()
	_to_three(false)
	player.pos=Vector3(7.8,0,3.21)
	_elapse(2.21)
	var at:=Stage._flat(boss._boss.root.position)
	_check(boss._graph.clear(at,at),"clear waiting zone")
	_check(boss.snapshot().seals==0,"walnut gated by first two seals")
	boss.fire("boss_mirror")
	_check(boss._mirror==2,"shadow first")
	boss.fire("boss_shadow")
	boss.fire("boss_shadow")
	boss.fire("boss_mirror")
	_check(boss._mirror==2,"reflection must travel")
	_elapse(.71)
	boss.fire("boss_mirror")
	boss.fire("boss_mirror")
	_elapse(.57)
	_check(boss.snapshot().seals==3 and boss.snapshot().gold,"charge unlocked")
	player.firing = true
	player.focus = "boss_contract"
	_elapse(2.46)
	_check("win" not in trace,"no early win")
	_elapse(.12)
	_check(trace.count("win")==1,"win")
	boss.damage()
	_check(trace.count("win")==1 and "lose" not in trace,"terminal")
	_to_three(true)
	player.circuits.light = true
	player.speed = 4.8
	player.pos = Vector3(7.8,0,1.2)
	_elapse(.42)
	boss.fire("boss_shadow")
	_check(boss._shadow==2,"light blocks seal")
	player.speed = 0.
	_elapse(2.12)
	boss.fire("boss_shadow")
	boss.advance(.15,player)
	boss.fire("boss_shadow")
	_check(boss._shadow==0,"quiet opens seal")
	player.grounded = false
	_elapse(7.72)
	_check(boss.snapshot().stickers,"stickers")
	boss.fire("")
	_check(not boss.snapshot().stickers,"shake off")
	player.grounded = true
	boss.timer = .02
	_elapse(.1)
	_check(trace.count("lose")==1,"timeout")
	_to_three(false)
	_check(not boss.tender("money"),"no early tender")
	player.pos=Vector3(7.8,0,3.21)
	_elapse(2.2)
	for i:int in 2:boss.fire("boss_shadow")
	_elapse(.71)
	for i:int in 2:boss.fire("boss_mirror")
	_elapse(.57)
	_check(not boss.tender("tape") and boss.tender("money"),"tight transfer window")
	_check(trace.count("transfer")==1 and not boss.tender("money"),"single transfer")
	_spawn()
	boss.fire("boss_ally")
	_check("betray" in trace,"betrayal")
	_spawn()
	_elapse(2.8)
	boss.damage()
	_check(not boss._guard and boss.deposit==200,"no automatic dumpling")
	_check(boss.eat() and boss.deposit==300 and not boss.eat(),"one manual meal capped")
	_check(boss.snapshot().damage==1,"healing never erases damage")
	for i in 3:
		_elapse(2.1)
		boss.damage()
	_check(boss.deposit==0 and trace.count("lose")==1,"deposit")
	_spawn()
	player.pos = Vector3(-6,0,5.33)
	player.circuits.tv = false
	player.speed = 4.8
	_elapse(4.41)
	_check(boss._stun>0. and boss._ally_times[0]>0.,"403 flash")
	for i in 8:
		boss.fire("boss_meter")
	player.pos = Vector3(7.8,0,3.33)
	player.speed = 0.
	_elapse(4.16)
	player.pos = Vector3(-6,0,-5.57)
	_elapse(6.08)
	_check(boss._hazards.size()==2,"two stools")
	_elapse(2.)
	_check("boss_clause" in boss.targets,"notice")
	boss._grace = 0.
	boss._guard = false
	var before := boss.deposit
	boss.fire("boss_body")
	_check(boss.deposit<before,"blue ceasefire")
	for i in 3:
		boss.interact("altar","incense")
	_check(boss._hazards.is_empty(),"gold wave")
	boss.free()
	await process_frame
	print("BOSS ROUTE / failures = ",result)
	quit(1 if result>0 else 0)
