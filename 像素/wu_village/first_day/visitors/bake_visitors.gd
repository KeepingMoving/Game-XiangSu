extends SceneTree
## Rebuild the three original, articulated voxel figures and the turnable market arrow.
## Godot --headless --path 像素 --script res://wu_village/first_day/visitors/bake_visitors.gd

const Blocks := preload("res://wu_village/world/voxel_batch.gd")
const DIR := "res://wu_village/first_day/visitors/"

var material := Blocks.palette_material()
var failed := false


func _initialize() -> void:
	var cat := Node3D.new()
	cat.name = "StarCat"
	make_cat(cat)
	save_model(cat, "star_cat")
	var bean := Node3D.new()
	bean.name = "Bean"
	make_bean(bean)
	save_model(bean, "bean")
	var guest := Node3D.new()
	guest.name = "Photographer"
	make_guest(guest)
	save_model(guest, "photographer")
	var sign := Node3D.new()
	sign.name = "Sign"
	make_sign(sign)
	save_model(sign, "market_arrow")
	quit(1 if failed else 0)


func save_model(model: Node3D, file: String) -> void:
	for child in model.find_children("*", "", true, false):
		child.owner = model
	var scene := PackedScene.new()
	var err := scene.pack(model)
	if err == OK:
		err = ResourceSaver.save(scene, DIR + file + ".scn", ResourceSaver.FLAG_COMPRESS)
	if err != OK:
		push_error("Could not bake " + file + ": " + error_string(err))
		failed = true
	model.free()


func part(parent: Node3D, label: String, at: Vector3, blocks: Blocks) -> Node3D:
	var joint := Node3D.new()
	joint.name = label
	joint.position = at
	parent.add_child(joint)
	blocks.attach(joint, material).name = "Voxels"
	return joint


func rod(b: Blocks, a: Vector3, end: Vector3, width: float, color: Color) -> void:
	var span := end - a
	var up := Vector3.RIGHT if absf(span.normalized().y) > 0.96 else Vector3.UP
	b.box((a + end) * 0.5, Vector3(width, width, span.length()), color, Basis.looking_at(span, up))


func oval(b: Blocks, at: Vector3, radii: Vector3, tint: Color, bands: int = 7, rows: int = 7) -> void:
	# Each shallow row spans a solid chord. Exposed pixels step around all three axes.
	for y in bands:
		var h := 2.0 * (y + 0.5) / bands - 1.0
		for z in rows:
			var d := 2.0 * (z + 0.5) / rows - 1.0
			var left := 1.0 - h * h - d * d
			if left <= 0:
				continue
			var extent := maxf(0.035, snappedf(sqrt(left) * radii.x, 0.035))
			var center := at + Vector3(0, h * radii.y, d * radii.z)
			var shade := tint.lightened(maxf(0.0, h) * 0.07)
			b.box(center, Vector3(2 * extent, 2 * radii.y / bands, 2 * radii.z / rows), shade)


func make_cat(root_node: Node3D) -> void:
	var lime := Color("#acd969")
	var deep := Color("#76a349")
	var cream := Color("#dceea1")
	var ink := Color("#344635")
	var body := Blocks.new()
	oval(body, Vector3(0,0.54,0.08), Vector3(0.34,0.38,0.36), deep)
	oval(body, Vector3(0,0.52,-0.11), Vector3(0.22,0.25,0.21), cream)
	for side: float in [-1.0, 1.0]:
		for tier in 3:
			body.box(Vector3(side*(0.27+0.026*tier),0.54+0.073*tier,0.02),
				Vector3(0.11,0.10,0.28), lime if tier % 2 else deep)
	part(root_node,"Body",Vector3.ZERO,body)
	var head := Blocks.new()
	oval(head,Vector3.ZERO,Vector3(0.52,0.36,0.33),lime,9,9)
	for side: float in [-1.0,1.0]:
		for tier in 4:
			head.box(Vector3(side*(0.31+0.017*tier),0.244+0.069*tier,0.015),
				Vector3(0.255-0.054*tier,0.085,0.165-0.025*tier),deep if tier == 3 else lime)
			if tier < 3:
				head.box(Vector3(side*(0.31+0.017*tier),0.271+0.054*tier,-0.070+0.011*tier),
					Vector3(0.114-0.034*tier,0.063,0.022),Color("#d4bd79"))
		for tuft in 3:
			head.box(Vector3(side*(0.420+0.035*tuft),-0.149+0.074*tuft,-0.038),
				Vector3(0.11,0.08,0.25),cream if tuft == 0 else lime)
		oval(head,Vector3(side*0.145,-0.094,-0.269),Vector3(0.183,0.120,0.115),cream,5,5)
		head.box(Vector3(side*0.211,0.057,-0.303),Vector3(0.172,0.042,0.031),ink,
			Basis(Vector3.BACK,side*0.14))
		head.box(Vector3(side*0.188,0.041,-0.324),Vector3(0.052,0.054,0.021),Color("#243831"))
		for whisker in 2:
			rod(head,Vector3(side*0.280,-0.1-0.058*whisker,-0.291),
				Vector3(side*0.574,-0.066-0.104*whisker,-0.300),0.020,Color("#668a53"))
	head.box(Vector3(0,-0.105,-0.372),Vector3(0.089,0.047,0.046),Color("#906e62"))
	rod(head,Vector3(-0.015,0.31,0),Vector3(0.065,0.56,0.011),0.043,deep)
	rod(head,Vector3(0.065,0.56,0.011),Vector3(0.027,0.68,0.016),0.036,lime)
	oval(head,Vector3(0.023,0.69,0.016),Vector3(0.070,0.066,0.066),Color("#efe692"),5,5)
	part(root_node,"Head",Vector3(0,1.00,-0.034),head)
	for side: float in [-1.0,1.0]:
		var foot := Blocks.new()
		oval(foot,Vector3(0,-0.095,-0.04),Vector3(0.144,0.108,0.167),cream,5,5)
		part(root_node,"LeftFoot" if side < 0 else "RightFoot",Vector3(side*0.164,0.205,0.025),foot)
	var tail := Blocks.new()
	var a := Vector3.ZERO
	for ring in 7:
		var b := a + Vector3(0.029 if ring < 4 else -0.038,0.046+0.009*ring,0.079-0.016*ring)
		rod(tail,a,b,0.134 if ring < 5 else 0.107,deep if ring % 3 == 0 else lime)
		a = b
	part(root_node,"Tail",Vector3(0.19,0.48,0.29),tail)


func make_bean(root_node: Node3D) -> void:
	var skin := Color("#c5d948")
	var sun := Color("#e7e263")
	var stem := Color("#7d9d39")
	var body := Blocks.new()
	oval(body,Vector3(0,0.56,0.00),Vector3(0.39,0.35,0.28),skin,7,7)
	# The blue woven apron, pocket and seed patch distinguish the stall keeper from the cat.
	body.box(Vector3(0,0.52,-0.252),Vector3(0.42,0.35,0.054),Color("#487b81"))
	body.box(Vector3(0,0.435,-0.284),Vector3(0.219,0.116,0.029),Color("#81aba0"))
	for side: float in [-1.0,1.0]:
		rod(body,Vector3(side*0.18,0.76,-0.224),Vector3(side*0.21,0.62,-0.268),0.052,Color("#ece2a2"))
		oval(body,Vector3(side*0.384,0.53,-0.002),Vector3(0.111,0.158,0.111),skin,5,5)
	part(root_node,"Body",Vector3.ZERO,body)
	var head := Blocks.new()
	oval(head,Vector3.ZERO,Vector3(0.49,0.37,0.31),sun,9,9)
	for side: float in [-1.0,1.0]:
		oval(head,Vector3(side*0.33,-0.095,-0.176),Vector3(0.215,0.171,0.163),skin)
		oval(head,Vector3(side*0.38,-0.092,-0.319),Vector3(0.080,0.046,0.034),Color("#edb45b"),5,5)
		head.box(Vector3(side*0.151,0.076,-0.310),Vector3(0.068,0.083,0.032),Color("#434d34"))
		head.box(Vector3(side*0.159,0.097,-0.328),Vector3(0.018,0.019,0.012),Color("#fff1bd"))
		var bud := Vector3(side*0.314,0.544,0.015)
		rod(head,Vector3(side*0.198,0.270,0.01),bud,0.062,stem)
		oval(head,bud,Vector3(0.112,0.107,0.103),skin,5,5)
	head.box(Vector3(0,-0.078,-0.314),Vector3(0.068,0.026,0.024),Color("#926f3e"))
	part(root_node,"Head",Vector3(0,0.985,-0.025),head)
	for side: float in [-1.0,1.0]:
		var foot := Blocks.new()
		foot.box(Vector3(0,-0.096,0),Vector3(0.12,0.192,0.139),stem)
		oval(foot,Vector3(0,-0.204,-0.047),Vector3(0.147,0.077,0.17),Color("#739347"),5,5)
		part(root_node,"LeftFoot" if side < 0 else "RightFoot",Vector3(side*0.172,0.282,0.02),foot)


func make_guest(root_node: Node3D) -> void:
	var hair := Color("#31323a")
	var skin := Color("#d9a27d")
	var coat := Color("#548991")
	var body := Blocks.new()
	body.box(Vector3(0,0.63,0.005),Vector3(0.42,0.42,0.285),coat)
	body.box(Vector3(0,0.443,0.005),Vector3(0.445,0.075,0.307),Color("#395e66"))
	for side: float in [-1.0,1.0]:
		var arm := Blocks.new()
		arm.box(Vector3(0,-0.092,0),Vector3(0.127,0.196,0.164),coat)
		arm.box(Vector3(0,-0.21,-0.014),Vector3(0.108,0.105,0.128),skin)
		part(root_node,"LeftArm" if side < 0 else "RightArm",Vector3(side*0.24,0.775,0),arm)
	rod(body,Vector3(-0.17,0.81,-0.15),Vector3(-0.018,0.57,-0.16),0.034,Color("#784c3c"))
	rod(body,Vector3(0.167,0.81,-0.15),Vector3(0.06,0.57,-0.16),0.034,Color("#784c3c"))
	var camera := Blocks.new()
	camera.box(Vector3.ZERO,Vector3(0.204,0.133,0.092),Color("#d6c7a1"))
	camera.box(Vector3(0.004,0,-0.061),Vector3(0.085,0.079,0.055),hair)
	camera.box(Vector3(0.010,0.003,-0.094),Vector3(0.042,0.040,0.022),Color("#7399a1"))
	for side: float in [-1.0,1.0]:
		camera.box(Vector3(side*0.115,-0.016,0.026),Vector3(0.065,0.075,0.066),skin)
	part(root_node,"CameraRig",Vector3(0.028,0.55,-0.19),camera)
	body.box(Vector3(0.043,0.793,-0.124),Vector3(0.225,0.103,0.110),Color("#cd794b"))
	part(root_node,"Body",Vector3.ZERO,body)
	var head := Blocks.new()
	oval(head,Vector3(0,-0.018,0),Vector3(0.425,0.383,0.306),skin,9,9)
	oval(head,Vector3(0,0.155,0.046),Vector3(0.456,0.322,0.333),hair,9,9)
	for side: float in [-1.0,1.0]:
		head.box(Vector3(side*0.384,0.027,0.011),Vector3(0.112,0.271,0.25),hair)
		head.box(Vector3(side*0.143,-0.061,-0.315),Vector3(0.062,0.077,0.030),Color("#383638"))
		head.box(Vector3(side*0.137,-0.042,-0.332),Vector3(0.019,0.019,0.014),Color("#ead6ae"))
		head.box(Vector3(side*0.206,-0.139,-0.289),Vector3(0.088,0.030,0.035),Color("#cb836c"))
	# Five staggered locks sweep from the high right part to the low left temple.
	for lock in 6:
		var x := -0.32+lock*0.115
		head.box(Vector3(x,0.115+lock*0.030,-0.235+0.06*absf(x)),
			Vector3(0.132,0.166,0.136),hair.lightened(0.025*(lock%3)))
	head.box(Vector3(0.012,-0.133,-0.308),Vector3(0.081,0.063,0.064),Color("#c68c68"))
	head.box(Vector3(0.02,-0.203,-0.278),Vector3(0.084,0.021,0.028),Color("#965f53"))
	part(root_node,"Head",Vector3(0,1.195,0),head)
	for side: float in [-1.0,1.0]:
		var foot := Blocks.new()
		foot.box(Vector3(0,-0.075,0),Vector3(0.181,0.161,0.23),Color("#696a60"))
		foot.box(Vector3(0,-0.227,0),Vector3(0.133,0.187,0.149),skin)
		foot.box(Vector3(0,-0.332,-0.028),Vector3(0.155,0.088,0.221),skin)
		part(root_node,"LeftFoot" if side < 0 else "RightFoot",Vector3(side*0.117,0.379,0.012),foot)


func make_sign(root_node: Node3D) -> void:
	var post := Blocks.new()
	post.box(Vector3(0,0.55,0),Vector3(0.11,1.10,0.11),Color("#806446"))
	post.box(Vector3(0,0.06,0),Vector3(0.45,0.12,0.40),Color("#948976"))
	part(root_node,"Post",Vector3.ZERO,post)
	var pointer := Blocks.new()
	pointer.box(Vector3(0,0,0),Vector3(0.17,0.243,0.89),Color("#377476"))
	for i in 3:
		pointer.box(Vector3(0,0,0.45+0.048*i),Vector3(0.17,0.265-0.074*i,0.06),Color("#efbe60"))
	pointer.box(Vector3(0,0.135,-0.02),Vector3(0.165,0.021,0.82),Color("#86aaa0"))
	part(root_node,"Pointer",Vector3(0,0.95,0),pointer)
