extends "res://tests/story_stage.gd"
## Verifies the director through the ordinary game scene, including teardown,
## replays, the shared camera and the saved lease. Optional stills are for review.
const OPENING:=[.45,1.54,2.76,3.88,5.3,6.09,7.16,8.9,10.47,11.1,12.2,13.72,14.88,15.83]
const INSIDE:=[16.93,18.27,19.04,19.83,20.77,21.85,22.51,23.02,23.86,24.86,25.38,27.42,
	29.13,30.36,31.88,33.,34.76,36.42,38.08,40.56,42.76,44.77,46.23,46.61,47.31,48.48,50.01,
	51.88,54.65,55.86,56.83,57.16,57.65,58.48,59.22,60.06,61.79,63.81,64.66]
const SHOTS:=[[],[1.36,4.96,7.48,11.61,14.1],[1.56,4.5,8.21,11.22,15.1],
	[2.29,5.24,7.19,9.42,13.8],[1.87,4.76,7.32,9.2,13.3],[1.42,4.51,6.8,9.9,14.41],
	[1.61,3.55,6.53,8.3,10.2,13.05],[1.5,4.89,6.9,9.3],[1.71,4.,5.69,9.11],[1.59,4.29,6.58,9.22]]
const LENGTHS:=[65.,15.,16.,15.,14.,15.,14.,10.,10.,10.]

func _ready()->void:
	var args:=OS.get_cmdline_user_args()
	RuleNotebook.save_path=""
	if not args.is_empty() and args[0]!="-":
		out=args[0]
		DirAccess.make_dir_recursive_absolute(out)
	stage=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	stage.ledger.path="user://cinema_test_"+str(Time.get_ticks_usec())+".json"
	add_child(stage)
	get_window().focus_exited.disconnect(stage._lost_focus)
	stage._set_option("mobile",args.has("mobile"))
	stage._set_option("low",args.has("low"))
	stage.ui.inspect=true
	await wait_frames(5)
	stage.set_physics_process(false)
	game=stage.story
	if not "cinema" in stage:
		push_error("Story needs a real-time 3D exterior and individual endings before titles")
		await preload("res://tests/scene_teardown.gd").release(stage)
		get_tree().quit(1)
		return
	var cam:Camera3D=stage.lens
	var previous:Environment=cam.environment
	var mask:int=cam.cull_mask
	var old_history:Dictionary=game.history.duplicate(true)
	stage.command("prologue")
	await wait_frames()
	var first:=cam.global_position
	if not "ends" in args:
		for t:float in OPENING+INSIDE:
			game.advance(t-game.s.age)
			await wait_frames()
			check(cam.current and mask==cam.cull_mask and cam.global_position.is_finite(),"camera "+str(t))
			check((t>=16.)==stage.room.visible,"change of set "+str(t))
			check((t<16.)==is_instance_valid(stage.cinema.outside),"exterior lifetime "+str(t))
			if t<16.:check(cam.global_position.distance_to(first)>.01,"parallax "+str(t))
			else:check(cam.environment==previous,"interior light restored "+str(t))
			if t>46.5 and t<48.:
				var stub:Node3D=stage.props.inserts.blue
				var uv:=cam.unproject_position(stub.global_position)/get_viewport().get_visible_rect().size
				check(uv.x>.18 and uv.x<.82 and uv.y>.23 and uv.y<.74,"pencil contact in frame "+str(uv))
				check(stub.global_position.y-.085*absf(cos(stub.rotation.z))>.001,"pencil tip above floor")
			if t>=56.8 and t<57.3:
				check(cam.global_position.distance_to(Vector3(.0,1.55,3.75))<.238,"the lens must reach the reverse eye")
				check(stage.props.inserts.root.get_node_or_null("VisitorGlass")!=null,"other side of the lock")
			if t>1.:check("skip" in stage.ui.hits,"skippable "+str(t))
			if t<16. or not args.has("street"):await shot("open_%05d"%roundi(t*1000.))
			if absf(t-3.88)<.001:
				var pose:=cam.global_transform
				stage.command("pause")
				game.advance(2.)
				await wait_frames(4)
				check(cam.global_transform.is_equal_approx(pose) and is_equal_approx(game.s.age,t),"pause exterior")
				stage.command("pause")
	stage.command("skip")
	await wait_frames()
	check(game.s.mode=="menu" and game.history==old_history and cam.environment==previous,"replay opening leaves lease intact")
	check(not stage.cinema.grade.visible and not is_instance_valid(stage.cinema.outside),"exterior released")
	if not args.has("street") and not args.has("intro"):
		game.history.cases=[1,2,3,4,5,6]
		game.history.awards=[3]
		var sealed:Dictionary=game.history.duplicate(true)
		for no:int in [1,2,4,5,6,3]:
			game.replay(no)
			await wait_frames(3)
			for ep:int in (4 if no==3 else 1):
				var idx:=no if ep==0 else ep+6
				check(game.s.ep==ep and is_equal_approx(game.s.end_duration,LENGTHS[idx]),"duration "+str(idx))
				for t:float in SHOTS[idx]:
					game.advance(t-game.s.age)
					await wait_frames()
					check(not stage.room.visible and stage.cinema.grade.visible and cam.current,"full-frame reel "+str(idx))
					check("forward" in stage.ui.hits and stage.cinema.reel_id==idx,"forward and active reel "+str(idx))
					await shot("end_%02d_%05d"%[idx,roundi(t*1000.)])
				if no==3 and ep<3:game.advance(LENGTHS[idx]+.01-game.s.age)
			stage.command("forward")
			await wait_frames(5)
			check(stage.room.visible and not stage.cinema.grade.visible and game.s.mode=="menu","return to lobby")
			check(cam.environment==previous and mask==cam.cull_mask and not is_instance_valid(stage.cinema.ending),"return lens")
			check(game.history==sealed,"replay does not grant duplicate awards")
	var book:Dictionary=game.checkpoint.duplicate(true)
	game.replay(0)
	await wait_frames()
	stage.command("skip")
	await wait_frames()
	check(game.checkpoint==book and not is_instance_valid(stage.cinema.outside) and cam.environment==previous,"early skip")
	for problem:String in stage.ui.bounds_errors:check(false,problem)
	print("CINEMA checks=",count," errors=",errors)
	await preload("res://tests/scene_teardown.gd").release(stage)
	get_tree().quit(int(errors>0))
