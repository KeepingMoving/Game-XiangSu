extends Node3D
## Pass -- <existing folder> to save actual room and neutral portrait views.
const Room := preload("res://scripts/apartment/room_builder.gd")
const Mirror := preload("res://scripts/apartment/looking_glass.gd")
const MODEL := "res://scripts/apartment/tenant_model.gd"
var room := Room.new()
var view := Camera3D.new()
var mirror: Mirror
var state := {"panel":"play", "night":1, "ghosts":{}, "hand":"", "items":{},
	"circuits":{"light":true, "tv":false, "altar":false}, "low":false}
var folder := ""
var checks := 0
var failures := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() and DisplayServer.get_name() != "headless":
		folder = args[0]
	add_child(room)
	add_child(view)
	view.current = true
	view.fov = 68.
	mirror = room.looking_glass
	if not mirror.glass: # The room normally skips the mirror in headless mode.
		mirror.build(room._parts.mirror, room._surface, room._fade)
	await _check_reflection()
	await _check_actor()
	print("TENANT CHECKS ", checks, " failures=", failures)
	get_tree().quit(0 if failures == 0 else 1)


func _check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAILED ", detail)


func _capture(label: String) -> void:
	if folder.is_empty():
		return
	for i: int in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	_check(picture.save_png(folder.path_join(label + ".png")) == OK, "save " + label)


func _frame(eye: Vector3, target: Vector3) -> void:
	view.position = eye
	view.look_at(target)
	room.present(state, .35)
	mirror.frame(view, state, .35)


func _visible_props() -> Array[Node]:
	var shown: Array[Node] = []
	for prop: Node in mirror.wrist.get_children():
		if prop is Node3D and prop.is_visible_in_tree():
			shown.append(prop)
	return shown


func _check_reflection() -> void:
	var eye := Vector3(2.56, 1.594, -.4)
	var target := Vector3(3.766, 1.41, -.4)
	_frame(eye, target)
	_check(mirror.glass.visible and mirror.person.visible, "tenant visible at operating mirror")
	_check(view.cull_mask & Mirror.PERSON == 0 and view.cull_mask & Mirror.PLATE != 0, "no first-person double")
	_check(mirror.cam.cull_mask & Mirror.PLATE == 0 and mirror.cam.cull_mask & Mirror.PERSON != 0, "no recursive reflection")
	_check(mirror.feed.render_target_update_mode == SubViewport.UPDATE_ONCE, "one refresh requested")
	_check(mirror.cam.position.is_equal_approx(Vector3(4.972, 1.594, -.4)), "virtual eye across silver plane")
	_check(mirror.person.is_ancestor_of(mirror.head) and mirror.head.position.y > 1.4, "head joint sits on torso")
	_check(mirror.person.is_ancestor_of(mirror.wrist) and view.to_local(mirror.wrist.global_position).x > .0, "prop on player's right")
	_check(_visible_props().is_empty(), "no item in empty hand")
	var resting_height := mirror.wrist.global_position.y
	var pose := mirror.head.rotation.x
	var normal_size := mirror.feed.size
	await _capture("room")
	var near := Vector3(3.17, 1.594, -.4)
	_frame(near, Vector3(3.766, 1.594, -.4))
	_check(absf(mirror.head.rotation.x - pose) > .04 and mirror.cam.position.x < 4.4, "pitch and eye refresh")
	await _capture("close")
	await _check_idle()
	state.hand = "thermos"
	_frame(eye, target)
	var hot := _visible_props()
	_check(hot.size() == 1, "one held thermos")
	_check(mirror.wrist.global_position.y > resting_height + .2, "lift right forearm to hold the thermos")
	if hot.size() == 1:
		var handle: Vector3 = hot[0].to_global(Vector3(.18, .254, .0))
		_check(handle.distance_to(mirror.wrist.global_position) < .01, "grasp thermos handle")
	for mesh: Node in mirror.person.find_children("*", "GeometryInstance3D", true, false):
		_check(mesh.layers == Mirror.PERSON and mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
			"mirror-only mesh " + str(mesh.name))
	await _capture("thermos")
	# At the player's .30 m collision radius the handle and the .11 m
	# flask must stay on the room side of the mirror's .012 m near clip.
	_frame(Vector3(3.46, 1.594, -.4), Vector3(3.766, 1.31, -.4))
	if hot.size() == 1:
		var front: Vector3 = hot[0].to_global(Vector3(.0, .254, .11))
		_check(front.x < mirror.glass.global_position.x - .012, "flask clears silver at arm's length")
		_check(hot[0].global_basis.y.dot(Vector3.UP) > .99, "upright flask beside mirror")
	await _capture("handle")
	state.hand = "incense"
	state.items.incense = 3
	_frame(eye, target)
	var sticks := _visible_props()
	_check(sticks.size() == 1 and sticks != hot, "replace held item")
	state.items.incense = 1
	_frame(eye, target)
	_check(_visible_props().size() == 1 and _visible_props() != sticks, "refresh remaining incense")
	state.hand = ""
	state.low = true
	_frame(eye, target)
	_check(_visible_props().is_empty(), "unequip")
	_check(absf(mirror.wrist.global_position.y - resting_height) < .03, "relax forearm again")
	_check(mirror.feed.size.y < normal_size.y and mirror.feed.size.x < normal_size.x, "reduced render size")
	await _capture("low")
	state.low = false
	_frame(Vector3(-.53, 1.594, -.4), target)
	_check(mirror.feed.size.y < normal_size.y, "save pixels at a distance")
	await _capture("far")
	state.circuits.light = false
	_frame(eye, target)
	await _capture("blackout")
	state.circuits.light = true
	_frame(Vector3(2.95, 1.594, -.64), target)
	await _capture("oblique")
	state.ghosts = {"mirror":"real"}
	_frame(eye, target)
	_check(not mirror.person.visible and not mirror.glass.visible and room._parts.worker.visible, "yield to mirror visitor")
	state.ghosts = {}
	_frame(eye, target)
	_check(mirror.person.visible and mirror.feed.size == normal_size, "restore after visitor")
	state.ghosts = {"mirror":"fake"}
	room.present(state, 0.)
	mirror.frame(view, state, 0.)
	_check(not mirror.person.visible and not mirror.glass.visible, "paused guest reveal must not show two faces")
	state.ghosts = {}
	_frame(eye, Vector3.ZERO)
	_check(not mirror.person.visible and mirror.feed.render_target_update_mode == SubViewport.UPDATE_DISABLED, "turning away stops rendering")


func _check_idle() -> void:
	var initial := mirror.head.position
	var moving := false
	var closed := false
	var opened := false
	var face := mirror.head.find_child("Portrait", true, false) as MeshInstance3D
	var blink := face.find_blend_shape_by_name("Blink") if face else -1
	for i: int in 100:
		mirror.frame(view, state, .05)
		moving = moving or absf(mirror.head.position.y - initial.y) > .001
		if blink >= 0:
			var amount := face.get_blend_shape_value(blink)
			if amount > .9 and not closed:
				closed = true
				await _capture("blink")
			if amount < .02 and closed:
				opened = true
	_check(moving, "breathing with fixed player position")
	_check(opened, "eyes close and open again on the same mesh")


func _check_actor() -> void:
	_check(ResourceLoader.exists(MODEL), "reusable 3D tenant factory")
	if not ResourceLoader.exists(MODEL):
		return
	var studio := Node3D.new()
	add_child(studio)
	studio.position = Vector3(0., 0., 20.)
	var factory: Script = load(MODEL)
	var actor: Dictionary = factory.build(studio, room._surface, room._fade)
	_check(actor.get("person") is Node3D and actor.get("head") is Node3D and actor.get("wrist") is Node3D, "factory joints")
	var person: Node3D = actor.person
	_check(person.find_children("*", "Light3D", true, false).is_empty(), "stage controls lighting")
	var socket := person.to_local(actor.wrist.global_position)
	_check(socket.x < .0 and socket.z > .2, "faces +Z, right-hand socket")
	var meshes := person.find_children("*", "GeometryInstance3D", true, false)
	var body_bounds := AABB()
	var face_bounds := AABB()
	var batches := 0
	for mesh: GeometryInstance3D in meshes:
		_check(mesh.layers == 1, "stage mesh uses default visibility layer")
		batches += mesh.mesh.get_surface_count() if mesh is MeshInstance3D else 1
		if actor.head.is_ancestor_of(mesh):
			face_bounds = face_bounds.merge(actor.head.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb())
		else:
			body_bounds = body_bounds.merge(person.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb())
	_check(body_bounds.size.y > 1.35 and body_bounds.size.x > .4, "full torso and feet")
	_check(face_bounds.size.z > .18 and face_bounds.size.y > .21 and face_bounds.size.x > .15, "volumetric head including profile")
	_check(batches <= 4, "at most four model surfaces per pass before props")
	print("TENANT batches=", batches, " body=", body_bounds, " face=", face_bounds)
	if not folder.is_empty():
		await _portraits(studio, person, actor.head)


func _portraits(studio: Node3D, person: Node3D, head: Node3D) -> void:
	room.hide()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("273535")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("bccbdc")
	env.ambient_light_energy = .48
	view.environment = env
	for position: Vector3 in [Vector3(.68, 2.22, 1.36), Vector3(-.82, 2.08, -.56)]:
		var light := OmniLight3D.new()
		studio.add_child(light)
		light.position = position
		light.light_energy = 1.65
		light.light_color = Color("ffe8ce") if position.z > 0. else Color("ffab55")
		light.omni_range = 4.
	view.fov = 24.
	view.position = studio.position + Vector3(0., 1.582, 1.55)
	view.look_at(studio.position + Vector3(0., 1.51, .0))
	await _capture("front")
	head.rotation.y = -.43
	await _capture("turn")
	head.rotation.y = .0
	person.rotation.y = PI * .5
	await _capture("side")
	person.rotation.y = -.34
	view.position = studio.position + Vector3(0., 1.42, 2.4)
	view.look_at(studio.position + Vector3(0., 1.345, .0))
	await _capture("jacket")
	person.rotation.y = -.24
	view.position = studio.position + Vector3(0., 1.17, 4.95)
	view.look_at(studio.position + Vector3(0., .90, .0))
	await _capture("full")
