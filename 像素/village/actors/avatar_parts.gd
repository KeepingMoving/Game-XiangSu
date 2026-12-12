extends RefCounted
## Original voxel cutouts. Each group is merged before attachment to a moving joint.

const Blocks := preload("res://village/actors/blocks.gd")
const INK := Color("2f2535")
const HAIR := Color("422f39")
const GINGER := Color("805346")
const CREAM := Color("fff3d4")
const SILVER := Color("c3c2b4")
const BLUE := Color("2476ae")
const SKY := Color("5bb9d4")
const NAVY := Color("24446a")
const VERMILION := Color("e94b25")
const ORANGE := Color("ff872d")
const GOLD := Color("ffc850")
const INDIGO := Color("303653")
const TROUSER := Color("414961")
const CLAY := Color("af5534")
const LEATHER := Color("784139")
const SKIN := Color("ffbe84")
const RUDDY := Color("e99b68")


static func body(parent: Node3D, elder: bool) -> void:
	var m := Blocks.new()
	# Waist joint at 0.64 m. A coloured collar separates chin and torso.
	m.block(0, 0.505, 0, 0.23, 0.21, 0.20, RUDDY)
	m.block(0, 0.00, 0, 0.43, 0.17, 0.28, INDIGO)
	if elder:
		m.block(0, 0.258, 0, 0.51, 0.36, 0.32, CREAM)
		m.block(0, 0.442, 0, 0.55, 0.11, 0.31, RUDDY)
		m.block(0, 0.23, -0.086, 0.46, 0.23, 0.236, CREAM)
		m.block(0, 0.086, -0.015, 0.53, 0.086, 0.365, SILVER)
		m.block(0, 0.040, -0.015, 0.51, 0.052, 0.34, NAVY)
		m.block(0, 0.407, -0.158, 0.29, 0.052, 0.028, SILVER)
		m.block(0, 0.414, 0.16, 0.30, 0.036, 0.028, SILVER)
		for side: int in [-1, 1]:
			m.block(side * 0.178, 0.466, 0, 0.116, 0.105, 0.343, CREAM)
			m.block(side * 0.238, 0.264, 0.01, 0.055, 0.303, 0.309, SILVER)
		# Small red embroidered chest patch.
		m.block(0.126, 0.332, -0.172, 0.078, 0.074, 0.031, VERMILION)
		m.block(0.126, 0.334, -0.192, 0.029, 0.032, 0.014, GOLD)
	else:
		m.block(0, 0.279, 0, 0.47, 0.421, 0.295, BLUE)
		m.block(0, 0.075, 0, 0.494, 0.095, 0.307, NAVY)
		m.block(0, 0.306, -0.149, 0.045, 0.406, 0.018, NAVY)
		for side: int in [-1, 1]:
			m.block(side * 0.149, 0.197, -0.154, 0.116, 0.119, 0.027, NAVY)
			m.block(side * 0.149, 0.244, -0.17, 0.134, 0.036, 0.022, SKY)
			m.block(side * 0.195, 0.354, 0.149, 0.036, 0.18, 0.024, NAVY)
		for index: int in range(3):
			m.block(0, 0.163 + 0.11 * index, -0.169, 0.09, 0.024, 0.017, CREAM)
		# A rising sun above stepped peaks, visible from the chase camera.
		m.block(0.067, 0.343, 0.152, 0.085, 0.094, 0.025, GOLD)
		m.block(0.067, 0.343, 0.152, 0.114, 0.055, 0.025, GOLD)
		for x: int in range(-3, 4):
			var h: int = maxi(3 - absi(x + 1), 2 - absi(x - 2))
			m.block(x * 0.045, 0.186 + 0.022 * h, 0.166, 0.045, 0.045 * h, 0.017, SKY)
			m.block(x * 0.045, 0.188 + 0.044 * h, 0.172, 0.045, 0.036, 0.017, CREAM)
		m.block(0, 0.144, 0.162, 0.313, 0.024, 0.018, NAVY)
		m.block(0, 0.501, -0.004, 0.494, 0.09, 0.36, VERMILION)
		m.block(0, 0.543, -0.018, 0.409, 0.046, 0.37, ORANGE)
		m.block(-0.188, 0.477, 0.146, 0.13, 0.107, 0.121, ORANGE)
	m.build(parent, "Waistcoat" if elder else "SunriseJacket")


static func scarf(parent: Node3D) -> MeshInstance3D:
	var m := Blocks.new()
	m.block(-0.043, -0.08, 0.02, 0.105, 0.18, 0.055, VERMILION)
	m.block(-0.086, -0.199, 0.027, 0.104, 0.115, 0.055, VERMILION)
	m.block(-0.086, -0.218, 0.027, 0.106, 0.034, 0.062, GOLD)
	m.block(-0.106, -0.27, 0.027, 0.067, 0.043, 0.049, ORANGE)
	return m.build(parent, "Scarf")


static func face(parent: Node3D, elder: bool) -> MeshInstance3D:
	var m := Blocks.new()
	var skin: Color = RUDDY if elder else SKIN
	var brow: Color = CREAM if elder else HAIR
	m.block(0, 0.258, 0, 0.54, 0.432, 0.478, skin)
	m.block(0, 0.068, -0.026, 0.453, 0.104, 0.399, skin)
	m.block(0, 0.18, -0.254, 0.074, 0.066, 0.055, Color("d87552"))
	m.block(0, 0.105, -0.245, 0.131, 0.033, 0.03, Color("813735"))
	for side: int in [-1, 1]:
		var sx: float = float(side)
		m.block(sx * 0.281, 0.181, -0.015, 0.076, 0.127, 0.094, skin)
		m.block(sx * 0.302, 0.175, -0.048, 0.041, 0.064, 0.047, Color("de7854"))
		m.block(sx * 0.186, 0.149, -0.242, 0.086, 0.04, 0.015, Color("f18066"))
		m.block(sx * 0.116, 0.313, -0.254, 0.12, 0.046 if elder else 0.026, 0.041, brow)
		m.block(sx * 0.184, 0.296, -0.25, 0.053, 0.033, 0.032, brow)
		m.block(sx * 0.071, 0.12, -0.248, 0.03, 0.03, 0.026, Color("8c3934"))
	if elder:
		# Bare crown surrounded by stepped silver tufts, visible even from the back.
		m.block(0, 0.461, 0, 0.452, 0.105, 0.385, skin)
		m.block(0, 0.521, 0, 0.345, 0.044, 0.269, SKIN)
		m.block(0, 0.287, 0.193, 0.577, 0.267, 0.161, SILVER)
		m.block(0, 0.329, 0.24, 0.478, 0.158, 0.106, CREAM)
		m.block(0, 0.398, -0.241, 0.178, 0.017, 0.01, Color("cd7856"))
		for side: int in [-1, 1]:
			m.block(side * 0.268, 0.351, 0.038, 0.114, 0.187, 0.335, CREAM)
			m.block(side * 0.249, 0.266, -0.121, 0.088, 0.147, 0.155, SILVER)
			m.block(side * 0.299, 0.324, 0.143, 0.078, 0.124, 0.167, SILVER)
			m.block(side * 0.24, 0.439, 0.122, 0.112, 0.064, 0.151, CREAM)
			m.block(side * 0.083, 0.141, -0.27, 0.131, 0.054, 0.059, CREAM)
			m.block(side * 0.139, 0.106, -0.261, 0.077, 0.075, 0.052, SILVER)
		m.block(0, 0.036, -0.23, 0.202, 0.078, 0.102, CREAM)
		m.block(0, -0.012, -0.221, 0.121, 0.047, 0.094, SILVER)
	else:
		m.block(0, 0.44, 0.024, 0.592, 0.206, 0.534, HAIR)
		m.block(0, 0.325, 0.171, 0.578, 0.296, 0.208, INK)
		m.block(0, 0.545, 0.026, 0.462, 0.082, 0.412, HAIR)
		m.block(-0.096, 0.6, -0.045, 0.127, 0.062, 0.105, HAIR)
		m.block(-0.166, 0.62, -0.052, 0.073, 0.048, 0.09, GINGER)
		for side: int in [-1, 1]:
			m.block(side * 0.253, 0.307, -0.109, 0.085, 0.191, 0.198, HAIR)
			m.block(side * 0.277, 0.35, -0.126, 0.065, 0.08, 0.128, INK)
		for i: int in range(6):
			var x: float = -0.225 + i * 0.09
			var drop: float = [0.103, 0.06, 0.024, 0.071, 0.033, 0.11][i]
			m.block(x, 0.465 - drop * 0.5, -0.228, 0.091, 0.159 + drop, 0.099, HAIR)
			m.block(x, 0.282 - drop * 0.4, 0.246, 0.092, 0.218 + drop, 0.093, HAIR)
		m.block(0.119, 0.442, 0.292, 0.149, 0.037, 0.014, Color("62403a"))
		m.block(0.027, 0.407, 0.293, 0.071, 0.041, 0.015, Color("62403a"))
	m.build(parent, "Face")
	var eyes := Blocks.new()
	for side: int in [-1, 1]:
		eyes.block(side * 0.122, 0, 0, 0.066, 0.082 if elder else 0.102, 0.026, INK)
		eyes.block(side * 0.122 - 0.011, 0.018, -0.012, 0.025, 0.025, 0.013, CREAM)
	var gaze: MeshInstance3D = eyes.build(parent, "Eyes")
	gaze.position = Vector3(0, 0.231, -0.246)
	return gaze


static func arm(shoulder: Node3D, elbow: Node3D, elder: bool) -> void:
	var upper := Blocks.new()
	var skin: Color = RUDDY if elder else SKIN
	upper.block(0, -0.1, 0, 0.156, 0.306, 0.182, skin if elder else BLUE)
	upper.block(0, -0.132, 0, 0.183, 0.161, 0.209, skin if elder else BLUE)
	if not elder:
		upper.block(0, -0.211, 0, 0.186, 0.057, 0.212, NAVY)
		upper.block(0, -0.25, 0, 0.179, 0.053, 0.205, SKY)
	upper.build(shoulder, "Sleeve")
	var lower := Blocks.new()
	lower.block(0, -0.075, 0, 0.151, 0.223, 0.149, skin)
	lower.block(0, -0.18, 0, 0.153, 0.064, 0.16, VERMILION if elder else LEATHER)
	lower.block(0, -0.26, -0.01, 0.162, 0.124, 0.176, skin)
	lower.block(0, -0.237, -0.092, 0.087, 0.07, 0.053, skin)
	lower.build(elbow, "Hand")


static func leg(hip: Node3D, knee: Node3D, elder: bool) -> void:
	var upper := Blocks.new()
	upper.block(0, -0.136, 0, 0.205, 0.343, 0.245, TROUSER)
	upper.block(0, -0.168, -0.114, 0.164, 0.082, 0.025, INDIGO)
	upper.build(hip, "Thigh")
	var lower := Blocks.new()
	lower.block(0, -0.079, 0, 0.192, 0.237, 0.218, TROUSER)
	lower.block(0, -0.166, 0, 0.202, 0.071, 0.23, INDIGO)
	lower.block(0, -0.218, 0, 0.15, 0.077, 0.176, CREAM)
	lower.block(0, -0.277, -0.041, 0.213, 0.095, 0.309, INK if elder else CLAY)
	lower.block(0, -0.308, -0.062, 0.218, 0.062, 0.36, INK if elder else LEATHER)
	lower.block(0, -0.345, -0.062, 0.222, 0.03, 0.36, CREAM)
	if not elder:
		lower.block(0, -0.267, -0.175, 0.167, 0.044, 0.061, GOLD)
		lower.block(0, -0.267, 0.108, 0.058, 0.051, 0.034, ORANGE)
	lower.build(knee, "Boot")


static func bag(parent: Node3D) -> MeshInstance3D:
	var m := Blocks.new()
	var widths: Array[float] = [0.67, 0.78, 0.83, 0.78, 0.65, 0.43]
	var depths: Array[float] = [0.39, 0.47, 0.54, 0.51, 0.435, 0.301]
	var fabric: Array[Color] = [Color("c62b2f"), CREAM, Color("2263ac")]
	for row: int in range(6):
		var width: float = widths[row] / 9.0
		for column: int in range(9):
			var tint: Color = fabric[column % 3]
			if row == 1 or row == 4:
				tint = tint.darkened(0.095)
			var crease: float = 0.012 if column % 2 == 0 else 0.0
			m.block((column - 4) * width, -0.24 + row * 0.108, crease, width, 0.108,
					depths[row], tint)
	# Hem, twin straps and a drawstring knot.
	m.block(0, -0.288, 0, 0.68, 0.04, 0.405, NAVY)
	for side: int in [-1, 1]:
		m.block(side * 0.166, 0.066, 0.242, 0.051, 0.366, 0.097, NAVY)
		m.block(side * 0.166, -0.158, 0.207, 0.051, 0.115, 0.086, NAVY)
		m.block(side * 0.166, 0.076, 0.294, 0.082, 0.063, 0.021, GOLD)
		m.block(side * 0.184, 0.172, -0.21, 0.061, 0.26, 0.139, NAVY)
	m.block(0, 0.375, 0, 0.321, 0.068, 0.251, GOLD)
	m.block(-0.068, 0.427, 0, 0.165, 0.079, 0.196, VERMILION)
	m.block(0.065, 0.446, 0, 0.145, 0.112, 0.167, BLUE)
	return m.build(parent, "WovenBag")
