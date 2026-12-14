extends SceneTree
## Run with --headless for checks, or pass -- --shots=<existing directory> for renders.
const Room = preload("res://room404/world/room.gd")
var room: Room
var lens: Camera3D
var shots := ""
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
	room = Room.new()
	root.add_child(room)
	lens = Camera3D.new()
	root.add_child(lens)
	lens.fov = 70.
	await process_frame
	await physics_frame
	_check(room.targets.has("green") and room.targets.has("red"),"missing exits")
	_check(room.targets.has("stool"),"missing red stool")
	await _capture("01",1,Vector3(0,1.6,2.2),Vector3(0,1.644,-.2))
	_check(_cast(Vector3(0,1.6,2.2),room.targets.green+Vector3(0,0,.33))=="green","green door occluded")
	_check(_cast(Vector3(-2.5,1.6,-1.6),room.targets.red-Vector3(0,0,.34))=="red","red door occluded")
	await _capture("02",2,Vector3(-.09,1.6,-1.83),Vector3(0,1.48,4))
	await _capture("03",3,Vector3(1.45,1.59,.735),Vector3(.395,1.447,-3.39))
	await _capture("04",4,Vector3(1.62,1.589,-1.76),Vector3(3.3,1.555,-3.4))
	await _capture("05",5,Vector3(2.18,1.62,-.3),Vector3(3.9,1.246,-.4))
	await _capture("06",6,Vector3(-.853,1.5,.434),Vector3(-2.28,.534,-.4))
	await _capture("07",7,Vector3(0,1.603,.36),Vector3(-.8,3.6,-1.2))
	_check(room.targets.has("ceiling"),"missing hole")
	await _capture("08",8,Vector3(-.853,1.5,.434),Vector3(-2.28,.534,-.4))
	_check(_cast(Vector3(-.853,1.5,.434),room.targets.bed+Vector3(-.21,0,0))=="bed","debt code occluded")
	await _capture("09",9,Vector3(2.18,1.62,-.3),Vector3(3.9,1.246,-.4))
	await _capture("10",10,Vector3(.126,1.592,1.042),Vector3(.0,.94,4))
	_check(room.targets.has("flyer"),"missing ad")
	room.destroy("flyer")
	_check(not room.targets.has("flyer"),"visible destroyed ad")
	await _capture("11",11,Vector3(0,1.6,2.2),Vector3(0,1.01,-.2))
	_check(_cast(Vector3(0,1.6,2.2),Vector3(0,.61,-.28))=="table","glitched table occluded")
	await _capture("12",12,Vector3(-.177,1.59,-1.88),Vector3(0,1.29,4))
	await _capture("13",13,Vector3(2.35,1.62,.137),Vector3(-1.,1.556,-3.753),false)
	await _capture("14",14,Vector3(.126,1.592,1.042),Vector3(.0,.94,4))
	await _capture("15",15,Vector3(.0,2.0,2.2),Vector3(.0,1.34,-.72))
	_check(room.targets.table.y >= 2.8,"missing floating table")
	_check(_cast(Vector3(2.,2.1,1.8),Vector3(2.,-.4,1.8))=="floor","304 tiles lost their hit tag")
	_check(_cast(Vector3(0,2.,-.2),Vector3(0,3.3,-.2))=="table","missing first foothold")
	await _capture("boss",1,Vector3(.0,1.618,-.244),Vector3(0,1.719,3.245),true,1)
	await _capture("incense",1,Vector3(.0,1.618,.278),Vector3(2.815,1.719,-3.245),false,2)
	await _capture("contract",1,Vector3(.0,1.618,-.244),Vector3(0,1.719,3.245),false,3)
	_check(room.targets.has("contract"),"missing contract")
	_check(_cast(Vector3(0,1.6,-.244),Vector3(0,1.61,2.51))=="contract","contract occluded")
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.size = 12.6
	await _capture("menu",1,Vector3(10,11,10),Vector3(0,.99,0),true,0,"menu")
	await _capture("ending",1,Vector3(10,11,10),Vector3(0,.99,0),true,0,"win")
	print("404 world checks / failures = ",failures)
	quit(1 if failures else 0)


func _capture(title: String, event_id: int, origin: Vector3, look: Vector3,
		power := true, boss := 0, panel := "play") -> void:
	room.sync({"night":1 if not boss else 7,"events":[] if boss else [event_id],"resolved":[13] if event_id==13 else [],
		"power":power,"panel":panel,"boss":boss})
	room.set_diorama(panel != "play")
	lens.look_at_from_position(origin,look)
	if event_id == 15:
		lens.rotate_object_local(Vector3.FORWARD,PI)
	await physics_frame
	if shots.is_empty():
		return
	# Sample settled art, including props that enter after the night starts.
	room._motion.advance(1.31)
	for i in (36 if boss == 1 else 3):
		await process_frame
	await RenderingServer.frame_post_draw
	var output := root.get_texture().get_image()
	_check(output.save_png(shots.path_join("room_"+title+".png")) == OK,"capture failed")


func _check(ok: bool, detail: String) -> void:
	if not ok:
		push_error(detail)
		failures+=1


func _cast(a: Vector3, b: Vector3) -> String:
	var hit := room.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(a,b,1))
	return hit.collider.get_meta("tag","") if hit else ""
