extends "res://tests/story_stage.gd"
## Real apartment, game controls and physics. A thin foreground panel leaves
## the wall brick within the range of the ordinary interaction assist.
var _use_at:=Vector2.ZERO
var _apply_at:=Vector2.ZERO

func _ready()->void:
	var args:=OS.get_cmdline_user_args()
	touch=args.has("mobile")
	if args:
		out=args[0]
		DirAccess.make_dir_recursive_absolute(out)
	RuleNotebook.save_path=""
	stage=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	stage.ledger.path="user://kit-input-%s.json"%Time.get_ticks_usec()
	add_child(stage)
	get_window().focus_exited.disconnect(stage._lost_focus)
	stage.ui.inspect=true
	stage._set_option("mobile",touch)
	game=stage.story
	game.sound.connect(func(id:String,_anchor:String)->void:sounds.append(id))
	await wait_frames(8)
	await _turn_before_commit()
	await _occlusion(false)
	await _occlusion(true)
	await _valid_contact()
	await _assisted_contact()
	await _visible_edge()
	await _held_button()
	var path:String=stage.ledger.path
	await preload("res://tests/scene_teardown.gd").release(stage)
	for name:String in [path,path+".bak"]:
		if FileAccess.file_exists(name):DirAccess.remove_absolute(ProjectSettings.globalize_path(name))
	print("STORY KIT STAGE ",count," failures=",errors," touch=",touch)
	get_tree().quit(int(errors>0))

func _prepare(night:int=4)->void:
	game.night(night)
	game.interact("cabinet")
	game.choose("take_tool")
	game.interact("breaker")
	game.choose("power_light")
	game.choose("close")
	await wait_frames(6)
	check(game.s.hand=="tool" and game.s.f.tool_uses==4,"one equipped tool")
	await aim_at("brick1")
	sounds.clear()
	if touch:
		check("use" in stage.ui.hits and "fire" in stage.ui.hits,"visible touch controls")
		_use_at=stage.ui.hits.use.get_center()*stage.ui.u
		_apply_at=stage.ui.hits.fire.get_center()*stage.ui.u
	else:_apply_at=stage.ui.size*.5

func _turn_before_commit()->void:
	await _prepare()
	if touch:
		button(_use_at,true)
		Input.flush_buffered_events()
	stage.player.pitch=1.3
	stage.player.look(Vector2.ZERO,1.)
	check(stage.aim.use=="brick1" and stage._current_aim().use!="brick1","turn before the next physics tick")
	if touch:
		button(_use_at,false)
		Input.flush_buffered_events()
	else:await key(KEY_E)
	await wait_frames(3)
	_untouched("turning away before confirming")

func _panel()->StaticBody3D:
	var panel:=StaticBody3D.new()
	panel.collision_layer=1
	panel.set_meta("tag","wall")
	var shape:=BoxShape3D.new()
	shape.size=Vector3(.06,1.,1.)
	var collider:=CollisionShape3D.new()
	collider.shape=shape
	panel.add_child(collider)
	var mesh:=BoxMesh.new()
	mesh.size=shape.size
	var surface:=MeshInstance3D.new()
	surface.mesh=mesh
	panel.add_child(surface)
	stage.add_child(panel)
	var target:Vector3=stage.room.targets.brick1
	panel.global_position=target+target.direction_to(stage.player.camera.global_position)*.24
	return panel

func _occlusion(apply:bool)->void:
	await _prepare()
	var panel:=_panel()
	await wait_frames(4)
	var eye:Vector3=stage.player.camera.global_position
	var target:Vector3=stage.room.targets.brick1
	var ray:=PhysicsRayQueryParameters3D.create(eye,target,1|4|8|16)
	var hit:=panel.get_world_3d().direct_space_state.intersect_ray(ray)
	check(hit.get("collider")==panel and hit.position.distance_to(target)<.48,"panel covers the brick inside the assist tolerance")
	check(stage.aim.use!="brick1" and not game.s.verb,"occlusion suppresses the prompt and tool hint")
	if apply:
		await shot("blocked")
		button(_apply_at,true)
		await wait_frames(6)
		button(_apply_at,false)
	elif touch:
		button(_use_at,true)
		await wait_frames(1)
		button(_use_at,false)
	else:await key(KEY_E)
	await wait_frames(4)
	_untouched("blocked tool action" if apply else "blocked interaction")
	panel.queue_free()
	await wait_frames(3)

func _untouched(label:String)->void:
	check(game.s.f.tool_uses==4 and game.s.opened.is_empty() and "slip" not in game.s.proof,label)
	check("brick_chip" not in sounds,label+" has no impact")

func _valid_contact()->void:
	await _prepare()
	await shot("clear")
	await use_verb()
	check(game.s.opened==["brick1"] and "slip" in game.s.proof,"clear line of sight still opens the brick")
	check(game.s.f.tool_uses==3 and sounds.count("brick_chip")==1,"interaction spends once")

func _look_beside_center(offset:float)->String:
	var camera:Camera3D=stage.player.camera
	var target:Vector3=stage.room.targets.brick1+Vector3.BACK*offset
	var direction:=camera.global_position.direction_to(target)
	stage.player.yaw=atan2(-direction.x,-direction.z)
	stage.player.pitch=asin(direction.y)
	stage.player.look(Vector2.ZERO,1.)
	await wait_frames(4)
	var ray:=PhysicsRayQueryParameters3D.create(camera.global_position,camera.global_position-camera.global_basis.z*4.,1|4|8|16)
	var hit:=camera.get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.collider.get_meta("tag","") if hit else ""

func _assisted_contact()->void:
	await _prepare()
	var direct:=await _look_beside_center(.31)
	check(direct=="wall" and stage.aim.use=="brick1","nearby unobstructed brick still receives aim assist")
	await use_verb()
	check(game.s.opened==["brick1"] and game.s.f.tool_uses==3,"an assisted interaction spends once")

func _visible_edge()->void:
	await _prepare()
	var panel:=_panel()
	panel.scale=Vector3(1.,1.,.14)
	var direct:=await _look_beside_center(.17)
	check(direct=="brick1" and stage.aim.use=="brick1","a direct hit on a visible corner beats an obscured center")
	await use_verb()
	check(game.s.opened==["brick1"] and game.s.f.tool_uses==3,"visible corner is usable")
	panel.queue_free()
	await wait_frames(3)

func _held_button()->void:
	await _prepare(5)
	game.s.ghosts.mirror="fake"
	await aim_at("mirror")
	button(_apply_at,true)
	await wait_frames(6)
	check(game.s.f.tool_uses==3 and sounds.count("glass_stress")==1,"one accepted tool action")
	await aim_at("brick2")
	await wait_frames(18)
	button(_apply_at,false)
	await wait_frames(3)
	check(game.s.f.tool_uses==3 and not game.s.opened and "brick_chip" not in sounds,"holding over another valid object does not spend again")
