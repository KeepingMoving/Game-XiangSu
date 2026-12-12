extends RefCounted
## The square is visually organized by the round pavement and the old pagoda tree.

const Brush := preload("res://village/world/art/voxel_brush.gd")
var b: Brush


func build(brush: Brush) -> void:
	b = brush
	_paving()
	_tree()
	_draw_machine()
	_exercise_mat()
	_ditch()
	for side: int in [-1, 1]:
		_railings(side)
		_flowers(side)
	_scene_props()
	b.origin()


func _paving() -> void:
	for z in range(-33, 31, 2):
		for x in range(-33, 34, 2):
			var r := roundi(sqrt(float(x * x + z * z)))
			var road := absi(x) < 6 or absi(z) < 6
			var tint: String = ["9b826d", "a18873", "a88e79"][b.rng.randi() % 3]
			if road or r < 19:
				tint = ["afa182", "b5a68a", "b3a285"][b.rng.randi() % 3]
			if r == 19 or r == 20:
				tint = "b16a47"
			b.box(x, -0.09, z, 1.975, 0.09, 1.972, tint)
	for i in 560:
		b.box(b.rng.randf_range(-32.0, 32.0), 0.003, b.rng.randf_range(-32.0, 29.0),
			b.rng.randf_range(0.07, 0.38), 0.007, 0.16, "9e7e5c" if i % 2 else "c9b18c")
	# Trees shed little patches of leaves instead of covering the action zones.
	for i in 320:
		var theta := b.rng.randf_range(0, TAU)
		var r := b.rng.randf_range(1.5, 14)
		b.box(cos(theta) * r - 2, 0.013, sin(theta) * r, 0.16, 0.016, 0.075,
			["92a44d", "e9aa36", "ffda61", "b3b149"][i % 4], 0, theta)


func _tree() -> void:
	b.origin(-2.75, 1)
	# Keep the trunk west of the zero point reserved for returning from the road.
	b.wall(0, 0, 3.15, 7.2, 3.15)
	for i in 9:
		var cx := floorf(i / 3.0) * 0.24
		var r := 3.16 - i * 0.128
		b.box(cx, 0.77 * i, -0.13 * (i % 3), r, 0.79, r, "64432b" if i % 2 == 0 else "593923")
	for i in 16:
		var ang := i * TAU / 16
		var x := cos(ang)
		var z := sin(ang)
		b.box(x * 1.4, 0, z * 1.4, 0.57, 3.92 + i % 4, 0.55, "735031" if i % 2 == 0 else "4e3529")
		if x < 0.1:
			b.box(x * 1.77, 0, z * 1.77, 0.8, 0.38, 0.76, "66442e")
	# Arms grow outwards beneath tiered, flat, voxel canopies.
	for i in 12:
		var theta := i * TAU / 12
		var radius := 7.6 + (i % 3) * 0.86
		for j in 9:
			var t := j / 8.0
			var x := 0.65 + cos(theta) * radius * t
			var z := sin(theta) * radius * t
			var y := 3.42 + i % 3 + sqrt(t) * 4.2
			b.box(x, y, z, 1.34 - 0.4 * t, 1.25, 1.2, "70432b" if j % 2 == 0 else "513425")
		for k in 4:
			var x := 0.75 + cos(theta) * (radius - k * 1.65) + b.rng.randf_range(-1, 1)
			var z := sin(theta) * (radius - k * 1.65) + b.rng.randf_range(-1, 1)
			_leaf_mass(x, 7.5 + i % 3 + k * 1.52 + sin(theta * 4.0 + k * 2.2) * 0.85, z)
		if i in [0, 1, 3, 5, 7, 8, 10, 11]:
			_blessing(0.7 + cos(theta) * radius, 8.2 + i % 3, sin(theta) * radius)
	_leaf_mass(0.74, 14.3, 0.0)
	b.origin()


func _leaf_mass(x: float, y: float, z: float) -> void:
	var palette: Array = [["1e4936", "286132", "417531", "72a033"], ["284e2f", "37612f", "65912c", "8aae36"], ["245440", "316b39", "52862d", "83a235"]][b.rng.randi() % 3]
	for i in 4:
		var span := 3.48 + sin(i * PI / 3.0) * 1.66
		b.box(x + i * 0.12, y + i * 0.72, z - i * 0.12, span, 0.78, span + 0.31, palette[i])
	for i in 20:
		var theta := i * TAU / 20.0
		var x1 := x + cos(theta) * 2.93
		var z1 := z + sin(theta) * 2.93
		var y1 := y + b.rng.randf_range(0.08, 2.57)
		b.box(x1, y1, z1, 1.19, 1.13, 1.26, palette[clampi(roundi(y1 - y), 0, 3)])
		if i % 3 == 0:
			b.box(x1, y1 - 0.17, z1, 0.31, 0.21, 0.3, "fff1b2")


func _blessing(x: float, y: float, z: float) -> void:
	for k in 3:
		var length := 3.0 + b.rng.randf_range(-0.72, 1.1)
		var dx := x + 0.31 * k
		b.box(dx, y - length, z, 0.14, length, 0.08, "e73521" if k % 2 else "b92718")
		b.box(dx, y - length - 0.34, z, 0.23, 0.47, 0.12, "f6a325")
		b.box(dx, y - length - 0.25, z - 0.09, 0.14, 0.27, 0.04, "b73522")


func _draw_machine() -> void:
	b.origin(0, -5)
	b.box(0, 0, 0, 1.59, 0.16, 1.06, "522c22")
	b.box(0, 0.16, 0, 1.41, 0.87, 0.89, "bd2e22")
	b.box(0, 0.17, -0.453, 1.21, 0.74, 0.05, "e0401e")
	b.box(0, 0.94, 0, 1.55, 0.09, 1.02, "ffb82b")
	b.box(0, 0.31, -0.49, 0.78, 0.34, 0.08, "71352b")
	b.box(0, 0.37, -0.535, 0.63, 0.19, 0.06, "2f2730")
	b.box(0, 0.34, -0.6, 0.82, 0.065, 0.2, "e78e21")
	b.box(0, 1.03, 0, 1.33, 0.78, 0.88, "1c4c52")
	for x in [-0.65, 0.65]:
		b.box(x, 1.03, -0.44, 0.1, 0.78, 0.11, "ffd364")
		for y in 4:
			b.box(x, 1.08 + 0.18 * y, -0.505, 0.06, 0.08, 0.03, "fffbb3")
	for i in 5:
		for j in 2:
			var tint: String = ["f5be36", "eb5541", "81cfb0", "8fa5e8", "f6d556"][(i + j * 2) % 5]
			b.box((i - 2) * 0.21, 1.07 + 0.22 * j, -0.45, 0.18, 0.19, 0.15, tint)
			b.box((i - 2) * 0.21 + 0.035, 1.17 + 0.22 * j, -0.534, 0.06, 0.05, 0.022, "fff1b2")
	b.box(0, 1.58, 0, 1.56, 0.48, 1, "da3521")
	b.box(0, 2.06, 0, 1.78, 0.14, 1.16, "205b5f")
	b.box(0, 2.2, 0, 1.38, 0.13, 1.0, "34817c")
	b.sign_text(0, 1.83, -0.52, "异能抽取", 0.31, "fff4b8")
	b.sign_text(0, 0.79, -0.51, "新手保底", 0.16, "fff6de", 20)
	b.origin()


func _exercise_mat() -> void:
	b.origin(8, 6)
	b.box(0, 0.015, 0, 3, 0.035, 3, "7c4231")
	b.box(0, 0.05, 0, 2.85, 0.014, 2.85, "bf5236")
	for i in range(-7, 8):
		b.box(0, 0.064, i * 0.18, 2.47, 0.015, 0.16, "eac474" if i % 2 else "edb961")
	for x in [-1.37, 1.37]:
		for z in [-1.37, 1.37]:
			b.box(x, 0.079, z, 0.18, 0.015, 0.18, "ffe4a6")
	b.origin()


func _ditch() -> void:
	b.origin(14, 10)
	b.box(0, 0.014, 0, 7.3, 0.006, 3.82, "8f6647")
	b.box(0, 0.02, 0, 6.88, 0.009, 3.51, "634330")
	b.box(0, 0.029, 0, 6.4, 0.013, 2.92, "422d25")
	for s: int in [-1, 1]:
		for i in range(-4, 5):
			b.box(i * 0.78, 0.021, s * 1.88, 0.74, 0.075 + 0.032 * (i % 2), 0.28, "a97350")
		for i in 5:
			b.box(3.61 * s, 0.019, (i - 2) * 0.74, 0.3, 0.14, 0.67, "976547")
	for i in 27:
		b.box(b.rng.randf_range(-3, 3), 0.042, b.rng.randf_range(-1.26, 1.26),
			b.rng.randf_range(0.12, 0.44), 0.04, 0.14, "74462f")
	b.origin()


func _railings(s: int) -> void:
	b.origin(0, 29.36)
	b.box(16 * s, 0, 0, 32, 0.75, 0.32, "8e6b4c")
	for i in 16:
		b.box(s * (2 * i + 0.85), 0, 0, 0.27, 1.14, 0.42, "70543c")
	b.box(16 * s, 0.92, 0, 32, 0.18, 0.29, "9a6e47")
	if s == 1:
		b.box(0, 0.5, 0, 3.42, 1.1, 0.43, "ba4126")
		b.sign_text(0, 1.05, -0.24, "前方施工", 0.55, "fff4bd")
	b.origin(21 * s, -34, PI)
	b.box(0, 0, 0, 24.63, 0.93, 0.45, "986441")
	b.box(0, 0.93, 0, 24.72, 0.14, 0.52, "5a412d")
	b.origin()


func _flowers(side: int) -> void:
	for center: Vector2 in [Vector2(26, 21), Vector2(18, 23), Vector2(28, -12), Vector2(13,-27)]:
		var px := center.x * side
		b.origin(px, center.y)
		b.box(0, 0, 0, 6.4, 0.45, 1.95, "954632")
		b.box(0, 0.45, 0, 6.48, 0.14, 2.04, "e29c65")
		b.box(0, 0.59, 0, 6.1, 0.04, 1.73, "71513d")
		b.wall(0, 0, 6.4, 0.62, 2)
		for j in 72:
			var x := b.rng.randf_range(-2.93, 2.93)
			var z := b.rng.randf_range(-0.69, 0.69)
			var height := b.rng.randf_range(0.13, 0.57)
			b.box(x, 0.62, z, 0.27, height, 0.28, "689339" if j % 2 == 0 else "7db148")
			if j % 3 == 0:
				b.box(x, 0.62 + height, z, 0.23, 0.16, 0.22, "f36534" if j % 2 == 0 else "ffcb38")
	b.origin()


func _scene_props() -> void:
	for pos: Vector2 in [Vector2(-10, 10), Vector2(-14, -7), Vector2(21, 20), Vector2(27, -8)]:
		b.origin(pos.x, pos.y, PI / 2.0 if pos.x < 0 else -PI / 2.0)
		for x: int in [-1, 1]:
			b.box(x, 0, 0.39, 0.16, 1.08, 0.18, "4b5b58")
			b.box(x, 0, -0.36, 0.16, 0.53, 0.18, "4b5b58")
		for n in 4:
			b.box(0, 0.47, -0.34 + n * 0.21, 3.1, 0.12, 0.18, "965b32")
		for n in 2:
			b.box(0, 0.71 + n * 0.18, 0.32, 3.1, 0.15, 0.12, "ab6934")
		b.wall(0, 0, 3.1, 0.93, 0.89)
	# Tiled bulletin board with layered red paper notices.
	b.origin(-7.3, 0.85)
	for s: int in [-1, 1]:
		b.box(1.38 * s, 0, 0, 0.16, 2.41, 0.18, "633827")
	b.wall(0, 0, 3.23, 2.67, 0.42)
	b.box(0, 0.68, 0, 3.26, 1.6, 0.29, "9e5530")
	b.box(0, 0.83, -0.144, 2.96, 1.31, 0.04, "752a20")
	b.box(0, 2.32, 0, 3.7, 0.15, 0.9, "374650")
	b.box(0, 2.47, 0, 3.55, 0.12, 0.62, "53616a")
	b.box(0, 2.59, 0, 3.49, 0.11, 0.34, "374650")
	b.sign_text(0, 1.92, -0.197, "村 务 公 开 栏", 0.26, "ffe3a8")
	for i in range(-3, 4):
		b.box(i * 0.395, 1.03, -0.19, 0.34, 0.61, 0.02, "d34729" if i % 2 else "eed895")
		for j in 4:
			b.box(i * 0.395, 1.15 + j * 0.102, -0.216, 0.23, 0.035, 0.02, "713d29")
	b.origin()
