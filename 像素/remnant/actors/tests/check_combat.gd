extends SceneTree
## Drives the tactical camera, actor hitboxes and actual world collisions at fixed physics ticks.
const Walker := preload("res://remnant/actors/walker.gd")
const Sentinel := preload("res://remnant/actors/sentinel.gd")
const Perception := preload("res://remnant/actors/perception.gd")
var failed := 0
var total := 0
var scene := Node3D.new()
var hunter := Walker.new()
var noises: Array = []
var rages := 0
var defeated := 0

func _initialize() -> void:
	call_deferred("_run")

func _wall(at: Vector3, extent: Vector3) -> StaticBody3D:
	var node := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size=extent
	var collider:=CollisionShape3D.new()
	collider.shape=shape
	node.add_child(collider)
	node.position=at
	scene.add_child(node)
	return node

func _mob(kind: String, position: Vector3, visit := 1, affixes: Array = []) -> CharacterBody3D:
	var mob := Sentinel.new()
	mob.kind=kind
	mob.target=hunter
	mob.configure_visit(visit,affixes)
	mob.position=position
	scene.add_child(mob)
	mob.set_physics_process(false)
	return mob

func _key(code: Key) -> void:
	var evt := InputEventKey.new()
	evt.physical_keycode=code
	evt.pressed=true
	hunter._unhandled_input(evt)

func _run() -> void:
	root.add_child(scene)
	_wall(Vector3(0,-0.5,0),Vector3(45,1,45))
	scene.add_child(hunter)
	hunter.noise_emitted.connect(func(_point, power): noises.append(power))
	var dummy = _mob("puppet",Vector3(0,0,-5))
	for i in 4: await physics_frame
	hunter.set_physics_process(false)
	_check(hunter.camera.current and hunter.camera.projection==Camera3D.PROJECTION_ORTHOGONAL, "orthographic camera")
	_check(absf(rad_to_deg(asin(-(-hunter.camera.global_basis.z).y))-40)<0.01,"40 degree presentation pitch")
	_check(hunter.ammo==6 and hunter.reserve==24,"six rounds and twenty-four reserve")
	await _check_field_movement()
	hunter.aim_at(hunter.camera.unproject_position(dummy.weak_points()[0]))
	_check(hunter.target_ray(16).get("collider")==dummy,"world pointer selects visible mask")
	_check(hunter.torch_reaches(dummy.aim_point()),"lamp reaches a puppet inside its optical cone")
	_check(not hunter.torch_reaches(hunter.global_position+Vector3(6,1,4)),"lamp misses a cache outside the cone")
	dummy._physics_process(1.0/60)
	_check(dummy.light_suppressed(),"puppet recoils and slows under direct light")
	var cover:=_wall(Vector3(0,0.95,-2.5),Vector3(1.5,1.90,0.35))
	for i in 2: await physics_frame
	_check(hunter.target_ray(16).get("collider")==cover,"muzzle trace stops at hard cover")
	_check(not hunter.torch_reaches(dummy.aim_point()),"hard cover blocks inspection and suppression even inside the cone")
	hunter._lamp._physics_process(1.0)
	_check(hunter._lamp._spans[7]<3.0,"rendered central dust ray ends on hard cover")
	dummy._physics_process(1.0/60)
	_check(not dummy.light_suppressed(),"cover releases the puppet even when the pointer remains on it")
	scene.remove_child(cover)
	cover.queue_free()
	await physics_frame
	hunter._lamp._physics_process(1.0)
	_check(hunter._lamp._spans[7]>3.0,"dust ray expands when the cover is removed")
	hunter._shoot()
	_check(dummy.hp==0 and hunter.ammo==5 and noises.back()==40.0,"revolver shatters mask and emits report")
	_key(KEY_T)
	_check(not hunter.lamp_on,"T switches torch")
	_check(not hunter.torch_reaches(Vector3(0,1,-4)),"extinguished lens cannot inspect a nearby object")
	_key(KEY_T)
	hunter.take_hit(25,"bleed")
	hunter._update_bleeding(2)
	_check(hunter.hp==71 and hunter.bleeding,"nonstacking bleed")
	_check(hunter.use_bandage() and hunter.hp==91 and not hunter.bleeding,"first aid")
	hunter.grant_smg()
	_key(KEY_2)
	_check(hunter.ammo==30 and hunter.weapon_name.contains("冲锋枪"),"secondary weapon")
	_key(KEY_1)
	_check(hunter.ammo==5,"independent magazine")
	hunter._attack_delay=0
	_key(KEY_V)
	_check(noises.back()<=5 and hunter.ammo==5,"V silent shove")
	var player_saved:=hunter.snapshot()
	hunter.add_ammo(50)
	hunter.restore_snapshot(player_saved)
	_check(hunter.reserve==24 and hunter.has_smg,"player snapshot restores equipment")
	hunter.set_control(false)
	hunter.request_reload()
	_check(not hunter.is_reloading(),"paused HUD cannot trigger a reload")
	hunter.set_control(true)
	hunter.request_reload()
	_check(hunter.is_reloading() and hunter.ammo==5,"HUD reload starts a timed magazine action")
	hunter._physics_process(1.11)
	_check(not hunter.is_reloading() and hunter.ammo==6 and hunter.reserve==23,"HUD reads the settled reload and actual reserves")
	var perception:=Perception.new()
	perception.observe(Vector3(3,0,0),65)
	_check(perception.stage==2 and perception.last_point==Vector3(3,0,0),"noise search state")
	perception.tick(3,false)
	_check(perception.stage==1,"awareness hysteresis")
	var dog = _mob("dog",Vector3(8,0,-3),2,["sound"])
	dog.hear_noise(hunter.position,2)
	_check(dog.perception.value==0,"quiet step outside hearing")
	dog.hear_noise(hunter.position,40)
	_check(dog.perception.stage>=1 and dog.hp==46,"report investigated and visit scaling")
	var guard = _mob("guard",Vector3(0,0,-5))
	guard.rotation.y=PI
	guard.receive_strike(45,guard.aim_point(),"shot")
	_check(guard.hp==300,"shield blocks frontal ballistic damage")
	guard.rotation.y=0
	guard.receive_strike(45,guard.weak_points()[0],"shot")
	_check(guard.hp==165,"rear node triple damage")
	var boss = _mob("boss",Vector3(0,0,-9),3)
	boss.rage_started.connect(func(): rages+=1)
	boss.defeated.connect(func(_kind): defeated+=1)
	boss.take_hit(50)
	_check(boss.hp==1560,"dormant boss & independent visit stats")
	boss.set_awake(true)
	boss.receive_strike(45,boss.aim_point(),"shot")
	_check(boss.hp==1560 and boss.weak_mask_count()==3,"three independent shields block body hits")
	var first: Vector3=boss.weak_points()[0]
	boss.receive_strike(45,first,"shot")
	boss.receive_strike(45,first,"shot")
	var enemy_saved: Dictionary=boss.snapshot()
	boss.receive_strike(45,boss.weak_points()[0],"shot")
	boss.restore_snapshot(enemy_saved)
	_check(boss.weak_mask_count()==2 and boss._mask_hp[1]==75,"restore exact shield state")
	for point in boss.weak_points().duplicate():
		boss.receive_strike(45,point,"shot")
		boss.receive_strike(45,point,"shot")
	_check(boss.weak_mask_count()==0,"all three masks permanently broken")
	boss.receive_strike(790,boss.aim_point(),"shot")
	boss.receive_strike(1,boss.aim_point(),"shot")
	_check(boss.enraged and rages==1,"single half-health phase change")
	boss.take_hit(2000)
	_check(defeated==1,"single final defeat")
	await _settings_and_scout()
	print("Combat fixture: %d checks, %d failure(s)." % [total,failed])
	scene.queue_free()
	await process_frame
	quit(1 if failed>0 else 0)

func _settings_and_scout() -> void:
	var folder:=OS.get_environment("REMNANT_TEST_TEMP")
	if folder.is_empty(): folder="user://"
	var path:=folder.path_join("controls-test-%d-%d.cfg"%[OS.get_process_id(),Time.get_ticks_usec()])
	var control=preload("res://remnant/actors/controls.gd").new()
	control.load_settings(path)
	_check(control.key_name("interact")=="F" and control.key_name("torch")=="T","missing config provides usable defaults")
	control.bind("torch",KEY_L)
	control.bind("interact",KEY_B)
	control.set_camera(58,0.15)
	var other=preload("res://remnant/actors/controls.gd").new()
	other.load_settings(path)
	_check(other.key_name("torch")=="L" and other.key_name("interact")=="B","rebound controls survive reload")
	_check(other.angle==58 and is_equal_approx(other.lookahead,0.15),"angle and lookahead persist")
	other.bind("interact",KEY_L)
	_check(other.key_name("interact")=="B","duplicate bindings retain prior action")
	hunter.controls=other
	var light: bool=hunter.lamp_on
	_key(KEY_T)
	_check(hunter.lamp_on==light,"released torch binding has no effect")
	_key(KEY_L)
	_check(hunter.lamp_on!=light,"rebound input toggles lamp")
	hunter.search_light()
	_check(hunter._search_light.visible and hunter._search_light_left>0 and not hunter.lamp_on,"brooch search light independent of tactical lamp")
	other.reset_defaults()
	other.load_settings(path)
	_check(other.key_name("interact")=="F" and other.angle==40,"reset restores stored defaults")
	other.set_camera(55,0.2)
	other.load_settings(path)
	_check(other.angle==55,"previously chosen 55 degree framing is preserved")
	var partial:=ConfigFile.new()
	partial.set_value("keys","interact",KEY_B)
	partial.set_value("camera","angle",{"bad":1})
	partial.set_value("camera","lookahead",NAN)
	_check(partial.save(path)==OK,"can write a partial settings fixture")
	other.load_settings(path)
	_check(other.key_name("interact")=="B" and other.key_name("up")=="W","missing actions use the default key")
	_check(other.angle==40 and is_equal_approx(other.lookahead,0.20),"invalid camera values retain safe framing")
	partial.set_value("keys","torch",KEY_W)
	partial.save(path)
	other.load_settings(path)
	_check(other.bindings==other.DEFAULTS,"conflicting file bindings recover the keyboard layout")
	partial.set_value("keys","torch",["bad"])
	partial.save(path)
	other.load_settings(path)
	_check(other.bindings==other.DEFAULTS,"malformed persisted key cannot disable game input")
	var body: Vector3=hunter.position
	hunter.begin_scout()
	_check(hunter.scout_left==6.0 and hunter.camera.followed!=hunter,"scout camera follows the independent wisp")
	var start:Vector3=hunter.scout_position()
	var barrier:=_wall(start+Vector3.RIGHT*0.55,Vector3(0.2,1.6,2))
	await physics_frame
	await physics_frame
	hunter._move_scout(Vector3.RIGHT)
	_check(hunter.scout_position().distance_to(start)<0.01,"solid walls stop the wisp")
	barrier.add_to_group("remnant_spirit_passage")
	hunter._move_scout(Vector3.RIGHT)
	_check(hunter.scout_position().x>start.x+0.8 and hunter.position==body,"only the wisp traverses the designated screen")
	var health_before:int=hunter.hp
	hunter._hit_grace=0
	hunter.take_hit(10)
	_check(hunter.hp==health_before-10 and hunter.scout_left>0,"the physical body can be wounded while scouting")
	var saved:Dictionary=hunter.snapshot()
	hunter._update_scout(6.1)
	_check(hunter.scout_left==0 and hunter.camera.followed==hunter,"wisp expires and camera returns to the body")
	hunter.restore_snapshot(saved)
	_check(hunter.scout_left>0 and hunter.scout_position().x>start.x+0.8,"wisp duration and position survive reload")
	for suffix in ["",".writing"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))

func _check(ok: bool, label: String) -> void:
	total+=1
	if not ok:
		failed+=1
		push_error("Combat fixture: "+label)

func _movement_key(code: Key, pressed: bool, physical := true) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code if physical else KEY_NONE
	event.pressed = pressed
	root.push_input(event, true)

func _check_field_movement() -> void:
	var start := hunter.position
	var cam := hunter.camera
	var settings = hunter.controls
	var north := (-cam.global_basis.z).slide(Vector3.UP).normalized()
	_check(absf(north.x)>0.35 and north.z < -0.6,"oblique camera exposes two sides of station props")
	_movement_key(KEY_UP,true)
	_movement_key(KEY_W,true)
	_movement_key(KEY_W,false)
	_check(hunter._movement_axis()==Vector2.UP,"releasing W keeps a simultaneously held up arrow active")
	for i in 20: hunter._physics_process(1.0/60.0)
	_movement_key(KEY_UP,false)
	var displacement := hunter.position-start
	_check(displacement.dot(north)>0.85 and absf(displacement.dot(cam.global_basis.x))<0.01,"held arrow moves up the screen in physical world")
	for i in 15: hunter._physics_process(1.0/60.0)
	_check(Vector2(hunter.velocity.x,hunter.velocity.z).length()<0.001,"released key brakes to a complete stop")
	_movement_key(KEY_D,true,false)
	_check(hunter._movement_axis().x>0.99,"logical-only fallback from browser keyboard reaches movement")
	hunter.pad_axis=Vector2.UP
	var combined := hunter._movement_axis()
	_check(is_equal_approx(combined.length(),1.0) and combined.x>0.7 and combined.y < -0.7,"on-screen pad blends with keys at constant top speed")
	hunter.set_control(false)
	hunter.set_control(true)
	_check(hunter._movement_axis().is_zero_approx(),"menu handoff clears held input")
	_movement_key(KEY_D,false,false)
	settings.bind("torch",KEY_RIGHT)
	_movement_key(KEY_RIGHT,true)
	_check(hunter._movement_axis().is_zero_approx(),"explicit arrow reassignment disarms its movement alias")
	_movement_key(KEY_RIGHT,false)
	settings.reset_defaults()
	if not hunter.lamp_on: hunter.toggle_torch()
	hunter.position=start
	hunter.velocity=Vector3.ZERO
	cam.sync_position(0)
