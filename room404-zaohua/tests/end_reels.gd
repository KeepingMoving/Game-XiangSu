extends Node
## Run with -- <output folder> [low] [one-based reel ids] to photograph selected cuts.
## With no arguments this is a deterministic seek and teardown test, including headless.
const PATH := "res://scripts/story/cinema/final_reels.gd"
const LENGTHS := [15., 16., 15., 14., 15., 14., 10., 10., 10.]
const STILLS := [
	[.8, 2.65, 4.15, 5.4, 7.5, 9.95, 11.7, 13.9],
	[.8, 2.8, 4.4, 6.6, 8.6, 10.9, 12.8, 14.8],
	[.7, 2.4, 3.5, 4.75, 6.6, 8.4, 10.3, 13.5],
	[.9, 2.2, 3.85, 5.3, 6.8, 7.8, 9.5, 12.45],
	[.6, 1.95, 3.3, 4.6, 6.8, 8.7, 10.5, 13.5],
	[.8, 2.62, 4.2, 5.6, 6.8, 8.6, 10.5, 12.5],
	[.8, 2.25, 3.5, 4.5, 5.5, 6.5, 7.75, 9.5],
	[.75, 1.52, 2.35, 3.6, 5.7, 6.84, 7.5, 9.5],
	[.5, 1.4, 2.3, 3.45, 4.9, 6.2, 7.65, 9.5],
]
var camera := Camera3D.new()
var checks := 0
var failures := 0

func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(description)

func _sample(reel: Node3D, index: int, at: float, low: bool) -> Array:
	_cue(reel,index,at,low)
	var state := [camera.global_transform, camera.fov]
	for n: Node3D in reel.find_children("*", "Node3D", true, false):
		if n.is_visible_in_tree():
			state.append(n.transform)
	return state

func _cue(reel: Node3D, index: int, t: float, low: bool) -> void:
	reel.frame(camera, index + 1 if index < 6 else 3, maxi(0,index - 5), t, LENGTHS[index], low)

func _business(reel: Node3D, index: int, low: bool) -> void:
	# Check the story action itself. A travelling lens or airborne dust
	# should not be enough to count a static prop as a successful shot.
	var scene := reel.get_child(0)
	match index:
		0:
			_cue(reel,index,3.4,low)
			check(scene.notes.size() == 9, "Nine individual notes")
			for note: Node3D in scene.notes:
				check(note.position.y < .85, "Refund should reach the table")
			_cue(reel,index,10.27,low)
			var restored := ""
			for glyph: Label3D in scene.correction:
				if glyph.is_visible_in_tree():
					restored += glyph.text
			check(scene.crossed.visible and restored == "504陈福来", "Restore Chen's name by hand")
		1:
			for i in 12:
				_cue(reel,index,1.2+i*.63+.005,low)
				var height := minf(scene.hero.foot(false).global_position.y,scene.hero.foot(true).global_position.y)
				check(absf(height-.162*(11-i)) < .004, "Footfall %d must land on its own stair" % (i+1))
			_cue(reel,index,15.5,low)
			var eye: Vector3 = scene.to_local(camera.global_position)
			check(eye.y > .162*roundf(-eye.z/.288)+.37, "Pullback must remain above the last treads")
		2:
			_cue(reel,index,1.29,low)
			var start: float = scene.tape.scale.x
			_cue(reel,index,3.3,low)
			check(scene.tape.scale.x > start+.44, "Surveyor must pull the tape")
			_cue(reel,index,8.4,low)
			check(scene.sash.position.x > 1.6 and scene.chen.hip.rotation.x > .2, "Chen must lean through his open sash")
		3:
			_cue(reel,index,3.055,low)
			check(scene.ring.global_position.y > 1., "Keys must clear the desktop")
			_cue(reel,index,6.53,low)
			var start: float = scene.carbon.position.z
			_cue(reel,index,7.59,low)
			check(is_equal_approx(scene.carbon.position.z-start,.036), "Shift the carbon by exactly one line")
		4:
			_cue(reel,index,7.31,low)
			check(scene.coins.size() == 6 and scene.palm.is_visible_in_tree(), "Two yuan and four jiao")
			_cue(reel,index,11.17,low)
			check(scene.shop.cover.position.y > 1.51, "The buns must be uncovered")
		5:
			_cue(reel,index,6.44,low)
			check(scene.sixth.basis.z.z < -.99, "The sixth pair must face the door")
			_cue(reel,index,11.7,low)
			check(scene.newcomer.hip.rotation.x > .63, "New tenant must bend down to listen")
		6:
			_cue(reel,index,8.01,low)
			var a: Vector3 = scene.father.hand(true).global_position
			var b: Vector3 = scene.daughter.hand(false).global_position
			check(a.distance_to(b) < .071, "The father and daughter must touch")
		7:
			_cue(reel,index,7.11,low)
			check(scene.on_air.is_visible_in_tree(), "Give the announcement its full pause")
			_cue(reel,index,7.216,low)
			var tip: Vector3 = scene.nurse.hand(false).to_global(Vector3(0,-.037,.094))
			check(tip.distance_to(scene.button.global_position) < .04 and not scene.on_air.visible, "Press the live microphone switch")
		8:
			_cue(reel,index,.0,low)
			check(scene.workshop.rotation.z < -.09, "Start with the crooked sign")
			_cue(reel,index,4.,low)
			check(absf(scene.workshop.rotation.z) < .002, "Lu must straighten the sign")

func _ready() -> void:
	add_child(camera)
	var args := OS.get_cmdline_user_args()
	var selected := PackedInt32Array()
	for arg in args.slice(1):
		if arg.is_valid_int():
			selected.append(arg.to_int() - 1)
	var script := load(PATH) as GDScript
	if not script or not script.can_instantiate():
		push_error("The six endings and three postscripts need a playable 3D stage")
		get_tree().quit(1)
		return
	var old_environment := Environment.new()
	camera.environment = old_environment
	camera.cull_mask = 3
	var reel: Node3D = script.new()
	add_child(reel)
	var folders := PackedStringArray()
	var snap := not args.is_empty() and args[0] != "-" and DisplayServer.get_name() != "headless"
	if snap:
		DirAccess.make_dir_recursive_absolute(args[0])
	for index in LENGTHS.size():
		if selected and not index in selected:
			continue
		var label := "Reel %d" % (index + 1)
		var low := args.has("low")
		var left := _sample(reel, index, 1.1, low)
		if reel.get_child_count() == 0:
			push_error("No film set in " + label)
			get_tree().quit(1)
			return
		var middle := _sample(reel, index, 5.2, low)
		var right := _sample(reel, index, LENGTHS[index], low)
		check(left[0] != middle[0] and middle[0] != right[0], label + " needs moving shots")
		check(left.slice(2) != middle.slice(2), label + " needs moving objects")
		check(_sample(reel, index, 1.1, low) == left, label + " seek back must restore every pose")
		check(_sample(reel, index, 1.1, low) == left, label + " pause must freeze the entire set")
		check(_sample(reel, index, 50., low) == right, label + " credits must hold the final frame")
		check(reel.get_child_count() == 1, label + " outgoing cast must leave")
		check(reel.find_children("*", "CollisionObject3D", true, false).is_empty(), label + " must not affect play space")
		check(camera.cull_mask == 3 and camera.projection == Camera3D.PROJECTION_PERSPECTIVE, label + " must keep camera layers")
		check(reel.find_children("Lens","MeshInstance3D",true,false).is_empty() == low, label + " must honour the low preset")
		check(not reel.get_child(0).name in folders, label + " must have a unique set")
		folders.append(reel.get_child(0).name)
		_business(reel,index,low)
		var frames: Array = STILLS[index].duplicate()
		if args.has("motion"):
			frames.clear()
			for i: int in int(12 * LENGTHS[index]):
				frames.append(i / 12.)
		for t: float in frames:
			_sample(reel, index, t, low)
			check(camera.global_transform.is_finite() and camera.position.x > 55., label + " invalid camera at " + str(t))
			if snap:
				await RenderingServer.frame_post_draw
				var image := get_viewport().get_texture().get_image()
				var file := args[0].path_join("%02d_%05d.png" % [index + 1, roundi(1000 * t)])
				check(image.save_png(file) == OK, "Could not save " + file)
		print(label, " · ", reel.get_child(0).name)
	reel.free()
	check(camera.environment == old_environment, "Restore the live camera environment")
	print("END REELS ", checks, " checks, ", failures, " failures")
	get_tree().quit(1 if failures else 0)
