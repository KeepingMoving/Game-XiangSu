extends Node3D
## Pass -- <existing folder> to save actual room and neutral portrait views.
const Room := preload("res://scripts/apartment/room_builder.gd")
const Mirror := preload("res://scripts/apartment/looking_glass.gd")
const Palette := preload("res://scripts/apartment/palette_model.gd")
const MODEL := "res://scripts/apartment/tenant_model.gd"
# Includes the earlier straight-leg envelope plus the new inward seam
# and staggered stance. Keep the clipping regression conservative.
const RIGHT_THIGH := AABB(Vector3(-.189, .4085, -.112), Vector3(.186, .481, .1985))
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
		DirAccess.make_dir_recursive_absolute(folder)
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
	await _check_reach()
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


func _check_reach() -> void:
	# Literal points on the two props. Measure against the actual reflector's
	# near plane, independently of how the arm solves its clearance.
	for row: Array in [["tool", .60, .0, Vector3(0., .112, .361), "default_close"],
			["thermos", .45, 20., Vector3(0., .254, .11), "flask_oblique"]]:
		state.hand = row[0]
		var eye := Vector3(3.766 - row[1], 1.594, -.4)
		var yaw := deg_to_rad(row[2])
		var pitch := -.60 if row[0] == "tool" else -1.1
		_frame(eye, eye + Vector3(cos(yaw), pitch, -sin(yaw)))
		var props := _visible_props()
		_check(props.size() == 1, "visible " + row[4])
		if props.size() != 1:
			continue
		var tip: Vector3 = props[0].to_global(row[3])
		var gap := -mirror.cam.to_local(tip).z - mirror.cam.near
		print("MIRROR ", row[4], " near gap (m)=", gap)
		_check(gap > .0, "clear near plane " + row[4])
		await _capture(row[4])
	await _check_corner()
	if DisplayServer.get_name() != "headless":
		_check_prop_bounds()


func _check_corner() -> void:
	state.hand = "dumpling"
	state.hold = .0
	var eye := Vector3(3.46, 1.594, -.4)
	var yaw := deg_to_rad(55.)
	var direction := Vector3(cos(yaw), .0, -sin(yaw))
	_frame(eye, eye + direction + Vector3.DOWN)
	# Advance to the neutral point of the 3 rad/s wrist sway.
	var period := TAU / 3.
	mirror.frame(view, state, 2.*period - fposmod(mirror._age, period))
	var active := _visible_props()
	_check(active.size() == 1, "bowl remains visible in corner")
	if active.size() != 1:
		return
	var bowl: Node3D = active[0]
	var wrist := mirror.person.to_local(mirror.wrist.global_position)
	var plate := AABB(Vector3(-.161, .006, -.161), Vector3(.322, .109, .322))
	var local := mirror.person.global_transform.affine_inverse() * bowl.global_transform
	var camera := mirror.cam.global_transform.affine_inverse() * bowl.global_transform
	var facing := mirror.head.global_basis.z.slide(Vector3.UP).normalized()
	print("MIRROR corner wrist=", wrist, " plate=", local * Vector3(.0, .095, .0))
	_check(not RIGHT_THIGH.has_point(wrist), "right wrist stays outside thigh")
	_check(not RIGHT_THIGH.intersects(local * plate), "entire serving bowl clears thigh")
	_check(-(camera * plate).end.z > mirror.cam.near, "serving bowl clears silver")
	_check(facing.dot(direction) > .999, "head tracks gaze while turning")
	_check(bowl.global_basis.y.is_equal_approx(Vector3.UP), "level bowl in corner")
	# Inspect the very same close pose from in front of the actor. Only the
	# actor layer is drawn so the mirror frame cannot occlude the right hip.
	var mask := view.cull_mask
	var lighting := view.environment
	view.cull_mask = Mirror.PERSON
	view.environment = _portrait_environment()
	view.position = mirror.person.to_global(Vector3(-.52, 1.08, 1.05))
	view.look_at(mirror.person.to_global(Vector3(-.20, .89, .0)))
	await _capture("corner_pose")
	view.cull_mask = mask
	view.environment = lighting


func _check_prop_bounds() -> void:
	# Check the real MultiMesh bounds in camera space. Only the graphical
	# renderer retains the uploaded geometry. Each record uses the worst pose.
	for item: String in ["tool","thermos","mop","hot","noodles","dumpling",
			"incense","white","driver","tape","smoke","money"]:
		state.hand = item
		var nearest := INF
		var tested := 0
		var intersections := 0
		for distance: float in [.306, .45, .60, .85]:
			for degrees: float in [-55., -35., -20., 0., 20., 35., 55.]:
				var yaw := deg_to_rad(degrees)
				view.position = Vector3(3.766-distance, 1.594, -.4)
				view.look_at(view.position + Vector3(cos(yaw), -.6, -sin(yaw)))
				for hold: float in [.0, 1.]:
					state.hold = hold
					mirror.frame(view, state, .15)
					var active := _visible_props()
					if active.size() != 1:
						continue
					var boxes := active[0].find_children("*", "MultiMeshInstance3D", true, false)
					if boxes.is_empty():
						continue
					var batch: MultiMeshInstance3D = boxes[0]
					var space := mirror.cam.global_transform.affine_inverse() * batch.global_transform
					var envelope := space * batch.get_aabb()
					if item == "dumpling":
						var local := mirror.person.global_transform.affine_inverse() * batch.global_transform
						if RIGHT_THIGH.intersects(local * batch.get_aabb()):
							intersections += 1
							print("MIRROR overlap distance=", distance, " yaw=", degrees, " hold=", hold)
					if envelope.has_volume():
						nearest = minf(nearest, -envelope.end.z - mirror.cam.near)
						tested += 1
		print("MIRROR bounds ", item, " poses=", tested, " min gap (m)=", nearest)
		_check(tested == 56 and nearest > .0, "all poses visible ahead of near clip for " + item)
		if item == "dumpling":
			_check(intersections == 0, "serving bowl stays off the thigh across poses")
	state.hold = .0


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
	var face: MeshInstance3D = actor.head.get_node("Portrait")
	var mouth := face.find_blend_shape_by_name("Speak")
	var focus := face.find_blend_shape_by_name("Glance")
	_check(mouth >= 0 and focus >= 0, "independent facial controls for dialogue and gaze")
	if mouth >= 0 and focus >= 0:
		actor.head.idle(3.15, .83, .75)
		_check(face.get_blend_shape_value(0) > .9 and absf(face.get_blend_shape_value(mouth)-.83) < .001, "speech survives a blink")
		actor.head.idle(2., 0., 1.)
		_check(face.get_blend_shape_value(focus) > .99 and face.get_blend_shape_value(mouth) == 0., "looking down without talking")
		actor.head.idle(0.)
		_check(face.get_blend_shape_value(focus) == 0., "gaze returns to the room")
	_check(person.find_children("*", "Light3D", true, false).is_empty(), "stage controls lighting")
	var socket := person.to_local(actor.wrist.global_position)
	_check(socket.x < .0 and socket.z > .2, "faces +Z, right-hand socket")
	var meshes := person.find_children("*", "GeometryInstance3D", true, false)
	var body_bounds := AABB()
	var face_bounds := AABB()
	var thighs := {}
	var shins := {}
	var soles := {}
	var batches := 0
	for mesh: GeometryInstance3D in meshes:
		_check(mesh.layers == 1, "stage mesh uses default visibility layer")
		batches += mesh.mesh.get_surface_count() if mesh is MeshInstance3D else 1
		if actor.head.is_ancestor_of(mesh):
			var bounds: AABB = actor.head.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
			face_bounds = face_bounds.merge(bounds) if face_bounds.has_volume() else bounds
		else:
			var placement := person.global_transform.affine_inverse() * mesh.global_transform
			var bounds: AABB = placement * mesh.get_aabb()
			if bounds.has_volume():
				body_bounds = body_bounds.merge(bounds) if body_bounds.has_volume() else bounds
			if mesh is MultiMeshInstance3D and mesh.get_parent() == person:
				for transform_3d: Transform3D in _body_instances(mesh, factory):
					var piece := placement * transform_3d * AABB(Vector3.ONE * -.5, Vector3.ONE)
					body_bounds = body_bounds.merge(piece) if body_bounds.has_volume() else piece
					var side := signf(piece.get_center().x)
					if side == .0 or piece.size.x < .10:
						continue
					if piece.position.y < .58 and piece.end.y > .70:
						thighs[side] = true
						if side < .0:
							_check(RIGHT_THIGH.encloses(piece), "clearance bounds include the posed thigh")
					if piece.position.y < .19 and piece.end.y > .41:
						shins[side] = true
					if absf(piece.position.y) < .001 and piece.size.z > .19 and piece.end.y < .08:
						soles[side] = true
	_check(thighs.size() == 2 and shins.size() == 2, "two upper and lower legs")
	_check(soles.size() == 2, "both shoe soles rest on y=0")
	_check(body_bounds.size.y > 1.35 and body_bounds.size.x > .4, "full torso and feet")
	_check(face_bounds.size.z > .18 and face_bounds.size.y > .21 and face_bounds.size.x > .15, "volumetric head including profile")
	_check(batches <= 4, "at most four model surfaces per pass before props")
	_check_proportions(actor.head, face_bounds, person.get_node("Coat"))
	print("TENANT batches=", batches, " body=", body_bounds, " face=", face_bounds)
	if not folder.is_empty():
		await _portraits(studio, person, actor.head)


# Measure actual posed head size, skin and tailoring, including hair.
# A taller neck concealed with camera framing must still fail this check.
func _check_proportions(head: Node3D, bounds: AABB, coat: MeshInstance3D) -> void:
	var crown := head.position.y + bounds.end.y * head.scale.y
	var chin := head.position.y + bounds.position.y * head.scale.y
	var units := crown / (crown - chin)
	_check(units >= 6.75 and units <= 7.55, "adult silhouette in head units")
	var arrays := coat.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var shoulder := 0.
	var opening := INF
	var collar := 0.
	var widest := 0.
	var upper := 0.
	var factory := load(MODEL) as Script
	var anchor: Vector3 = factory.THREAD
	var stitch := INF
	for i: int in points.size():
		var p := points[i]
		var tone := colors[i]
		if tone.b > .8 and tone.r > .94:
			stitch = minf(stitch, p.distance_to(anchor))
		if tone.g > tone.r and tone.b > tone.r:
			if p.z < -.034: collar = maxf(collar,p.y)
			if absf(p.x) >= .17: shoulder = maxf(shoulder,p.y)
		if tone.r-tone.g > .14 and tone.g-tone.b > .055 and p.y > 1.20:
			opening = minf(opening,p.y)
			if p.y > 1.43 and p.y < chin:
				widest = maxf(widest,absf(p.x))
			if p.y > chin and p.y < chin+.07:
				upper = maxf(upper,absf(p.x))
	print("RIG units=",units," chin=",chin," shoulder=",shoulder," back collar=",collar,
		" V=",opening," neck half widths=",widest," / ",upper)
	_check(stitch < .008, "cinematic thread reaches the white stitches on the button")
	_check(chin-shoulder > .034 and chin-shoulder < .101, "shoulders sit close below the chin")
	_check(chin-collar < .045 and collar < chin+.009, "collar wraps around nape")
	_check(chin-opening > .063 and chin-opening < .142, "shirt closes on upper chest")
	_check(widest > .038 and widest <= .063 and upper > .038 and upper <= .060, "neck tapers into jaw")


func _body_instances(mesh: MultiMeshInstance3D, factory: Script) -> Array[Transform3D]:
	var mm := mesh.multimesh
	if DisplayServer.get_name() == "headless":
		# The dummy renderer reports a null AABB and discards per-instance
		# transforms. Check the actual box recipe and the uploaded count.
		var recipe := Palette.new(self, "LimbReview", room._surface, null)
		factory._limbs(recipe)
		_check(recipe.transforms.size() == mm.instance_count, "all limb instances uploaded")
		recipe.root.free()
		return recipe.transforms
	var result: Array[Transform3D] = []
	for i: int in mm.instance_count:
		result.append(mm.get_instance_transform(i))
	return result


func _portrait_environment() -> Environment:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("273535")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("bccbdc")
	env.ambient_light_energy = .48
	return env


func _portraits(studio: Node3D, person: Node3D, head: Node3D) -> void:
	room.hide()
	view.environment = _portrait_environment()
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
	head.call("idle",1.27,.93)
	await _capture("speaking")
	head.rotation.x=.22
	head.call("idle",1.4,0.,1.)
	await _capture("glance")
	head.rotation.x=.0
	head.call("idle",2.)
	head.rotation.y = -.43
	await _capture("turn")
	head.rotation.y = .0
	person.rotation.y = PI * .5
	await _capture("side")
	person.rotation.y = PI * .8
	await _capture("nape")
	person.rotation.y = .0
	head.rotation.y = 1.32
	head.rotation.x = -.57
	await _capture("tilt")
	head.rotation.x = .52
	await _capture("lean")
	head.rotation.x = .0
	head.rotation.y = .0
	person.rotation.y = -.34
	view.position = studio.position + Vector3(0., 1.42, 2.4)
	view.look_at(studio.position + Vector3(0., 1.345, .0))
	await _capture("jacket")
	person.rotation.y = -.24
	view.position = studio.position + Vector3(0., 1.17, 4.95)
	view.look_at(studio.position + Vector3(0., .90, .0))
	await _capture("full")
	person.rotation.y = PI * .5
	await _capture("profile")
	person.rotation.y = PI
	await _capture("back")
