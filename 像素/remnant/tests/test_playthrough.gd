extends SceneTree
## End-to-end interactions in the shipping scene. Test actors are moved to legal standing positions
## between objectives so traversal and encounter timing do not randomize mission-state regressions.
const MainScene = preload("res://remnant/main.tscn")
var game
var checks := 0
var failures := 0
var files: Array[String] = []
var folder := ""
var scene_number := 0

func _initialize() -> void:
	call_deferred("_exercise")

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _exercise() -> void:
	folder=OS.get_environment("REMNANT_TEST_TEMP")
	if folder.is_empty(): folder="user://"
	for visit in range(1,4):
		for seal in [false,true]:
			await _deploy(visit)
			if seal: await _seal_route(visit)
			else: await _normal_route(visit)
			if is_instance_valid(game):
				root.remove_child(game)
				game.queue_free()
				game=null
			await process_frame
			if failures>0: break
		if failures>0: break
	if failures==0: await _legacy_death()
	for file in files:
		for ext in ["",".prev"]:
			if FileAccess.file_exists(file+ext):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(file+ext))
	print("REMNANT_PLAYTHROUGH checks=%d failures=%d"%[checks,failures])
	quit(1 if failures else 0)

func _legacy_death() -> void:
	var path:=folder.path_join("civilization-legacy-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()])
	files.append(path)
	var legacy=preload("res://remnant/rules/run.gd").new()
	legacy.load_profile(path)
	_check(legacy.start_run(),"legacy campaign begins")
	legacy.interact("curio")
	legacy.save_field({"zone":"B1","walker":{"hp":0}})
	for launch in 2:
		var restored=MainScene.instantiate()
		restored.profile_path=path
		restored.controls_path=""
		root.add_child(restored)
		await process_frame
		var profile:Dictionary=restored.rules.profile
		_check(not restored.rules.active and profile.pending.is_empty(),"legacy dead run cannot resume")
		_check(profile.day==1 and profile.settled_run_ids.size()==1,"legacy settlement is durable and idempotent")
		_check(profile.last_result.get("outcome")=="FAILED" and profile.corpse.get("zone")=="B1","death result keeps its original zone")
		_check(restored.panel==("result" if launch==0 else "home"),"first launch shows the recovered result only once")
		root.remove_child(restored)
		restored.free()

func _deploy(visit: int) -> void:
	scene_number+=1
	var path:=folder.path_join("civilization-scene-%d-%d-%d.json" % [OS.get_process_id(),Time.get_ticks_usec(),scene_number])
	files.append(path)
	game=MainScene.instantiate()
	game.profile_path=path
	game.controls_path=path+".bindings.cfg"
	files.append(game.controls_path)
	root.add_child(game)
	await process_frame
	_check(game.panel=="home","shop is the default entry")
	game._action("start" if visit==1 else "practice/%d"%visit)
	await physics_frame
	await physics_frame
	_check(game.panel=="field" and game.field.walker.camera.current and game.rules.visit==visit,"visit %d deployed with tactical camera"%visit)
	if scene_number==1:
		await _field_instruments()
	if scene_number==5:
		game.controls.bind("interact",KEY_B)
		_check(_focus("battery1"),"battery is reachable before rebinding test")
		_key(KEY_F,true)
		await process_frame
		_key(KEY_F,false)
		await process_frame
		_check(game.rules.battery_count()==0,"old interaction key does not collect the battery")
	for mob in game.field.enemies.values():
		if is_instance_valid(mob): mob.set_physics_process(false)

func _field_instruments() -> void:
	var walker=game.field.walker
	var target: Vector3=game.field.station.marker("supply")
	walker.aim_at(walker.camera.unproject_position(target))
	_check(game.field.closest()!="supply","supply starts outside arm's reach")
	_check(game.field.light_contact()=="supply","the lamp reveals the first distant repair box")
	game._action("torch_click")
	_check(not walker.lamp_on and game.field.light_contact().is_empty(),"HUD lamp toggle removes distant glint")
	game._action("torch_click")
	game.ui.instruments.walking_changed.emit(Vector2.RIGHT)
	_check(walker.pad_axis==Vector2.RIGHT,"HUD direction control reaches the player")
	game._page("map")
	_check(walker.pad_axis==Vector2.ZERO and not walker.control_enabled,"opening a menu releases the direction control")
	game._resume()
	await process_frame
	game.ui.instruments.update_readings(game.rules,game.field,game.controls,game._objective(),"")
	_check(not game.ui.instruments.minimap.walls.is_empty(),"field map is sourced from physical station walls")
	_key(KEY_D,true)
	await process_frame
	game.get_window().focus_exited.emit()
	_check(game.panel=="pause" and not walker.control_enabled,"losing window focus pauses an active expedition")
	_check(walker._movement_axis().is_zero_approx(),"held key is cleared when focus moves to the browser host")
	_key(KEY_D,false)
	game._resume()

func _key(code: Key, pressed: bool) -> void:
	var event:=InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _focus(id: String) -> bool:
	var station=game.field.station
	var walker=game.field.walker
	var pos: Vector3=station.marker(id)
	var space: PhysicsDirectSpaceState3D=station.get_world_3d().direct_space_state
	var capsule:=CapsuleShape3D.new()
	capsule.radius=0.32
	capsule.height=1.72
	for radius in [1.7,1.25,2.05,0.9,2.45]:
		for side in 12:
			var xz:=Vector3.BACK.rotated(Vector3.UP,TAU*side/12.0)*float(radius)
			var probe:=pos+xz
			var down:=PhysicsRayQueryParameters3D.create(probe+Vector3.UP*0.9,probe-Vector3.UP*2.2,1)
			var floor_hit:=space.intersect_ray(down)
			if floor_hit.is_empty() or floor_hit.normal.y<0.78: continue
			if absf(floor_hit.position.y-(pos.y-1))>0.63: continue
			var feet:Vector3=floor_hit.position+Vector3.UP*0.025
			var volume:=PhysicsShapeQueryParameters3D.new()
			volume.shape=capsule
			volume.transform=Transform3D(Basis.IDENTITY,feet+Vector3.UP*0.87)
			volume.collision_mask=1
			if not space.intersect_shape(volume,1).is_empty(): continue
			var ray:=PhysicsRayQueryParameters3D.create(feet+Vector3.UP*1.02,pos,1)
			var blocked:=space.intersect_ray(ray)
			if not blocked.is_empty() and blocked.position.distance_to(pos)>0.95: continue
			walker.position=feet
			walker.velocity=Vector3.ZERO
			walker.camera.sync_position(0)
			var point:Vector2=walker.camera.unproject_position(pos)
			var motion:=InputEventMouseMotion.new()
			motion.position=point
			root.warp_mouse(point)
			root.push_input(motion,true)
			walker.aim_at(point)
			if game.field.closest()==id: return true
	return false

func _use(id: String, seconds:=0.0) -> void:
	var focused:=_focus(id)
	_check(focused,"%s has a legal pointer interaction from standing floor"%id)
	if not focused: return
	var code: Key=game.controls.bindings["interact"] as Key
	_key(code,true)
	await process_frame
	if seconds>0 and game.rules.active:
		game.field._process(seconds+0.03)
	_key(code,false)
	await process_frame

func _normal_route(visit: int) -> void:
	var rules=game.rules
	if visit==1: _western_shortcut()
	await _use("curio")
	await _use("battery1")
	await _use("battery2")
	_check(rules.battery_count()==2,"visit %d: both quest cells"%visit)
	if visit==2:
		await _use("root1",2.0)
		await _use("root2",2.0)
	if visit==3:
		await _use("fuse")
		await _use("backup",3.0)
	var exit_id:String=rules.exit_id()
	await _use(exit_id)
	_check(rules.shaft_state=="running" and rules.battery_count()==0,"visit %d: atomic installation at %s"%[visit,exit_id])
	if failures: return
	var required:float=[25.0,30.0,40.0][visit-1]
	_check(rules.shaft_left>required-1 and rules.shaft_left<=required,"visit %d: published defense duration"%visit)
	_walk_into_open_exit(exit_id,required)
	await process_frame
	_check(not rules.active and rules.last_result.get("outcome","")=="EXTRACTED","visit %d: complete ordinary extraction"%visit)
	if visit==1:
		_check(rules.profile.day==1 and not rules.profile.closed and rules.profile.days_remaining==5,"ordinary extraction updates day and rift deadline")
		_check(not rules.last_result.kept.is_empty(),"carried curio is transferred to shop")
	else:
		_check(rules.profile.day==0 and rules.profile.entries_used==0,"practice leaves campaign unchanged")

func _ground_at(x: float,z: float) -> Vector3:
	var query:=PhysicsRayQueryParameters3D.create(Vector3(x,1.0,z),Vector3(x,-5.2,z),1)
	var hit:Dictionary=game.field.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or hit.normal.y<0.75: return Vector3.INF
	return hit.position+Vector3.UP*0.025

func _shortcut_sample(x: float,z: float) -> void:
	var feet:=_ground_at(x,z)
	_check(feet.is_finite(),"shortcut sample has a standing surface")
	if feet.is_finite():
		game.field.walker.position=feet
		game.field._process(1.0/60.0)

func _western_shortcut() -> void:
	var stats:Dictionary=game.rules.stats
	for z in [3.0,-3.5,-10.0]: _shortcut_sample(0.4,z)
	_check(stats.get("shortcut",0)==0,"parallel central ramp cannot count as western shortcut")
	_shortcut_sample(-12.6,3.0)
	_shortcut_sample(-12.6,-3.5)
	_shortcut_sample(0.4,-3.5)
	_shortcut_sample(-12.6,-10.0)
	_check(stats.get("shortcut",0)==0,"leaving the ramp breaks an incomplete traversal")
	for z in [-10.0,-3.5,3.0,3.1]: _shortcut_sample(-12.6,z)
	_check(stats.get("shortcut",0)==1,"reaching both western landings counts once")
	for z in [0.0,-4.0,-10.0]: _shortcut_sample(-12.6,z)
	_check(stats.get("shortcut",0)==2,"returning the full length counts a second traversal")

func _walk_into_open_exit(id: String,required: float) -> void:
	var field=game.field
	var walker:CharacterBody3D=field.walker
	var marker:Vector3=field.station.marker(id)
	var approach:=_ground_at(marker.x,marker.z-2.1)
	_check(approach.is_finite(),"%s approach has a supporting floor"%id)
	if not approach.is_finite(): return
	walker.position=approach
	walker.velocity=Vector3.ZERO
	field._process(required+0.05)
	_check(game.rules.active and game.rules.shaft_state=="open","standing outside automatic exit does not extract")
	for step in 16:
		if not game.rules.active: break
		# Use the production capsule against the open station. No F input or objective teleport.
		if walker.move_and_collide(Vector3.BACK*0.08): break
		field._process(1.0/60.0)
	var offset:=walker.position-marker
	_check(Vector2(offset.x,offset.z).length()<=1.15,"%s has a collision-free walk into its trigger"%id)
	_check(not game.rules.active and game.rules.last_result.get("outcome")=="EXTRACTED","entering open %s extracts without a keypress"%id)

func _seal_route(visit: int) -> void:
	var rules=game.rules
	await _use("blast")
	_check(not rules.blast_open,"station key required")
	await _use("station_key")
	_check(rules.token and rules.battery_count()==0,"key acquired by stealth without batteries")
	await _use("blast")
	_check(rules.blast_open,"key opens the physical arena")
	if failures: return
	var boss
	for enemy in game.field.enemies.values():
		if is_instance_valid(enemy) and enemy.kind=="boss": boss=enemy
	_check(is_instance_valid(boss),"boss in arena")
	if not is_instance_valid(boss): return
	var station=game.field.station
	game.field.walker.position=station.marker("pillar")+Vector3(4,-1.2,3)
	game.field._process(0.12)
	# The combat fixture covers gun-to-mask raycasts and shields. Damage here drives the encounter signals.
	boss.take_hit(ceili(boss.max_hp*0.51))
	_check(rules.boss_dark and boss.enraged,"visit %d: boss triggers persistent phase two"%visit)
	boss.take_hit(boss.max_hp)
	await physics_frame
	_check(rules.boss_dead and not rules.sealed,"boss defeat exposes the intact core")
	await _use("pillar",3.0)
	_check(rules.sealed and rules.time_left>40 and rules.battery_count()==0,"manual core destruction replaces timer")
	if failures: return
	game.field._process(10.1)
	await _use("sun")
	await _use("lift",3.0)
	await process_frame
	_check(not rules.active and rules.last_result.get("outcome","")=="SEALED_ESCAPED","visit %d: emergency elevator escape"%visit)
	_check(not rules.last_result.kept.is_empty(),"optional sun relic extracted")
	if visit==1: _check(rules.profile.closed and rules.profile.day==1,"first visit can permanently seal")
	else: _check(not rules.profile.closed and rules.profile.day==0,"practice seal leaves campaign open")
