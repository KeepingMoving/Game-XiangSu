extends RefCounted
## The gate, shrine and street houses share a layered, upturned tile roof.

const Brush := preload("res://village/world/art/voxel_brush.gd")
const WOOD := "633728"
const RED := "bd3e25"
const JADE := "207472"
const GOLD := "ffa936"
const RIDGE := "304451"
const TILE := "485c67"
const IVORY := "ffefb8"
var b: Brush


func build(brush: Brush) -> void:
	b = brush
	_gate()
	_shrine()
	for s: int in [-1, 1]:
		var n := 0
		for z: int in [-139, -125, -108, -71, -56, -42]:
			b.origin(9.8 * s, z + (2.0 if s > 0 else 0.0), -s * PI / 2.0)
			_courtyard(n, s)
			n += 1
		for z: int in [-25, -10, 7, 20]:
			b.origin(34.6 * s, z, -s * PI / 2.0)
			_courtyard(n, s)
			n += 1
	b.origin()


func _lantern(x: float, top: float, z: float, size: float = 1.0) -> void:
	b.box(x, top - 0.34 * size, z, 0.04 * size, 0.34 * size, 0.04 * size, WOOD)
	b.box(x, top - size * 1.18, z, 0.42 * size, size * 0.9, 0.42 * size, GOLD)
	b.box(x, top - size * 1.1, z, 0.68 * size, size * 0.75, 0.68 * size, "b32a19")
	b.box(x, top - size, z, 0.78 * size, size * 0.56, 0.78 * size, "f64021")
	b.box(x, top - size * 0.97, z - size * 0.395, 0.1 * size, size * 0.49, 0.02, "ff8146")
	b.box(x, top - size * 1.62, z, 0.12 * size, 0.45 * size, 0.12 * size, "ff701e")
	b.box(x, top - size * 1.36, z, 0.16 * size, 0.08 * size, 0.16 * size, GOLD)


func _roof(x: float, y: float, z: float, span: float, depth: float, rows: int, ornate: bool) -> void:
	var tread := depth / float(rows * 2)
	var rise := tread * (0.48 if ornate else 0.37)
	var dark := RIDGE if ornate else "394957"
	var faces := TILE if ornate else "56636b"
	for k: int in [-1, 1]:
		for i in rows:
			var d := span - (0.3 * i if ornate else 0.0)
			var h := y + i * rise
			var p := z + k * (rows - i - 0.5) * tread
			b.box(x, h, p, d, rise + 0.11, tread + 0.04, dark)
			b.box(x, h + rise + 0.07, p, d + 0.03, 0.074, tread + 0.07, faces)
			if ornate:
				for end: int in [-1, 1]:
					for j in 3:
						b.box(x + end * (d * 0.5 + j * 0.25), h + j * 0.13,
							p, 0.3, rise + 0.21, tread + 0.06, faces if j == 2 else dark)
		var end_z := z + k * depth * 0.5
		b.box(x, y - 0.13, end_z, span - 0.15, 0.13, 0.14, WOOD)
		for i in int(span / 0.32):
			b.box(x - span * 0.5 + i * 0.32 + 0.16, y - 0.04, end_z + k * 0.05, 0.16, 0.17, 0.19, faces)
	var top := y + rows * rise
	b.box(x, top, z, span - 0.25, 0.35, 0.45, dark)
	b.box(x, top + 0.35, z, span - 0.06, 0.07, 0.55, faces)
	if ornate:
		for s: int in [-1, 1]:
			for j in 3:
				b.box(x + s * (span * 0.5 - 0.45 + 0.17 * j), top + 0.32 + 0.18 * j,
					z, 0.35, 0.22, 0.44, GOLD if j == 2 else dark)


func _gate() -> void:
	# Twin pillars straddle the spawn and put the upper sign inside the starting frame.
	b.origin(0, -207.1)
	for s: int in [-1, 1]:
		for pair: int in [0, 1]:
			var x := (3.85 + 3.2 * pair) * s
			var h := 5.62 - pair * 1.25
			for z: float in [-2.4, 0.0]:
				b.wall(x, z, 1.0, h, 1.0)
				b.box(x, 0, z, 1.24, 0.25, 1.24, "706961")
				b.box(x, 0.25, z, 1.05, 0.61, 1.05, "ad9e88")
				b.box(x, 0.86, z, 0.91, 0.16, 0.91, "e3d2af")
				b.box(x, 1.02, z, 0.69, h - 1.02, 0.69, RED)
				b.box(x, 1.02, z - 0.355, 0.51, h - 1.05, 0.03, "e34627")
				for level: float in [1.16, h - 1, h - 0.42]:
					b.box(x, level, z, 0.76, 0.08, 0.76, GOLD)
				for i in 3:
					b.box(x, h - 0.3 + i * 0.23, z, 0.92 + i * 0.44, 0.22,
						0.9 + i * 0.36, [WOOD, JADE, RED][i])
			b.box(x, h - 0.42, -1.05, 0.65, 0.4, 3.0, WOOD)
			if pair == 0:
				b.box(x, 1.45, -2.78, 0.48, 2.6, 0.06, "802e23")
				b.sign_text(x, 2.75, -2.824, "科\n学\n健\n身" if s == -1 else "强\n身\n健\n体", 0.49, "ffe49a")
		b.box(s * 5.4, 3.7, -1, 3.95, 1.0, 2.4, JADE)
		b.box(s * 5.4, 3.76, -2.23, 3.82, 0.15, 0.08, GOLD)
		_lantern(s * 5.4, 3.78, -2, 1.14)
		_roof(s * 5.4, 4.95, -1, 5.5, 4.35, 5, true)
		_lantern(s * 2.73, 4.52, -0.57, 1.02)
	b.box(0, 4.45, 0.12, 9.35, 0.34, 0.95, WOOD)
	b.box(0, 4.64, 0.1, 9.2, 1.3, 0.75, JADE)
	b.box(0, 5.88, -0.16, 10, 0.23, 0.69, RED)
	for i in range(-6, 7):
		b.box(0.75 * i, 5.6, -0.71, 0.23, 0.47, 0.75, GOLD)
		b.box(0.75 * i, 5.78, -0.8, 0.63, 0.2, 0.86, JADE)
	b.box(0, 4.35, -0.61, 5.48, 1.42, 0.32, WOOD)
	b.box(0, 4.4, -0.81, 5.35, 1.32, 0.12, GOLD)
	b.box(0, 4.49, -0.91, 5.15, 1.15, 0.1, "243d49")
	b.sign_text(0, 5.06, -0.988, "天下第一吴家村", 0.65, "ffdf81", 85)
	_roof(0, 6.15, -0.85, 10.45, 5.45, 6, true)
	b.origin()


func _shrine() -> void:
	b.origin(0, 170)
	b.box(0, 0, 0, 56, 5, 26, "b0997d")
	for level in 4:
		var xspan := 52.0 - level * 8.0
		var y := 5.0 + level * 9.6
		b.box(0, y, 0, xspan - 4, 6, 16, "af4026")
		b.box(0, y + 4.8, 0, xspan, 1.3, 21, JADE)
		for i in range(-3, 4):
			b.box(i * (xspan - 2.0) / 6, y, -8.8, 1.1, 6, 1.1, RED)
		_roof(0, y + 6.1, 0, xspan + 4.5, 20, 6, true)
	b.box(0, 44, 0, 2.3, 3.6, 2.3, GOLD)
	b.origin()


func _courtyard(n: int, side: int) -> void:
	var is_shop := n in [1, 4, 7, 9]
	var width := b.rng.randf_range(9.8, 11.65)
	var h := 4.0 if n % 3 != 0 else 6.9
	var tint: String = ["ad5430", "c76039", "b6573b", "cd7044"][n % 4]
	b.box(0, 0, 3.4, width, h, 6, tint)
	b.box(0, 0, 0.32, width + 0.17, 0.62, 0.37, "79685b")
	b.box(0, h - 0.44, 0.31, width + 0.19, 0.42, 0.5, "ead3a8")
	for k in int(11 * h):
		var relief := snappedf(b.rng.randf_range(0.8, h - 0.75), 0.2)
		b.box(width * 0.5 * side, relief, snappedf(b.rng.randf_range(0.6, 6.0), 0.25),
			0.044, 0.18, 0.45, "af5d42" if k % 2 == 0 else "c47652")
	for k in int(17 * h):
		b.box(snappedf(b.rng.randf_range(-4.7, 4.7), 0.25), snappedf(
			b.rng.randf_range(0.75, h - 0.82), 0.2), 0.39, 0.44, 0.168, 0.044,
			"9f4934" if k % 2 == 0 else "dd8b5b")
	_roof(0, h, 3.4, width + 1.05, 8, 6, false)
	b.box(3, h + 0.35, 5.3, 0.62, 2.72, 0.65, "965542")
	b.box(3, h + 3.02, 5.3, 0.85, 0.35, 0.85, "584947")
	b.box(0, 0, 0.2, 2.35, 2.83, 0.4, WOOD)
	b.box(0, 0, 0.02, 1.92, 2.52, 0.13, "8e3023")
	for s: int in [-1, 1]:
		var x := s * 3.43
		b.box(s * 0.14, 1.16, -0.08, 0.096, 0.15, 0.12, GOLD)
		b.box(s * 1.35, 0.42, 0.24, 0.35, 2.3, 0.1, "e8371e")
		for line in 6:
			b.box(s * 1.35, 0.6 + line * 0.33, 0.16, 0.15, 0.16, 0.06, "ffae56")
		for level in (2 if h > 5 else 1):
			var wy := 1.16 + level * 3.08
			b.box(x, wy, 0.25, 2.23, 1.64, 0.31, "5c3631")
			for col in range(-1, 2):
				for row in 2:
					b.box(x + col * 0.633, wy + 0.14 + row * 0.73, 0.08,
						0.55, 0.64, 0.08, "355352" if row == 0 else "6e9293")
			b.box(x, wy - 0.1, 0.22, 2.46, 0.19, 0.66, "eadac0")
		if not is_shop:
			_lantern(s * 1.83, 3.68, -0.18, 0.7)
	if is_shop:
		b.box(0, 2.95, -0.09, 6.3, 0.95, 0.4, RED if side == -1 else JADE)
		b.sign_text(0, 3.45, -0.318, ["吴记鲜果", "早点铺", "大碗面", "吴家茶馆", "乡里好物"][(n / 2 + (1 if side == 1 else 0)) % 5], 0.58, IVORY)
		for i in range(-7, 8):
			b.box(0.44 * i, 2.78, -0.86, 0.44, 0.16, 1.73, "f6d797" if i % 2 == 0 else RED)
			b.box(0.44 * i, 2.53, -1.66, 0.44, 0.26, 0.16, "f6d797" if i % 2 == 0 else RED)
		for ix in range(-2, 3):
			var offset := ix * 0.89
			b.box(offset, 0, -0.65, 0.86, 0.8, 0.86, "93512e")
			b.box(offset, 0.73, -0.65, 0.88, 0.16, 0.88, "db9149")
			for j in 3:
				for k in 3:
					b.box(offset + j * 0.24 - 0.24, 0.86, -0.84 + 0.24 * k, 0.22,
						b.rng.randf_range(0.17, 0.31), 0.22, ["f14a17", "eb9615", "6b9b37"][absi(ix)])
	else:
		b.box(-3.1, 2.96, -0.34, 3.45, 0.09, 0.12, WOOD)
		for i in 6:
			var top := -4.44 + i * 0.52
			b.box(top, 2.42, -0.34, 0.32, 0.65, 0.24, "ec9120")
			b.box(top, 2.55, -0.38, 0.37, 0.29, 0.29, "f3b323")
			b.box(top, 2.92, -0.34, 0.2, 0.2, 0.17, "7d8a37")
	b.box(0, 0, -0.36, 3, 0.2, 1.56, "978776")
	b.box(0, 0.2, -0.18, 2.75, 0.16, 0.92, "c6ad8e")
