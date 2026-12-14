extends SceneTree
## Deterministic sampled animation checks, no timers, no contaminated user saves.
## Optional -- --shots=<existing folder> with the renderer enabled.
const Room := preload("res://room404/world/room.gd")
var room := Room.new()
var p: Dictionary
var lens := Camera3D.new()
var shots := ""
var failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots=arg.trim_prefix("--shots=")
	root.add_child(room)
	room.set_process(false)
	root.add_child(lens)
	p=room._parts
	await physics_frame
	await _speech()
	await _tour()
	await _home()
	await _visit()
	print("ROOM404 MOTION / failures = ",failed)
	quit(1 if failed else 0)


func _speech() -> void:
	room.sync({"panel":"tour","night":1,"events":[1]})
	room.tour_pose("landlady",.48)
	var owner: Node3D = p.aunt.get_node("Mouth")
	var rest := owner.transform
	room.tour_pose("landlady",.57)
	_check(owner.transform.is_equal_approx(rest),"silent landlady kept mouthing words")
	_aim(Vector3(0,1.81,.15),Vector3(0,1.87,2.85),53.)
	await _syllables("landlady",owner)
	room.set_speech("landlady",.74)
	var spoken := owner.transform
	room.tour_pose("landlady",.69)
	_check(owner.transform.is_equal_approx(spoken),"tour pose overwrote speech")
	room.end_tour()
	_check(owner.transform.is_equal_approx(rest),"skip left an open mouth")
	room.sync({"panel":"tour","night":1,"events":[3]})
	room.tour_pose("tv",.81)
	_aim(Vector3(.43,1.53,-.38),Vector3(.2,1.6,-3.18),48.)
	await _syllables("tv",p.visitor.get_node("Torso/Head/Mouth"))
	room.end_tour()
	room.sync({"panel":"play","night":2,"events":[5]})
	room._process(.62)
	_aim(Vector3(2.18,1.62,-.3),Vector3(3.9,1.246,-.4),57.)
	await _syllables("mirror",p.worker_head.get_node("Mouth"))
	room.sync({"panel":"play","night":2,"events":[7]})
	room._process(1.15)
	_aim(Vector3(-.55,1.72,-.32),Vector3(-.8,3.31,-1.2),52.)
	await _syllables("elder",p.elder.get_node("Mouth"))
	room.sync({"panel":"play","night":7,"boss":1})
	room.set_speech("landlady",.74)
	room._process(.482)
	_check(owner.transform.is_equal_approx(spoken),"inspection overwrote speech")
	room.set_speech("tv",.46)
	_check(owner.transform.is_equal_approx(rest),"previous speaker stayed active")
	room.set_speech("landlady",.74)
	room.set_speech("offscreen",1.)
	_check(owner.transform.is_equal_approx(rest),"unknown actor did not release previous mouth")


func _syllables(actor: String, joint: Node3D) -> void:
	var initial := joint.transform
	var head: Node3D = joint.get_parent()
	var pose := head.transform
	_check(joint.is_visible_in_tree(),actor+" invisible during line")
	await _capture("rest_"+actor)
	room.set_speech(actor,.35)
	var middle := joint.scale.y
	room.set_speech(actor,1.)
	var open := joint.transform
	_check(initial.basis.get_scale().y<middle and middle<joint.scale.y,actor+" nonmonotonic opening")
	await _capture("speech_"+actor)
	room.set_speech(actor,2.)
	_check(joint.transform.is_equal_approx(open),actor+" exceeded full opening")
	for i in 80:
		room.set_speech(actor,.74)
		room.set_speech(actor,.13)
	room.set_speech(actor,1.)
	_check(joint.transform.is_equal_approx(open),actor+" cumulative drift")
	_check(head.transform.is_equal_approx(pose),actor+" voice moved the head")
	room.set_speech("",0.)
	_check(joint.transform.is_equal_approx(initial),actor+" stop or pause did not restore rest pose")
	room.set_speech(actor,1.)
	_check(joint.transform.is_equal_approx(open),actor+" resume lost active syllable")
	for v in [NAN,INF,-1.,.0]:
		room.set_speech(actor,v)
		_check(joint.transform.is_equal_approx(initial),actor+" invalid or zero input left artifacts")


func _tour() -> void:
	room.sync({"panel":"tour","night":1,"events":[1]})
	room.tour_pose("landlady",.086)
	_check(not p.dust.visible,"foreground dust entered tour")
	var hand: Node3D = p.boss.get_node("Coat/Offer")
	var start := hand.position
	_aim(Vector3(0,1.81,.15),Vector3(0,1.87,2.85),53.)
	room.tour_pose("landlady",.59)
	_check(p.boss.visible and hand.get_node("Lease").visible,"lease is missing")
	_check(not p.grille.visible and p.green.visible,"tour kicked out the entry")
	_check(hand.position.z > start.z+.124,"lease was not handed over")
	await _capture("lease")
	room.sync({"panel":"tour","night":1,"events":[3]})
	_aim(Vector3(.43,1.53,-.38),Vector3(.2,1.6,-3.18),48.)
	room.tour_pose("tv",.312)
	_check(not p.boss.visible and not p.vip.get_node("Billboard").visible,"old figure or premature VIP")
	await _capture("crawl")
	room.tour_pose("tv",.81)
	_check(p.vip.get_node("Billboard").visible,"VIP did not drop")
	await _capture("television")
	room.sync({"panel":"tour","night":1,"events":[10]})
	room.tour_pose("evidence",.42)
	_check(p.flyer.visible,"evidence absent")
	room.destroy("flyer")
	room.tour_pose("evidence",.92)
	_check(not p.flyer.visible and not room.targets.has("flyer"),"evidence returned after clearing")
	room.sync({"panel":"tour","night":1,"events":[1]})
	_aim(Vector3(-2.38,1.6,-1.08),Vector3(-2.5,1.5,-3.85),57.)
	room.tour_pose("red",.56)
	var leaf: Node3D = p.red.get_node("Leaf")
	_check(leaf.rotation.y>.27,"red door stopped")
	await _capture("red")
	room.tour_pose("red",1.)
	_check(is_zero_approx(leaf.rotation.y),"red door did not close")
	room.sync({"panel":"tour","night":1,"events":[1]})
	_aim(Vector3(.08,1.54,1.38),Vector3(0,1.52,3.82),61.)
	room.tour_pose("green",.295)
	_check(p.green.get_node("Leaf/Lever").rotation.z<-.45,"handle did not turn")
	room.tour_pose("green",.874)
	_check(p.green.get_node("Leaf").rotation.y>1.,"green door stopped")
	await _capture("green")
	room.end_tour()
	_check(is_zero_approx(p.green.get_node("Leaf").rotation.y),"green door left ajar")
	_check(not p.boss.visible and p.green.visible and not p.vip.visible,"skip left actors behind")
	room.open_exit("red",.92)
	_check(leaf.rotation.y>1.,"room exit did not start")
	room.sync({"panel":"play","night":2,"events":[3]})
	_check(is_zero_approx(leaf.rotation.y),"new night did not restore hinge")


func _home() -> void:
	room._process(1.47)
	room.acknowledge("tv")
	room._process(.409)
	_check(p.visitor.get_node("Torso").position.z<.25,"resident did not recoil")
	room.sync({"panel":"play","night":2,"events":[5]})
	room.acknowledge("mirror")
	room._process(.33)
	_check(p.worker.get_node("Bowl").position.y>1.07,"no noodle toast")
	_aim(Vector3(2.18,1.62,-.3),Vector3(3.9,1.246,-.4),70.)
	await _capture("noodles")
	room.sync({"panel":"play","night":2,"events":[6]})
	room._process(.49)
	_check(p.smoke.get_node("Reach").position.x>.42,"gift still under bed")
	room.sync({"panel":"play","night":2,"events":[6],"resolved":[6]})
	room._process(.123)
	_check(p.withdraw.visible and not p.smoke.visible,"retrieved gift still visible")
	room._process(.32)
	_check(not p.withdraw.visible,"hand did not retreat")
	room.sync({"panel":"play","night":2,"events":[7]})
	room._process(.52)
	_check(absf(p.walnut.position.y-.303)<.01,"walnut missed floor")
	room._process(.11)
	_check(p.walnut.position.y>.495,"walnut did not rebound")
	room.sync({"panel":"play","night":3,"events":[9]})
	_check(p.demon.get_node("Head").rotation.z>1.4,"impostor already turned")
	room._process(.83)
	_check(is_zero_approx(p.demon.get_node("Head").rotation.z),"impostor did not turn")
	_aim(Vector3(2.18,1.62,-.3),Vector3(3.9,1.246,-.4),70.)
	await _capture("impostor")
	room.sync({"panel":"play","night":3,"events":[12]})
	room.sync({"panel":"play","night":3,"events":[12],"power":false})
	room._process(.061)
	_check(p.handle.rotation.x>.6 and p.handle.rotation.x<1.8,"instant breaker")
	room.sync({"panel":"hiding","night":3,"events":[12],"power":false})
	room._process(.155)
	_check(p.wardrobe.get_node("Left").rotation.y<-.97,"wardrobe did not open")
	_aim(Vector3(-.164,1.65,2.7),Vector3(-3.26,1.183,2.7),60.)
	await _capture("wardrobe")
	room._process(.353)
	_check(is_zero_approx(p.wardrobe.get_node("Left").rotation.y),"wardrobe not latched")
	room.sync({"panel":"play","night":4,"events":[4]})
	room.sync({"panel":"play","night":4,"events":[4],"incense":1})
	room._process(.244)
	_check(p.altar.get_node("Stick0/Spark").visible and not p.altar.get_node("Stick1").visible,"incense progress")
	room.sync({"panel":"play","night":4,"events":[4],"incense":3,"resolved":[4]})
	room._process(.489)
	_check(p.general.visible and not p.mosaic.visible and p.gold.visible,"altar not restored")
	_aim(Vector3(1.62,1.589,-1.76),Vector3(3.3,1.555,-3.4),65.)
	await _capture("altar")


func _visit() -> void:
	room.sync({"panel":"play","night":7,"boss":1})
	room._process(.49)
	_check(p.boss.visible and not p.green.visible and not p.boss.get_node("Coat/Offer/Lease").visible,"tour bled into inspection")
	room.sync({"panel":"play","night":7,"boss":3,"hits":0})
	room._process(.51)
	room.sync({"panel":"play","night":7,"boss":3,"hits":10})
	room._process(.024)
	_check(p.crack9.visible and not p.crack10.visible,"incorrect damage")
	_check(p.contract.get_node("Page").position.z<-.04,"missing impact")
	_aim(Vector3(0,1.618,-.54),Vector3(0,1.719,3.245),69.)
	await _capture("contract")
	room.sync({"panel":"tour","night":1,"events":[1]})
	room.tour_pose("landlady",.59)
	_check(is_zero_approx(p.boss.rotation.z),"inspection left the landlord tilted")
	room.end_tour()


func _aim(at: Vector3, target: Vector3, fov: float) -> void:
	lens.fov=fov
	lens.look_at_from_position(at,target)


func _capture(id: String) -> void:
	if shots.is_empty():
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	_check(image.save_png(shots.path_join("room_"+id+".png"))==OK,"cannot save "+id)


func _check(ok: bool, message: String) -> void:
	if not ok:
		failed+=1
		push_error(message)
