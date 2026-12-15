extends RefCounted
## 04 号。朝 +Z，脚底为原点，+Y 向上，右手位于 -X。房间和关节用米。
## 面部和衣领的切面用毫米标注，组装时合批。灯光、层和道具由舞台管理。
const Palette := preload("res://scripts/apartment/palette_model.gd")
const FONT := preload("res://room404/assets/sans.ttf")
const FRONT := Vector3.BACK
const SIDES := [-1., 1.]
const SKIN := Color("e5aa83")
const HAIR := Color("191922")
const COAT := Color("21454a")
const IVORY := Color("e9dfc6")


class Head:
	extends Node3D
	const HEIGHT := 1.59
	var portrait: MeshInstance3D

	func idle(seconds: float, speech := 0., glance := 0.) -> void:
		var breath := sin(seconds * 1.83)
		position.y = HEIGHT + .003 * breath
		rotation.z = -.022 + .006 * breath
		var phase := absf(fposmod(seconds, 4.25) - 3.15)
		var blink := 1. - smoothstep(.033, .117, phase)
		_weight(0, blink)
		_weight(1, clampf(speech, 0., 1.))
		_weight(2, clampf(glance, 0., 1.) * (1. - blink))

	func _weight(index: int, amount: float) -> void:
		if not is_equal_approx(amount, portrait.get_blend_shape_value(index)):
			portrait.set_blend_shape_value(index, amount)


class Wrist:
	extends Node3D
	var elbow: Node3D
	var anchor: Vector3

	func carry(occupied: bool, clearance := INF, roll := 0.,
			normal := Vector3.BACK, bounds := AABB()) -> void:
		elbow.position = anchor
		if not occupied:
			elbow.rotation = Vector3(1.02, -.25, -.11)
			basis = Basis.IDENTITY
			return
		# Project the rotated box onto the obstacle normal in the actor's
		# frame, including the grip offset, knuckles and a small trim margin.
		var grip := Basis(Vector3.BACK, roll)
		var axis := grip.transposed() * normal
		var extent := axis.dot(bounds.get_center()) + .5 * axis.abs().dot(bounds.size)
		var limit := clearance - maxf(.085, extent) - .008 - anchor.dot(normal)
		var bend := 1.49 * smoothstep(-.10, .22, position.dot(normal) - limit)
		# Sweep past the outside of the hip before lowering the wrist. A
		# narrow or empty grip needs less room than a serving dish.
		var width := clampf(bounds.size.x / .32, .0, 1.)
		var around_hip := .96 * smoothstep(.14, .72, bend) - .31 * smoothstep(.91, 1.49, bend)
		var swing := lerpf(.37 * bend, around_hip, width)
		var pose := Basis(Vector3.BACK, -swing) * Basis(Vector3.RIGHT, bend)
		# Turn the forearm onto the intersection of its reach sphere and
		# the allowed plane. The palm stays level independently of the elbow.
		var arm := pose * position
		if arm.dot(normal) > limit:
			var radius := position.length()
			if limit < -radius:
				elbow.position += normal * (limit + radius)
				limit = -radius
			var tangent := arm.slide(normal).normalized()
			var goal := normal * limit + tangent * sqrt(maxf(.0, radius*radius - limit*limit))
			pose = Basis(Quaternion(arm.normalized(), goal.normalized())) * pose
		elbow.basis = pose
		basis = pose.transposed() * grip


# Small cut faces keep the same sharp silhouette as the room's box batches.
# Each independent part has a single coloured surface, including small trim.
class Form:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var lids: Array[Vector2i] = []
	var irises: Array[Vector2i] = []
	var lips: Array[Vector2i] = []

	func triangle(a: Vector3, b: Vector3, c: Vector3, color: Color, outward: Vector3) -> void:
		var n := (c - a).cross(b - a)
		if n.length_squared() < .0001:
			return
		if n.dot(outward) < 0.:
			var swap := b
			b = c
			c = swap
			n = -n
		n = n.normalized()
		vertices.append(a * .001)
		vertices.append(b * .001)
		vertices.append(c * .001)
		for i: int in 3:
			normals.append(n)
			colors.append(color)

	func panel(points: Array, color: Color, outward: Vector3 = Vector3.BACK) -> void:
		for i: int in range(1, points.size() - 1):
			triangle(points[0], points[i], points[i + 1], color, outward)

	func bridge(lower: Array, upper: Array, color: Color, outward: Vector3) -> void:
		for i: int in lower.size() - 1:
			panel([lower[i], upper[i], upper[i + 1], lower[i + 1]], color, outward)

	func block(center: Vector3, size: Vector3, color: Color, roll := 0.) -> void:
		var axes := Basis(Vector3.BACK, deg_to_rad(roll)) * Basis.from_scale(size * .5)
		for i: int in 3:
			var a := axes[(i+1) % 3]
			var b := axes[(i+2) % 3]
			for side: float in [-1., 1.]:
				var dir := axes[i] * side
				var p := center + dir
				panel([p-a-b,p+a-b,p+a+b,p-a+b], color, dir)

	func bake(parent: Node3D, label: String, shapes: Dictionary = {}) -> MeshInstance3D:
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = vertices
		data[Mesh.ARRAY_NORMAL] = normals
		data[Mesh.ARRAY_COLOR] = colors
		var mesh := ArrayMesh.new()
		var poses: Array[Array] = []
		# Additive offsets let the eyelids close without attenuating the jaw.
		if shapes:
			mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_RELATIVE
			var flat := PackedVector3Array()
			flat.resize(vertices.size())
			for key: String in shapes:
				var pose := []
				pose.resize(Mesh.ARRAY_MAX)
				pose[Mesh.ARRAY_VERTEX] = shapes[key]
				pose[Mesh.ARRAY_NORMAL] = flat
				mesh.add_blend_shape(key)
				poses.append(pose)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data, poses)
		var paint := StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		paint.vertex_color_is_srgb = true
		paint.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		paint.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		var node := MeshInstance3D.new()
		node.name = label
		node.mesh = mesh
		node.material_override = paint
		parent.add_child(node)
		return node


static func build(parent: Node3D, mat: ShaderMaterial, fade: GradientTexture2D) -> Dictionary:
	var body := Palette.new(parent, "Tenant04", mat, FONT)
	body.root.set_meta("fade", fade)
	_limbs(body)
	body.flush(false)
	var clothes := Form.new()
	_jacket(clothes)
	clothes.bake(body.root, "Coat")
	var head := Head.new()
	head.name = "TenantHead"
	body.root.add_child(head)
	head.position = Vector3(0., Head.HEIGHT, .014)
	var portrait := Form.new()
	_face(portrait)
	_hair(portrait)
	head.portrait = portrait.bake(head, "Portrait", _poses(portrait))
	var pivot := Vector3(-.276,1.01,.013)
	var arm := body.joint("RightForearm", pivot) as Palette
	_forearm(arm)
	arm.flush(false)
	var wrist := Wrist.new()
	wrist.name = "RightGrip"
	wrist.elbow = arm.root
	wrist.anchor = pivot
	arm.root.add_child(wrist)
	wrist.position = Vector3(-.185, 1.063, .344) - pivot
	wrist.carry(false)
	return {"person": body.root, "head": head, "wrist": wrist}


# Front half-sections: height, half-width, depth at six positions across
# the cheek, depth of the back of the skull. The eye sockets are recessed.
const SPAN := [0., .25, .5, .75, .9, 1.]
const PROFILE := [
	[-140, 23, 94, 93, 91, 88, 83, 74, 36],
	[-132, 44, 104, 103, 100, 94, 83, 59, 5],
	[-112, 70, 107, 106, 101, 90, 71, 29, -28],
	[-91, 84, 109, 107, 100, 86, 61, -1, -58],
	[-63, 92, 109, 108, 103, 88, 68, 8, -82],
	[-29, 99, 110, 109, 105, 92, 72, 18, -101],
	[-13, 101, 109, 105, 101, 89, 68, 15, -109],
	[4, 102, 108, 100, 97, 86, 64, 13, -112],
	[21, 104, 112, 109, 102, 91, 66, 15, -118],
	[50, 106, 111, 109, 103, 90, 67, 15, -120],
	[82, 103, 104, 103, 97, 85, 61, 10, -116],
	[118, 87, 77, 75, 69, 54, 37, 8, -95],
	[141, 45, 41, 41, 39, 30, 21, 4, -59],
]


static func _contour(row: Array, x: float) -> float:
	var t: float = absf(x) / row[1]
	for i: int in range(1, SPAN.size()):
		if t <= SPAN[i]:
			return lerpf(row[i + 1], row[i + 2], inverse_lerp(SPAN[i - 1], SPAN[i], t))
	return row[7]


static func _skin(x: float, y: float, depth: float) -> Vector3:
	for i: int in range(1, PROFILE.size()):
		var lo: Array = PROFILE[i - 1]
		var hi: Array = PROFILE[i]
		if y <= hi[0]:
			var z := lerpf(_contour(lo, x), _contour(hi, x), inverse_lerp(lo[0], hi[0], y))
			return Vector3(x, y, z + depth)
	return Vector3(x, y, depth)


# Curved, tapered strips for the brow, eyelids and lips. Each sample uses
# x, lower/upper edge and a small relief measured from the local face plane.
static func _line(form: Form, side: float, path: Array, color: Color) -> void:
	var previous: Array = []
	for sample: Array in path:
		var x: float = side * sample[0]
		var relief: float = sample[3] * .58
		var section := [_skin(x, sample[1], relief), _skin(x, sample[2], relief)]
		if not previous.is_empty():
			form.bridge(previous, section, color, FRONT)
		previous = section


static func _poses(face: Form) -> Dictionary:
	var blink := PackedVector3Array()
	var glance := PackedVector3Array()
	var speak := PackedVector3Array()
	for shape: PackedVector3Array in [blink, glance, speak]:
		shape.resize(face.vertices.size())
	for lid: Vector2i in face.lids:
		for i: int in range(lid.x, lid.y):
			var p := face.vertices[i] * 1000.
			var y := -4. + .004 * pow(absf(p.x) - 40., 2.) + p.y * .15
			blink[i] = _skin(p.x, y, 2.) * .001 - face.vertices[i]
			glance[i] = blink[i] * .24
	for iris: Vector2i in face.irises:
		for i: int in range(iris.x, iris.y):
			glance[i] = Vector3(-.0018, -.0023, .0002)
	# The chin travels down and slightly back around hinges at the ears.
	for i: int in face.vertices.size():
		var p := face.vertices[i]
		var travel := smoothstep(.068, .113, -p.y) * smoothstep(-.036, .088, p.z)
		speak[i] = Vector3(0., -.0076, -.0019) * travel
	for lip: Vector2i in face.lips:
		for i: int in range(lip.x, lip.y):
			var p := face.vertices[i]
			var lower := smoothstep(.082, .083, -p.y)
			var center := 1. - smoothstep(.009, .035, absf(p.x))
			speak[i] = Vector3(-p.x * .04, lerpf(.0014, -.0087, lower), -.0004 * lower) * center
	return {"Blink":blink, "Speak":speak, "Glance":glance}


static func _face(form: Form) -> void:
	for side: float in SIDES:
		var previous: Array = []
		for row: Array in PROFILE:
			var width: float = row[1] * side
			var curve := []
			for i: int in SPAN.size():
				curve.append(Vector3(width * SPAN[i], row[0], row[i + 2]))
			curve.append(Vector3(width * .96, row[0], row[8] * .49))
			curve.append(Vector3(width * .68, row[0], row[8] * .89))
			curve.append(Vector3(0., row[0], row[8]))
			if not previous.is_empty():
				for i: int in curve.size() - 1:
					var normal := Vector3(side * SPAN[mini(i, 5)], 0., 1. - i * .21)
					var tone := SKIN.darkened(.08 if i >= 4 else .0)
					if row[0] <= -112:
						tone = tone.darkened(.04)
					if row[0] == 21 and i < 3:
						tone = Color("d39a76")
					form.panel([previous[i], curve[i], curve[i+1], previous[i+1]], tone, normal)
			else:
				form.panel(curve, SKIN.darkened(.32), Vector3.DOWN)
			previous = curve
		_ear(form, side)
		_eye(form, side)
		_nose(form, side)
		_mouth(form, side)


static func _ear(form: Form, s: float) -> void:
	var outline := [Vector3(94, -52, 12), Vector3(103, -61, 10), Vector3(114, -54, 5),
		Vector3(123, -36, -1), Vector3(126, -11, -4), Vector3(121, 1, -1),
		Vector3(111, 3, 8), Vector3(97, -8, 20)]
	var edge := Vector3(s, 1., 1.)
	for i: int in outline.size():
		var a: Vector3 = outline[i] * edge
		var b: Vector3 = outline[(i+1) % outline.size()] * edge
		var back := Vector3(104 * s, -20, -23)
		var center := Vector3(109 * s, -25, 16)
		var p := a.lerp(center, .28)
		var q := b.lerp(center, .28)
		form.panel([a, b, q, p], SKIN, FRONT)
		form.triangle(p, q, center, Color("b9694b") if i < 4 else Color("894932"), FRONT)
		form.triangle(a, b, back, Color("b56e52"), Vector3(s, 0., -1.))


static func _eye(form: Form, s: float) -> void:
	var ink := Color("261b1b")
	_line(form, s, [[10,20,22,3],[19,14,26,6],[26,15,27,6],[38,18,29,5],[59,24,33,5],
		[68,24,31,5],[80,20,22,4]], Color("302122"))
	_line(form, s, [[18,15,18,7],[26,16,21,7],[39,19,23,7],[61,24,28,7],[76,22,23,6]], ink)
	_line(form, s, [[19,-2,0,2],[27,6,9,3],[43,9,11,3],[58,9,10,3],[68,5,6,2]], Color("935c46"))
	var lid_start := form.vertices.size()
	_line(form, s, [[18,-6,-5,3],[25,-6,0,4],[35,-7,5,5],[48,-6,6,5],
		[59,-4,5,5],[68,1,2,4]], Color("e4cbb4"))
	var iris_start := form.vertices.size()
	_line(form, s, [[31,-2,1,6],[34,-6,5,7],[42,-8,6,7],[49,-5,6,7],[52,-1,4,6]], Color("39251f"))
	_line(form, s, [[34,-3,-1,8],[40,-6,-2,8],[47,-5,-1,8],[50,-1,0,8]], Color("9b5b31"))
	_line(form, s, [[36,-3,4,9],[41,-5,6,9],[46,-3,5,9]], Color("15151a"))
	var glint := 41. + 3. * s
	_line(form, s, [[glint-1.6,1,4,10],[glint+1.6,1,4,10]], Color("fffce3"))
	form.irises.append(Vector2i(iris_start, form.vertices.size()))
	_line(form, s, [[16,-7,-6,7],[23,-2,2,7],[35,3,8,10],[48,4,9,10],
		[60,3,8,8],[67,1,6,7],[74,6,7,6]], ink)
	_line(form, s, [[19,-7,-5,6],[32,-8,-7,6],[48,-8,-6,10],[59,-5,-3,7],[68,0,3,7]], Color("743b2b"))
	form.lids.append(Vector2i(lid_start, form.vertices.size()))
	_line(form, s, [[26,-12,-11,2],[42,-15,-13,2],[57,-12,-10,2],[65,-8,-7,2]], Color("c38268"))


static func _nose(form: Form, s: float) -> void:
	var last := []
	for row: Array in [[21,13,113,113],[6,12,115,111],[-17,12,127,119],[-39,14,137,132],
			[-45,18,140,134],[-50,19,135,127],[-54,17,127,119],[-59,4,110,110]]:
		var width: float = row[1] * s
		var strip := [Vector3(0, row[0], row[2]), Vector3(width * .46, row[0], row[3]),
			_skin(width, row[0], .7)]
		if not last.is_empty():
			var tone := SKIN if row[0] >= -45 else Color("d58c69")
			form.bridge(last, strip, tone, Vector3(s * .25, 0., 1.))
		last = strip
	form.panel([Vector3(5*s,-53,128),Vector3(9*s,-49,131),Vector3(14*s,-49,124),
		Vector3(16*s,-52,120),Vector3(10*s,-53,124)], Color("743e2a"))


static func _mouth(form: Form, s: float) -> void:
	var lip_start := form.vertices.size()
	var last := []
	var shades := [Color("a45d4a"),Color("592924"),Color("d68066"),Color("b46a53")]
	for row: Array in [[0,-76,-82,-84,-89,-93,5],[8,-74,-81,-83,-88,-92,5],
			[19,-77,-81,-83,-87,-89,3],[30,-80,-81,-82,-82,-82,1],[34,-81,-81,-82,-82,-82,.5]]:
		var strip := []
		for i: int in 5:
			var depth: float = [.15,1.,.8,.85,.15][i]*row[6]
			strip.append(_skin(row[0]*s,row[i+1],depth))
		if not last.is_empty():
			for i: int in 4:
				form.panel([last[i],strip[i],strip[i+1],last[i+1]],shades[i])
		last = strip
	form.lips.append(Vector2i(lip_start, form.vertices.size()))
	_line(form, s, [[0,-98,-95,2],[11,-97,-95,2],[20,-94,-94,2]], Color("bd7c5d"))


# Each lock follows a bent spine. Diamond sections taper into the tips,
# giving the fringe a side profile as well as a broken front silhouette.
static func _lock(form: Form, path: Array, color: Color, normal: Vector3 = FRONT) -> void:
	var last := []
	var axis := normal.normalized()
	for i: int in path.size():
		var p: Vector4 = path[i]
		var before: Vector4 = path[maxi(0, i-1)]
		var after: Vector4 = path[mini(path.size()-1, i+1)]
		var delta := after - before
		var cross := axis.cross(Vector3(delta.x, delta.y, delta.z)).normalized()
		var center := Vector3(p.x, p.y, p.z)
		var shape := [center - cross * p.w, center + axis * p.w * .61,
			center + cross * p.w, center - axis * p.w * .61]
		if not last.is_empty():
			for j: int in 4:
				var k := (j+1) % 4
				var outward: Vector3 = (shape[j] + shape[k]) * .5 - center
				if p.w == 0.:
					outward = last[j] + last[k] - Vector3(before.x, before.y, before.z) * 2.
				var tint := color.lightened(.046) if j == 0 else color.darkened(.14 if j >= 2 else .0)
				form.panel([last[j], shape[j], shape[k], last[k]], tint, outward)
		last = shape


static func _hair(form: Form) -> void:
	# Height, breadth, fringe and nape depths, sideways shift of crown.
	var last := []
	for row: Array in [[-73,80,-42,-101,0],[-46,102,-11,-125,0],[-4,114,30,-137,0],
			[43,122,82,-140,0],[83,119,115,-134,-3],[123,107,112,-116,-7],
			[153,81,88,-91,-12],[171,48,53,-52,-19],[177,15,21,-16,-24]]:
		var ring := []
		for i: int in 20:
			var angle := TAU * i / 20.
			var z := cos(angle)
			ring.append(Vector3(sin(angle) * row[1] + row[4], row[0], lerpf(row[3], row[2], z*.5+.5)))
		if not last.is_empty():
			for i: int in 20:
				var k := (i+1) % 20
				var normal := Vector3(sin(TAU*i/20.), 0., cos(TAU*i/20.))
				form.panel([last[i], ring[i], ring[k], last[k]], HAIR.darkened(.18), normal)
		else:
			form.panel(ring, HAIR, Vector3.DOWN)
		last = ring
	form.panel(last, HAIR, Vector3.UP)
	# An off-centre part. Longer locks fall over his right brow.
	var satin := Color("27262d")
	var black := Color("13131d")
	_lock(form, [Vector4(26,94,91,16),Vector4(15,139,105,26),Vector4(-26,165,87,28),
		Vector4(-76,152,65,23),Vector4(-124,136,30,0)], HAIR)
	_lock(form, [Vector4(22,92,104,15),Vector4(-4,133,118,24),Vector4(-47,134,122,29),
		Vector4(-92,101,93,24),Vector4(-127,81,70,8),Vector4(-144,85,55,0)], satin)
	_lock(form, [Vector4(23,94,110,13),Vector4(-12,112,131,21),Vector4(-58,89,124,30),
		Vector4(-94,50,103,20),Vector4(-116,12,72,0)], HAIR)
	_lock(form, [Vector4(18,87,114,17),Vector4(-14,96,132,18),Vector4(-31,65,136,16),
		Vector4(-22,25,128,9),Vector4(-8,-4,115,0)], black)
	_lock(form, [Vector4(-23,98,123,17),Vector4(-45,62,121,19),Vector4(-52,35,117,10),
		Vector4(-75,11,99,0)], HAIR)
	_lock(form, [Vector4(-61,77,104,19),Vector4(-83,42,100,21),Vector4(-86,10,83,12),
		Vector4(-78,-18,84,0)], satin)
	_lock(form, [Vector4(23,85,101,17),Vector4(42,128,113,20),Vector4(73,139,84,24),
		Vector4(114,112,45,13),Vector4(133,91,27,0)], black)
	_lock(form, [Vector4(25,76,107,12),Vector4(45,107,124,19),Vector4(74,94,115,21),
		Vector4(106,58,85,16),Vector4(132,45,41,0)], satin)
	_lock(form, [Vector4(29,77,101,14),Vector4(54,85,119,14),Vector4(66,57,119,13),
		Vector4(62,30,111,7),Vector4(48,15,105,0)], HAIR)
	_lock(form, [Vector4(65,84,111,18),Vector4(89,63,96,20),Vector4(92,33,82,14),
		Vector4(82,1,82,0)], black)
	# Keep square steps along the silhouette, with the long swept locks
	# passing in front of them. These blocks travel with the head joint.
	form.block(Vector3(-24,166,23), Vector3(72,37,115), HAIR, 4.)
	form.block(Vector3(-64,151,22), Vector3(50,36,104), satin, 8.)
	form.block(Vector3(43,145,39), Vector3(40,33,78), black, -6.)
	form.block(Vector3(76,132,50), Vector3(39,37,71), HAIR, -10.)
	form.block(Vector3(-97,124,47), Vector3(36,50,71), HAIR, 13.)
	form.block(Vector3(-34,65,122), Vector3(17,38,24), HAIR, -16.)
	form.block(Vector3(-30,39,123), Vector3(11,26,17), HAIR, 12.)
	form.block(Vector3(65,68,108), Vector3(20,35,28), black, 14.)
	for s: float in SIDES:
		var axis := Vector3(s, .0, .32)
		form.block(Vector3(111*s,98,23), Vector3(34,42,90), HAIR, -s*7.)
		form.block(Vector3(122*s,62,22), Vector3(29,44,96), black)
		form.block(Vector3(114*s,33,40), Vector3(25,36,72), HAIR)
		form.block(Vector3(102*s,7,40), Vector3(17,29,28), black)
		form.block(Vector3(104*s,-24,-48), Vector3(21,58,48), black)
		_lock(form, [Vector4(81*s,105,67,21),Vector4(110*s,64,58,27),Vector4(106*s,28,49,25),
			Vector4(101*s,3,40,14),Vector4(97*s,-34,38,0)], HAIR, axis)
		_lock(form, [Vector4(72*s,145,42,12),Vector4(112*s,106,51,27),Vector4(127*s,61,36,22),
			Vector4(122*s,26,15,10),Vector4(127*s,-9,5,0)], satin, axis)
		_lock(form, [Vector4(72*s,141,32,25),Vector4(108*s,109,0,34),Vector4(119*s,66,-58,31),
			Vector4(106*s,45,-106,16),Vector4(88*s,22,-131,0)], HAIR, axis)
		_lock(form, [Vector4(98*s,62,28,26),Vector4(119*s,35,-15,23),Vector4(119*s,-2,-45,19),
			Vector4(113*s,-44,-56,8),Vector4(120*s,-56,-75,0)], black, axis)
		_lock(form, [Vector4(100*s,22,-42,26),Vector4(112*s,-12,-64,22),
			Vector4(102*s,-52,-65,16),Vector4(85*s,-93,-71,0)], HAIR, axis)
		_lock(form, [Vector4(87*s,14,-76,28),Vector4(98*s,-19,-89,21),Vector4(85*s,-56,-100,13),
			Vector4(64*s,-83,-102,0)], satin, axis)


# Square-cut limbs deliberately use the same materials and edge wear as
# the apartment props. Trousers overlap the coat hem at the waist.
static func _limbs(body: Palette) -> void:
	for s: float in SIDES:
		var x := .104*s
		body.b(x, .649, -.006, .17, .481, .185, "303744", Palette.PLAID)
		body.b(x, .323, -.009, .155, .409, .165, "282f3e", Palette.PLAID)
		body.b(x, .47, .074, .152, .059, .022, "333941", Palette.PLAID, -s*4.)
		body.b(x, .134, 0., .165, .041, .178, "252633")
		body.b(x, .021, .043, .166, .042, .283, "171a21")
		body.b(x, .072, .024, .158, .089, .235, "392f2b")
		body.b(x, .066, .146, .152, .051, .069, "41362f")
		for k: int in 3:
			body.b(x, .118, .097-.022*k, .097, .008, .007, "a79f86", 0, 0., -5. + k*4.)
		body.b(.246*s,1.167,.012,.14,.326,.161,"254b57",Palette.PLAID, 11.*s,0.,-4.)
		body.b(.239*s,1.269,.0,.152,.119,.184,"305764",Palette.PLAID, -7.*s)
		body.b(.275*s,1.025,.033,.147,.071,.166,"25434c",Palette.PLAID, 8.*s)
	body.post(Vector3(.281,1.055,.018),Vector3(.272,.797,.107),.128,"214755",Palette.PLAID)
	body.b(.273,.792,.108,.134,.066,.132,"19353d",Palette.PLAID,0.,0.,-16.)
	body.b(.271,.755,.12,.104,.027,.106,"d6d1b7",0,0.,0.,-16.)
	body.b(.269,.707,.134,.085,.105,.082,"d49170",Palette.SKIN,0.,0.,-16.)
	for k: int in 4:
		body.b(.244+.017*k,.656+.006*abs(k-1),.146,.016,.076,.055,"e0a37b",Palette.SKIN,0.,0.,-12.)
	body.b(.222,.701,.172,.024,.075,.032,"e9ad85",Palette.SKIN,-14.,0.,-22.)


static func _forearm(body: Palette) -> void:
	body.post(Vector3(-.276,1.01,.013),Vector3(-.218,1.055,.262),.125,"244551",Palette.PLAID)
	body.b(-.22,1.049,.25,.136,.126,.058,"19353d",Palette.PLAID,0.,13.,-11.)
	body.b(-.212,1.054,.284,.117,.112,.022,"dad4c0",0,0.,13.,-11.)
	# Knuckles wrap around the socket, leaving room for a thermos handle.
	body.b(-.217,1.059,.324,.069,.099,.066,"d2916a",Palette.SKIN)
	for k: int in 4:
		var y := 1.093-.022*k
		body.b(-.196,y,.375,.087,.021,.032,"e4a17c",Palette.SKIN,2.-k*2.)
		body.b(-.15,y,.357,.026,.021,.044,"e8aa82",Palette.SKIN,0.,-14.)
	body.b(-.16,1.102,.334,.062,.037,.048,"efb188",Palette.SKIN,-17.)
	body.b(-.146,1.111,.359,.026,.016,.005,"f0c3a8",Palette.SKIN,-17.)


static func _cut(form: Form, rows: Array, color: Color) -> void:
	var last := []
	for row: Array in rows:
		var y: float = row[0]
		var w: float = row[1]
		var f: float = row[2]
		var b: float = row[3]
		var edge := minf(w*.23, (f-b)*.23)
		var ring := [Vector3(-w+edge,y,f),Vector3(w-edge,y,f),Vector3(w,y,f-edge),
			Vector3(w,y,b+edge),Vector3(w-edge,y,b),Vector3(-w+edge,y,b),
			Vector3(-w,y,b+edge),Vector3(-w,y,f-edge)]
		if last.is_empty():
			form.panel(ring, color.darkened(.22), Vector3.DOWN)
		else:
			for i: int in 8:
				var k := (i+1) % 8
				var outward := Vector3(sin(i*PI*.25),.0,cos(i*PI*.25))
				form.panel([last[i], ring[i], ring[k], last[k]], color, outward)
		last = ring
	form.panel(last, color, Vector3.UP)


static func _jacket(form: Form) -> void:
	_cut(form, [[825,191,99,-118],[948,194,104,-124],[1120,207,110,-132],
		[1273,241,107,-129],[1335,216,82,-110],[1385,98,46,-96]], COAT)
	_cut(form, [[808,194,108,-118],[839,196,110,-120]], Color("162e37"))
	_cut(form, [[1308,80,95,-75],[1390,70,80,-76],[1510,74,51,-73]], Color("be805f"))
	# Open ivory shirt, bare V, double collar and contrasting topstitch.
	form.panel([Vector3(-47,823,114),Vector3(47,823,114),Vector3(79,1256,128),
		Vector3(-79,1256,128)], IVORY)
	form.panel([Vector3(-79,1256,128),Vector3(79,1256,128),Vector3(87,1330,117),
		Vector3(-87,1330,117)], IVORY)
	form.panel([Vector3(-65,1330,122),Vector3(0,1242,131),Vector3(65,1330,122)], Color("d99a73"))
	form.panel([Vector3(-65,1330,122),Vector3(65,1330,122),Vector3(65,1405,74),
		Vector3(-65,1405,74)], Color("cf8f6a"))
	form.panel([Vector3(-8,824,115),Vector3(9,824,115),Vector3(10,1242,129),
		Vector3(-3,1224,129)], Color("dad0ba"))
	for s: float in SIDES:
		var mirror := Vector3(s,1.,1.)
		# Broad square shoulder steps echo the surrounding furniture and sleeves.
		form.block(Vector3(160*s,1331,-3),Vector3(108,61,183),COAT)
		form.block(Vector3(218*s,1309,0),Vector3(86,73,194),Color("284c51"))
		form.block(Vector3(260*s,1284,6),Vector3(76,77,190),Color("24494c"))
		form.block(Vector3(198*s,1325,97),Vector3(82,12,13),Color("376065"),-s*6.)
		form.block(Vector3(250*s,1311,99),Vector3(46,11,13),Color("34585b"),-s*6.)
		var lower := Vector3(43*s,817,118)
		var mid := Vector3(75*s,1226,135)
		var upper := Vector3(98*s,1347,120)
		form.panel([lower, mid, upper, Vector3(132*s,1344,110), Vector3(143*s,1234,124),
			Vector3(106*s,824,113)], COAT)
		form.panel([lower, mid, mid+Vector3(6*s,0,1), lower+Vector3(6*s,0,1)], Color("102a31"))
		form.panel([Vector3(79*s,1412,63),Vector3(34*s,1324,149),Vector3(70*s,1270,153),
			Vector3(87*s,1358,120)], IVORY.lightened(.04))
		form.block(Vector3(70*s,1357,113),Vector3(35,65,22),IVORY, -s*20.)
		form.panel([Vector3(34*s,1324,148),Vector3(0.,1242,132),
			Vector3(74*s,1270,137)], Color("c2ad91"))
		form.panel([Vector3(90,1420,43)*mirror,Vector3(78,1310,153)*mirror,
			Vector3(99,1280,155)*mirror,Vector3(172,1250,148)*mirror,
			Vector3(147,1362,114)*mirror], Color("31555a"))
		form.panel([Vector3(99*s,1280,155),Vector3(172*s,1250,149),Vector3(169*s,1243,144),
			Vector3(100*s,1273,146)], Color("10252a"))
		form.block(Vector3(141*s,1270,148),Vector3(74,18,12),Color("2d5356"),-s*14.)
		form.block(Vector3(95*s,1313,142),Vector3(32,56,19),Color("30575a"),s*12.)
		form.block(Vector3(63*s,1069,127),Vector3(14,302,11),Color("254a51"),-s*4.)
		form.block(Vector3(49*s,875,119),Vector3(13,109,10),Color("264a52"))
		form.block(Vector3(131*s,1061,118),Vector3(111,91,16),Color("1e4146"))
		form.block(Vector3(131*s,1109,126),Vector3(116,28,19),Color("2b5054"))
		form.block(Vector3(133*s,1099,138),Vector3(15,15,8),Color("698280"))
		for j: int in 6:
			form.block(Vector3((89+16*j)*s,1119,137),Vector3(8,3,2),Color("527373"))
		for j: int in 2:
			var y: float = 1120.-j*11.
			form.panel([Vector3(83*s,y,132),Vector3(179*s,y+7,124),
				Vector3(179*s,y+1,124),Vector3(83*s,y-6,132)], Color("356066") if j == 0 else Color("142e32"))
	for y: float in [1183.,1089.,995.,901.]:
		_button(form, Vector3(3., y, 130.+(y-1183.)*.033), 9., Color("ccba96"))
	_button(form, Vector3(-95,1200,138), 20., Color("f5e5bd"))
	for y: float in [1199.,1202.]:
		form.panel([Vector3(-76,y,143),Vector3(-55,y-2,143),Vector3(-55,y-3,143),
			Vector3(-76,y-1,143)], Color("fff8e6"))


static func _button(form: Form, at: Vector3, radius: float, tone: Color) -> void:
	var rim := []
	for i: int in 12:
		var t := i * TAU / 12.
		rim.append(at + Vector3(cos(t),sin(t),.0)*radius)
	form.panel(rim, tone)
	for i: int in 12:
		var a: Vector3 = rim[i]
		var b: Vector3 = rim[(i+1)%12]
		form.panel([a,b,b.lerp(at,.23)+FRONT*2.,a.lerp(at,.23)+FRONT*2.], tone.darkened(.14))
	for s: float in SIDES:
		for v: float in SIDES:
			var p := at + Vector3(s*.245,v*.245,.1)*radius
			var h := Vector3.RIGHT * radius*.123
			var k := Vector3.UP * radius*.123
			form.panel([p-h-k,p+h-k,p+h+k,p-h+k], Color("6c4e31"))
		var d := Vector3(s*.245,.245,0.)*radius
		var e := Vector3(.056,-s*.056,0.)*radius
		var c := at + FRONT*3.
		form.panel([c-d-e,c-d+e,c+d+e,c+d-e],Color("fff9ef"))
