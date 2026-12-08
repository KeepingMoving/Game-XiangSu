extends Node3D

const Batch = preload("res://wu_village/world/voxel_batch.gd")
const HAIR := Color("#353031")
const HAIR_DARK := Color("#262529")
const HAIR_LIGHT := Color("#51484a")
const SKIN := Color("#ce916e")
const SKIN_LIGHT := Color("#dcaa88")
const SKIN_SHADE := Color("#b47d64")
const SHIRT := Color("#b1a590")
const CUFF := Color("#d6c8b0")
const APRON := Color("#995847")
const APRON_SHADE := Color("#79473f")
const APRON_LIGHT := Color("#ae6c57")

var _fan_arm: Node3D
var _idle_time := 0.0


func _ready() -> void:
	var palette := Batch.palette_material()
	var body := Batch.new()
	_work_clothes(body)
	_face_and_hair(body)
	body.attach(self, palette).name = "Keeper"

	# The elbow carries the wrist and fan together; the other hand rests on the counter.
	_fan_arm = Node3D.new()
	_fan_arm.name = "FanElbow"
	_fan_arm.position = Vector3(0.251, 0.97, -0.09)
	add_child(_fan_arm)
	var forearm := Batch.new()
	_forearm_and_fan(forearm)
	forearm.attach(_fan_arm, palette).name = "HandAndPalmFan"


func _process(delta: float) -> void:
	_idle_time = fmod(_idle_time + delta, TAU / 1.65)
	_fan_arm.rotation.x = sin(_idle_time * 1.65) * 0.07


func _work_clothes(b: Batch) -> void:
	for side: float in [-1.0, 1.0]:
		var x := side * 0.102
		b.box(Vector3(x, 0.35, 0.0), Vector3(0.17, 0.56, 0.23), Color("#555459"))
		b.box(Vector3(x, 0.115, -0.01), Vector3(0.176, 0.065, 0.244), Color("#676365"))
		b.box(Vector3(x, 0.058, -0.05), Vector3(0.19, 0.095, 0.29), Color("#49434a"))
		b.box(Vector3(x, 0.019, -0.055), Vector3(0.196, 0.038, 0.30), Color("#756857"))
	b.box(Vector3(0, 0.77, 0), Vector3(0.396, 0.38, 0.29), Color("#686063"))
	b.box(Vector3(0, 1.035, 0), Vector3(0.412, 0.46, 0.299), SHIRT)
	b.box(Vector3(0, 1.225, 0), Vector3(0.45, 0.115, 0.253), SHIRT)
	b.box(Vector3(0, 1.31, -0.008), Vector3(0.136, 0.11, 0.135), SKIN_SHADE)
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(side * 0.068, 1.263, -0.12), Vector3(0.064, 0.112, 0.045),
			CUFF, Basis(Vector3.BACK, -side * 0.62))
		b.box(Vector3(side * 0.137, 1.164, -0.148), Vector3(0.038, 0.204, 0.031),
			APRON_SHADE, Basis(Vector3.BACK, -side * 0.24))
	b.box(Vector3(0, 1.032, -0.151), Vector3(0.292, 0.247, 0.034), APRON)
	b.box(Vector3(0, 0.886, 0.0), Vector3(0.42, 0.064, 0.315), APRON_SHADE)
	b.box(Vector3(0, 0.7, -0.14), Vector3(0.40, 0.345, 0.065), APRON)
	b.box(Vector3(0, 0.539, -0.14), Vector3(0.412, 0.044, 0.063), APRON_SHADE)
	b.box(Vector3(-0.054, 0.765, -0.178), Vector3(0.15, 0.133, 0.018), APRON_LIGHT)
	b.box(Vector3(-0.054, 0.827, -0.19), Vector3(0.16, 0.022, 0.015), APRON_SHADE)
	for side: float in [-1.0, 1.0]:
		var x := side * 0.249
		b.box(Vector3(x, 1.119, -0.034), Vector3(0.144, 0.269, 0.164), SHIRT, Basis(Vector3.RIGHT, 0.22))
		b.box(Vector3(x, 1.004, -0.070), Vector3(0.153, 0.075, 0.171), CUFF, Basis(Vector3.RIGHT, 0.22))
	# Left fingertips reach the near edge of the counter from the existing keeper origin.
	b.box(Vector3(-0.235, 0.972, -0.204), Vector3(0.116, 0.107, 0.268), SKIN)
	b.box(Vector3(-0.224, 0.965, -0.353), Vector3(0.128, 0.074, 0.14), SKIN_LIGHT)
	b.box(Vector3(-0.166, 0.984, -0.335), Vector3(0.042, 0.046, 0.078), SKIN)
	b.box(Vector3(-0.239, 0.957, -0.421), Vector3(0.091, 0.045, 0.04), SKIN)


func _face_and_hair(b: Batch) -> void:
	b.box(Vector3(0, 1.447, -0.009), Vector3(0.311, 0.238, 0.277), SKIN)
	b.box(Vector3(0, 1.487, -0.014), Vector3(0.344, 0.235, 0.285), SKIN_LIGHT)
	b.box(Vector3(0.004, 1.352, -0.038), Vector3(0.207, 0.065, 0.215), SKIN)
	b.box(Vector3(0, 1.57, 0.026), Vector3(0.365, 0.133, 0.30), HAIR)
	b.box(Vector3(0.0, 1.604, -0.060), Vector3(0.339, 0.059, 0.211), HAIR)
	b.box(Vector3(0.001, 1.632, 0.034), Vector3(0.274, 0.054, 0.218), HAIR)
	b.box(Vector3(0.003, 1.519, 0.12), Vector3(0.315, 0.189, 0.154), HAIR_DARK)
	# A low three-step chignon reads in profile when approaching along the side lane.
	b.box(Vector3(0, 1.447, 0.206), Vector3(0.207, 0.152, 0.14), HAIR)
	b.box(Vector3(0, 1.443, 0.266), Vector3(0.152, 0.106, 0.076), HAIR_DARK)
	b.box(Vector3(-0.013, 1.437, 0.191), Vector3(0.19, 0.044, 0.027), Color("#85584e"))
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(side * 0.169, 1.485, 0.012), Vector3(0.04, 0.104, 0.09), SKIN)
		b.box(Vector3(side * 0.173, 1.54, 0.0), Vector3(0.047, 0.122, 0.201), HAIR)
		b.box(Vector3(side * 0.138, 1.555, -0.141), Vector3(0.062, 0.065, 0.047), HAIR)
		var x := side * 0.080
		b.box(Vector3(x, 1.510 - side * 0.004, -0.160), Vector3(0.060, 0.019, 0.022),
			HAIR, Basis(Vector3.BACK, side * 0.08))
		b.box(Vector3(x, 1.472, -0.160), Vector3(0.057, 0.027, 0.020), Color("#a28b79"))
		b.box(Vector3(x + 0.003, 1.471, -0.172), Vector3(0.026, 0.028, 0.011), HAIR_DARK)
		b.box(Vector3(side * 0.121, 1.436, -0.156), Vector3(0.049, 0.023, 0.017), Color("#c98d74"))
	# Swept part leaves the brows and both eyes visible from the counter.
	b.box(Vector3(-0.058, 1.568, -0.144), Vector3(0.17, 0.037, 0.051), HAIR)
	b.box(Vector3(-0.097, 1.578, -0.162), Vector3(0.080, 0.014, 0.020), HAIR_LIGHT)
	b.box(Vector3(0.075, 1.594, -0.130), Vector3(0.107, 0.023, 0.048), HAIR_LIGHT)
	b.box(Vector3(-0.002, 1.442, -0.163), Vector3(0.046, 0.074, 0.05), SKIN)
	b.box(Vector3(0.003, 1.421, -0.181), Vector3(0.065, 0.032, 0.033), SKIN_SHADE)
	b.box(Vector3(0.002, 1.383, -0.15), Vector3(0.078, 0.018, 0.028), Color("#955f50"))


func _forearm_and_fan(b: Batch) -> void:
	b.box(Vector3(0, 0.014, -0.085), Vector3(0.112, 0.104, 0.209), SKIN)
	b.box(Vector3(-0.005, 0.031, -0.197), Vector3(0.105, 0.088, 0.082), SKIN_LIGHT)
	b.box(Vector3(-0.057, 0.053, -0.211), Vector3(0.038, 0.048, 0.076), SKIN)
	var weave := Color("#b69a67")
	b.box(Vector3(0.004, 0.102, -0.214), Vector3(0.026, 0.179, 0.021), Color("#866948"))
	b.box(Vector3(0.004, 0.224, -0.212), Vector3(0.134, 0.182, 0.03), weave)
	b.box(Vector3(0.004, 0.227, -0.211), Vector3(0.188, 0.121, 0.032), weave)
	for rib in [-1.0, 0.0, 1.0]:
		b.box(Vector3(0.004 + rib * 0.037, 0.22, -0.23), Vector3(0.010, 0.142, 0.01),
			Color("#d4b980"), Basis(Vector3.BACK, -rib * 0.42))
