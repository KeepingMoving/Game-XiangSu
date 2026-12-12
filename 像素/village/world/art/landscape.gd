extends RefCounted
## Rice fields, roadside verges, country lanes and a silhouette skyline.

const Brush := preload("res://village/world/art/voxel_brush.gd")
var b: Brush


func build(brush: Brush) -> void:
	b = brush
	_ground()
	_mountains()
	for s: int in [-1, 1]:
		_verge(s)
		_fields(s)
		_power_lines(s)
		_fences(s)
	b.origin()


func _ground() -> void:
	b.wall(0, -90, 80, 1, 268, -1)
	b.wall(0, -219, 18, 4, 1)
	b.wall(0, 30, 68, 4, 1)
	for s: int in [-1, 1]:
		b.wall(9 * s, -126.5, 1, 5, 185)
		b.wall(33.5 * s, -2.5, 1, 5, 65)
		b.wall(21 * s, -34.5, 25.5, 5, 1)
	b.box(0, -1.18, -43, 720, 1.0, 700, "86a84c")
	b.box(0, -0.47, -124, 17.8, 0.44, 210, "839c4c")
	b.box(0, -0.17, -125, 9.9, 0.12, 204, "b39468")
	for i in 48:
		var z := -222 + 4 * i
		for j in range(-1, 2):
			b.box(3.0 * j, -0.1, z - (1.0 if i == 47 else 0.0), 2.986, 0.10, 1.97 if i == 47 else 3.97, ["b1a78e", "b5ad96", "b3a991", "b8aa90"][b.rng.randi() % 4])
		for s: int in [-1, 1]:
			b.box(s * 4.76, -0.1, z, 0.47, 0.19, 3.95, "beaa8c")
			for k in 4:
				b.box(s * b.rng.randf_range(2.3, 4.52), 0.003, z + b.rng.randf_range(-2, 2),
					0.12 + k * 0.064, 0.007, 0.17, "a59881" if k % 2 else "c9b18a")
	b.box(0, -0.16, -2, 77, 0.135, 68, "b4ad72")
	b.box(0, -0.18, 115, 12.6, 0.14, 176, "dbc699")
	b.box(0, -0.19, 0, 640, 0.1, 13, "d6be92")


func _mountains() -> void:
	for i in 52:
		var angle := i * TAU / 52
		var radius := b.rng.randf_range(262.0, 282.0)
		var x := sin(angle) * radius
		var z := cos(angle) * radius - 58
		var peak := b.rng.randf_range(0.44, 1.04)
		for k in 6:
			var span := 93.0 - k * 13.0
			b.box(x + k * 2, -0.3 + k * peak * 9.0, z, span, 9.1 * peak,
				span, "678e82" if k < 3 else "7c9c96")
		if i % 2 == 0:
			var y := b.rng.randf_range(40, 81)
			for j in 5:
				b.box(x * 0.8 + j * 7, y + b.rng.randf_range(0, 4),
					z * 0.86, 13 + j, b.rng.randf_range(4, 11), 20, "fffbeb")


func _verge(side: int) -> void:
	for i in 585:
		var z := b.rng.randf_range(-216, -35)
		var x := side * b.rng.randf_range(5.04, 8.4)
		var green: String = ["8baf44", "708f37", "b5c955", "7da246", "668d3c"][b.rng.randi() % 5]
		b.box(x, -0.05, z, 0.22, b.rng.randf_range(0.1, 0.41), 0.14, green)
		if i % 5 == 0:
			b.box(x + 0.18, -0.04, z, 0.08, 0.52, 0.09, "527640")
			b.box(x + 0.18, 0.43, z, 0.22, 0.15, 0.22, ["fff1c9", "ffaf25", "ff6a39"][i % 3])
	for z: int in [-200, -176, -153, -96, -78]:
		var tree_z := float(z) + (4.0 if side < 0 else 0.0)
		var x := side * 7.0
		_tree(x, tree_z, b.rng.randf_range(0.69, 1.0))
		b.wall(x, tree_z, 0.74, 5.2, 0.74)
	for i in 80:
		_tree(side * b.rng.randf_range(22, 136), b.rng.randf_range(-225, -40), b.rng.randf_range(0.66, 1.6))
	for i in 36:
		_tree(side * b.rng.randf_range(39, 105), b.rng.randf_range(-38, 120), b.rng.randf_range(0.83, 1.6))
	for i in 17:
		_tree(side * b.rng.randf_range(9, 43), 36 + i * 6, b.rng.randf_range(0.72, 1.3))


func _tree(x: float, z: float, scale: float) -> void:
	b.box(x, -0.21, z, 0.74 * scale, 5.0 * scale, 0.74 * scale, "74513b")
	var palette: Array = [["2f5436", "396936", "578232", "718d35"], ["3e6038", "506c2b", "708926", "87a23e"], ["285f4d", "347943", "618629", "789339"]][b.rng.randi() % 3]
	for i in 6:
		var dx := x + scale * b.rng.randf_range(-1.64, 1.64)
		var dz := z + scale * b.rng.randf_range(-1.64, 1.64)
		var dy := (3.7 + 0.33 * i) * scale
		b.box(dx, dy, dz, 3.45 * scale, 2.2 * scale, 3.2 * scale, palette[i / 2])
		b.box(dx, dy + 1.97 * scale, dz, 2.9 * scale, 0.8 * scale, 2.65 * scale, palette[i / 2 + 1])
		if absf(x) < 20:
			for j in 8:
				var a := j * PI / 4.0
				b.box(dx + 1.8 * cos(a), dy + j * 0.19, dz + 1.8 * sin(a), 0.86 * scale,
					(1.15 - j * 0.053) * scale, 0.79 * scale, palette[(i + 1) / 2])


func _fields(side: int) -> void:
	for patch: int in [-202, -184, -166, -92]:
		for row in 22:
			var x := side * (10.1 + row * 1.6)
			b.box(x, -0.18, patch, 1.57, 0.33, 16.6, "8da345")
			for i in 12:
				var z := patch - 7.3 + i * 1.31
				b.box(x, 0.12, z, 1.26, 0.43 + b.rng.randf_range(-0.16, 0.09), 1.2,
					["d3a534", "c59524", "ebc438", "ce9d23"][b.rng.randi() % 4])
				if row < 5:
					b.box(x + 0.28, 0.51, z - 0.27, 0.32, 0.23, 0.28, "fff279")
	for n in 6:
		var x := side * (13.0 + n * 4.5)
		var z := -160 + 5.0 * (n % 3)
		for i in 5:
			b.box(x, -0.12 + i * 0.61, z, 3.0 - i * 0.5, 0.69, 3.0 - i * 0.5,
				"c08b40" if i < 4 else "e5ac50")


func _power_lines(side: int) -> void:
	if side < 0:
		return
	for i in 7:
		var z := -194.0 + 26 * i
		var x := 8.14
		b.box(x, 0, z, 0.26, 7.4, 0.26, "827666")
		b.box(x, 6.93, z, 2.12, 0.16, 0.17, "494241")
		b.wall(x, z, 0.3, 7.22, 0.3)
		for s: int in [-1, 1]:
			b.box(x + s * 0.77, 7, z, 0.17, 0.4, 0.17, "d0bc99")
			if i == 6:
				continue
			for k in 10:
				var h := 7.35 - sin((k + 0.5) * PI / 10.0) * 0.91
				var slope := -0.11 * cos((k + 0.5) * PI / 10.0)
				b.box(x + s * 0.77, h, z + k * 2.6 + 1.3, 2.65, 0.045, 0.045, "484443", slope, PI / 2.0)


func _fences(side: int) -> void:
	for start: int in [-216, -196, -176, -105]:
		b.box(side * 8.54, 0.25, start + 8, 0.24, 0.21, 18, "91704a")
		b.box(side * 8.54, 0.83, start + 8, 0.24, 0.21, 18, "b08659")
		for i in 12:
			b.box(side * 8.54, -0.1, start + i * 1.6, 0.27, 1.36, 0.29, "875a38")
	for n in 3:
		b.origin(5.64 * side, -180 + 64 * n)
		b.box(0, 0, 0, 0.65, 1.34, 0.38, "ece0bc")
		b.box(0, 1.16, 0, 0.66, 0.23, 0.39, "d74427")
		b.sign_text(0, 0.92, -0.21, "槐树", 0.24, "693a29", 24)
		b.sign_text(0, 0.54, -0.21, "%d米" % (180 - n * 64), 0.23, "a33621", 24)
		b.wall(0, 0, 0.65, 1.34, 0.38)
	b.origin()
	b.box(0, 0, -218.5, 18, 1.33, 0.48, "8c7252")
	b.box(0, 1.32, -218.5, 18.1, 0.22, 0.62, "675641")
