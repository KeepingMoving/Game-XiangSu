extends SceneTree
## Rebuild the editable rigid-part scene in Godot with --headless --script.
## Distances are metres. The animal faces -Z; the harness hook follows its shoulders.

const Blocks = preload("res://wu_village/world/voxel_batch.gd")
const OUTPUT := "res://wu_village/first_day/plow/plow_art.scn"
const HIDE := [Color("#53655c"), Color("#687667"), Color("#778675"), Color("#465b53")]
const PLATE := [Color("#676f5b"), Color("#8e937c"), Color("#acaa8c"), Color("#596954")]
const SOIL := [Color("#80654c"), Color("#70533c"), Color("#957247"), Color("#694d39")]
const WET := [Color("#513b2d"), Color("#684834"), Color("#77543b"), Color("#60452f")]
const WOOD := Color("#835937")
const HEMP := Color("#b99b67")
const IRON := Color("#485753")

var material := Blocks.palette_material()
var art := Node3D.new()
var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	rng.seed = 90421
	art.name = "PlowArt"
	var animal := group(art, "Fanshan", Vector3(-4.0, 0, 1.65))
	animal.rotation.y = -3.06
	build_body(animal)
	build_head(animal)
	build_limbs(animal)
	build_tools()
	build_field()
	for node: Node in art.find_children("*", "", true, false):
		node.owner = art
	var packed := PackedScene.new()
	var error := packed.pack(art)
	if error == OK:
		error = ResourceSaver.save(packed, OUTPUT, ResourceSaver.FLAG_COMPRESS)
	art.free()
	if error != OK:
		push_error("Could not bake west field: %s" % error_string(error))
	quit(error)


func group(parent: Node3D, label: String, at: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = label
	pivot.position = at
	parent.add_child(pivot)
	return pivot


func finish(batch: Blocks, pivot: Node3D, label: String) -> void:
	var mesh := batch.attach(pivot, material)
	mesh.name = label


func bar(batch: Blocks, a: Vector3, b: Vector3, width: float, thickness: float, tint: Color) -> void:
	var axis := b - a
	var guide := Vector3.RIGHT if absf(axis.normalized().dot(Vector3.UP)) > 0.96 else Vector3.UP
	batch.box((a + b) * 0.5, Vector3(width, thickness, axis.length()), tint, Basis.looking_at(axis, guide))


func build_body(animal: Node3D) -> void:
	var batch := Blocks.new()
	# Ten courses of stepped shoulders and flank plates leave two open leg arches.
	for segment in 10:
		var t := float(segment) / 9.0
		var arch := sin(t * PI)
		var z := -2.25 + 0.46 * segment
		var half_width := 0.82 + arch * 0.64
		var belly := 1.53 - arch * 0.30
		var crown := 3.28 + arch * 0.78
		for tier in 5:
			var layer_width := half_width * [0.78, 0.96, 1.0, 0.89, 0.62][tier] as float
			var layer_height := (crown - belly) / 5.0
			batch.box(Vector3(0, belly + (tier + 0.5) * layer_height, z),
				Vector3(layer_width * 2, layer_height + 0.015, 0.47), HIDE[(segment + tier / 2) % 4])
		for side: float in [-1.0, 1.0]:
			for scale_row in 3:
				var lateral := half_width * (0.95 - 0.08 * absf(scale_row - 1.0))
				var scale_at := Vector3(side * lateral, 2.04 + scale_row * 0.4 + 0.2 * arch, z)
				var tilt := Basis(Vector3.FORWARD, side * (scale_row - 1) * 0.25)
				batch.box(scale_at, Vector3(0.19, 0.38, 0.44), PLATE[(segment + scale_row) % 4], tilt)
				batch.box(scale_at + Vector3(side * 0.10, 0.10, -0.04),
					Vector3(0.07, 0.11, 0.29), PLATE[(segment + scale_row + 1) % 3], tilt)
				if (segment + 2*scale_row) % 3 != 0:
					for fleck in 3:
						var lichen := Vector3(side*0.14,0.08-fleck*0.046,-0.06+fleck*0.086)
						batch.box(scale_at+lichen,Vector3(.042,.055,.106),
							[Color("#98a063"),Color("#a5a575"),Color("#887f52")][fleck],tilt)
		# Layered terrace-shaped fins carry a thin pale rim, like weathered fieldstone.
		if segment % 2 == 0:
			for ridge in 4:
				var fin_width := 0.56 - ridge * 0.095
				var fin_depth := 0.82 - ridge * 0.14
				var peak := 0.15 + 0.15 * arch
				batch.box(Vector3(0, crown + 0.10 + ridge * peak, z + ridge * 0.094),
					Vector3(fin_width, peak + 0.038, fin_depth), PLATE[(segment / 2 + ridge) % 4])
			for side: float in [-1.0, 1.0]:
				batch.box(Vector3(side * 0.61, crown - 0.02, z + 0.16),
					Vector3(0.26, 0.38, 0.48), PLATE[1], Basis(Vector3.FORWARD, side * 0.26))
	# Mortised ox-yoke, rope lashings and brass end caps across the shoulders.
	batch.box(Vector3(0, 3.58, -1.79), Vector3(3.02, 0.23, 0.37), WOOD)
	for side: float in [-1.0, 1.0]:
		bar(batch, Vector3(side*1.27, 3.56, -1.79), Vector3(side*1.32, 2.20, -1.65), 0.18, 0.24, WOOD)
		for winding in 4:
			batch.box(Vector3(side*(0.95 + winding*0.095), 3.60, -1.79), Vector3(0.052, 0.27, 0.39), HEMP)
		batch.box(Vector3(side*1.49,3.58,-1.79), Vector3(0.08,0.25,0.39), Color("#b59b5e"))
	finish(batch, animal, "TerracedArmorAndShoulderYoke")
	group(animal, "TraceHook", Vector3(-1.34, 2.26, -1.57))
	# Keep the visitor and orbit camera out of the animal while leaving both banks open.
	var obstacle := StaticBody3D.new()
	obstacle.name = "ShoulderAndHaunch"
	obstacle.collision_layer = 1
	obstacle.collision_mask = 0
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.24, 3.65, 3.86)
	collider.shape = shape
	collider.position = Vector3(0,1.87,-0.08)
	obstacle.add_child(collider)
	animal.add_child(obstacle)


func build_head(animal: Node3D) -> void:
	var head := group(animal, "Head", Vector3(0, 2.73, -2.14))
	var batch := Blocks.new()
	batch.box(Vector3(0, 0.05, -0.43), Vector3(1.45, 1.12, 1.07), HIDE[1])
	batch.box(Vector3(0, 0.14, -1.03), Vector3(1.54, 0.86, 0.68), HIDE[2])
	batch.box(Vector3(0, -0.09, -1.56), Vector3(1.26, 0.56, 0.65), HIDE[1])
	batch.box(Vector3(0, -0.36, -1.47), Vector3(1.17, 0.15, 0.78), Color("#bcae83"))
	batch.box(Vector3(0, -0.19, -1.94), Vector3(1.14, 0.26, 0.14), Color("#465954"))
	for side: float in [-1.0, 1.0]:
		batch.box(Vector3(side*0.77, 0.26, -1.18), Vector3(0.095,0.23,0.40), Color("#f0bf5b"))
		batch.box(Vector3(side*0.826, 0.27, -1.25), Vector3(0.065,0.19,0.13), Color("#202d29"))
		batch.box(Vector3(side*0.866, 0.34, -1.28), Vector3(0.030,0.058,0.048), Color("#f8e9ba"))
		batch.box(Vector3(side*0.74, 0.45, -1.1), Vector3(0.27,0.17,0.64), PLATE[1])
		batch.box(Vector3(side*0.38, -0.095, -2.025), Vector3(0.17,0.09,0.04), Color("#253630"))
		# Short sweeping horn, unlike the dinosaur dorsal silhouettes.
		for tip in 4:
			batch.box(Vector3(side*(0.64+tip*0.105), 0.46+tip*0.115, -0.61+tip*0.14),
				Vector3(0.27-tip*0.043,0.21,0.33-tip*0.049), [WOOD, HEMP, PLATE[2],Color("#d9cda9")][tip])
		for tusk in 3:
			batch.box(Vector3(side*(0.52+tusk*0.037), -0.30+tusk*0.09,-1.78-tusk*0.13),
				Vector3(.18-tusk*.037,.15,.18),Color("#dbc69a"))
		# Braided noseband and a weathered red tassel identify the working animal from the lane.
		bar(batch,Vector3(side*.77,.20,-.94),Vector3(side*.60,-.075,-1.84),.11,.092,HEMP)
		for cord in 4:
			batch.box(Vector3(side*.76,-.25-cord*.075,-.94),Vector3(.095,.11,.13-cord*.015),
				[Color("#b75335"),Color("#8c3b28")][cord%2])
		for fold in 3:
			batch.box(Vector3(side*(0.733-fold*0.018),-0.06-fold*0.14,-0.68+fold*0.04),
				Vector3(0.09,0.12,0.56), HIDE[(fold+1)%4])
	finish(batch, head, "OchreEyesAndHornSheaths")


func build_limbs(animal: Node3D) -> void:
	for side: int in [-1, 1]:
		for stride: int in [-1, 1]:
			var label := ("Left" if side == -1 else "Right") + ("Fore" if stride == -1 else "Hind")
			var joint := group(animal, label, Vector3(side*1.02, 1.86, stride*1.43))
			var batch := Blocks.new()
			batch.box(Vector3(0, -0.36, 0), Vector3(0.77,1.05,0.94), HIDE[1])
			batch.box(Vector3(side*0.07,-0.98,0.10), Vector3(0.65,0.62,0.65), HIDE[0])
			batch.box(Vector3(side*0.08,-1.43,0.028), Vector3(0.59,0.52,0.59), HIDE[3])
			batch.box(Vector3(side*0.10,-1.68,-0.11), Vector3(0.73,0.28,0.86), HIDE[0])
			for knee in 3:
				batch.box(Vector3(side*.40,-.76-knee*.10,0.11),Vector3(.115,.071,.50-knee*.06),
					PLATE[(knee+1)%4])
			for toe in 3:
				batch.box(Vector3(side*0.08 + (toe-1)*0.23,-1.74,-0.48),Vector3(0.20,0.17,0.36),PLATE[2])
			finish(batch, joint, "PaddedFoot")
	var tail_parent := animal
	for part in 4:
		var tail_pos := Vector3(0,2.25,1.88) if part == 0 else Vector3(0,0,0.73)
		var tail := group(tail_parent, "Tail%d" % part, tail_pos)
		var batch := Blocks.new()
		var width := 1.12-part*0.226
		batch.box(Vector3(0,0,0.35),Vector3(width,width*0.70,0.82),HIDE[part])
		batch.box(Vector3(0,width*0.37,0.40),Vector3(width*0.52,0.22,0.41),PLATE[part])
		finish(batch, tail, "TailScale")
		tail_parent = tail


func build_tools() -> void:
	var header := group(art, "Share", Vector3(-1.96,0.02,0.2))
	var batch := Blocks.new()
	batch.box(Vector3(0,0.70,0), Vector3(2.62,0.23,0.27), WOOD)
	for end: float in [-1.0,1.0]:
		batch.box(Vector3(end*1.19,0.70,0),Vector3(0.15,0.26,0.31), HEMP)
		for blade in 3:
			var x := end*(0.09+blade*0.41)
			batch.box(Vector3(x,0.27,0.13+blade*0.10),Vector3(0.43,0.40,0.39),IRON,Basis(Vector3.RIGHT,-0.26))
			batch.box(Vector3(x,0.09,-0.08+blade*0.10),Vector3(0.46,0.12,0.39),Color("#9caaa0"))
		bar(batch,Vector3(end*0.91,0.62,0),Vector3(end*0.58,0.76,-0.67),0.12,0.14,IRON)
	bar(batch,Vector3(0,0.65,0),Vector3(0,0.87,-0.95),0.20,0.17,WOOD)
	finish(batch, header,"IronShareAndCoulters")
	group(header,"Hitch",Vector3(0,0.87,-0.95))
	var flag := group(art, "Flag", Vector3.ZERO)
	batch = Blocks.new()
	batch.box(Vector3(0,0.78,0), Vector3(0.069,1.56,0.069), WOOD)
	for fold in 5:
		var v := 0.018*sin(fold*1.47)
		batch.box(Vector3(fold*0.11+0.055,1.33+v, v),Vector3(0.116,0.39-fold*0.046,0.038),
			[Color("#b53b2d"),Color("#dc5036"),Color("#cd4532")][fold%3])
	batch.box(Vector3(0,1.5,0),Vector3(0.105,0.073,0.10),HEMP)
	finish(batch,flag,"VermilionSurveyCloth")
	var hoe := group(art,"Hoe",Vector3(-2.0,0,1.5))
	batch = Blocks.new()
	bar(batch,Vector3(0,0.07,0),Vector3(-0.31,1.46,0.18),0.068,0.072,WOOD)
	batch.box(Vector3(0.07,0.13,0),Vector3(0.28,0.24,0.14),IRON,Basis(Vector3.FORWARD,0.67))
	finish(batch,hoe,"IronHoe")


func build_field() -> void:
	var bed := Blocks.new()
	var cut := Blocks.new()
	var planted := Blocks.new()
	# The arc runs over old ochre clay. The second half is revealed only after a full pass.
	for piece in 24:
		var t := float(piece)/23.0
		var center := Vector3(-2.10 - t*1.58 - sin(t*PI)*0.88, 0.068, -1.25+t*5.05)
		var turn := Basis(Vector3.UP, lerpf(-0.54,0.54,t))
		bed.box(center,Vector3(1.49,0.11,0.30),SOIL[piece%4],turn)
		for strip in 3:
			var at := center + turn * Vector3((strip-1)*0.42,0.076,0)
			var part := bed if piece < 12 else cut
			part.box(at,Vector3(0.32,0.121,0.29),WET[(strip+piece)%4],turn)
			if piece%3 == 0:
				part.box(at+Vector3(.09,.064,0),Vector3(.16,.051,.19),WET[(piece+2)%4],turn)
		if piece >= 12 and piece%2 == 0:
			planted.box(center + Vector3(0,.14,0),Vector3(.11,.041,.10),Color("#c29b60"))
	# Each shoot bends about its own root when the blade brushes the leaves.
	for shoot in 3:
		var root_pos := Vector3.ZERO
		var root_at := Vector3(-1.11,0.10,-1.02+shoot*0.50)
		var cane := Blocks.new()
		bed.box(root_at,Vector3(.48,.13,.45),SOIL[0])
		cane.box(root_pos+Vector3.UP*.17,Vector3(.08,.32,.08),Color("#a8aa67"))
		for leaf in 3:
			var yaw := (leaf*2.0+shoot)*0.94
			var tip := root_pos + Vector3(cos(yaw)*.25,.50,sin(yaw)*.25)
			bar(cane,root_pos+Vector3.UP*.20,tip,.09,.045,[Color("#769048"),Color("#97a847"),Color("#718648")][leaf])
		finish(cane,group(art,"Shoot%d" % shoot,root_at),"NewCane")
	bed.box(Vector3(-1.03,.14,-1.37),Vector3(.61,.07,.54),HEMP)
	bed.box(Vector3(-1.03,.21,-1.37),Vector3(.38,.11,.34),Color("#bb9967"))
	bed.box(Vector3(-2.20,0.11,3.20), Vector3(.86,.19,.69), Color("#abb0a1"))
	for slot in 5:
		var z := -4.1+slot*1.25
		for toe in 3:
			bed.box(Vector3(-2.61+.15*toe,.032,z+.11*absf(toe-1)),Vector3(.15,.04,.37),SOIL[1])
	finish(bed,art,"ClayHeadlandAndSeedlings")
	finish(cut,group(art,"OuterFurrow",Vector3.ZERO),"FreshTurnedSoil")
	finish(planted,group(art,"Seeds",Vector3.ZERO),"SownBeans")
	var basket := Blocks.new()
	var post := Vector3(0.34,0.0,-2.54)
	basket.box(post+Vector3.UP*.42,Vector3(.097,.84,.095),WOOD)
	for weave in 6:
		var span := .37+weave*.027
		basket.box(post+Vector3.UP*(.99-weave*.039),Vector3(span,.045,span*.85),
			[Color("#95845a"),Color("#b69d68")][weave%2])
	finish(basket,art,"WickerCreelOnNorthPost")
