extends MeshInstance3D

const Finish = preload("res://wu_village/art_review/materials/street_finish.gd")
const STEP := 0.28
const ORIGIN := Vector2(-1.0, -29.0)
const GRID := Vector2i(86, 109)
const SOIL_Y := 0.033
const DUST_DARK := Color("#948780")
const DUST_LIGHT := Color("#beb1a4")
const VERGE := Color("#97836b")
const TURF := Color("#827e5b")


func _ready() -> void:
	if not mesh:
		mesh = build_soil_mesh()
	var soil := StandardMaterial3D.new()
	soil.vertex_color_use_as_albedo = true
	soil.roughness = 0.98
	Finish.weather(soil, 0.38)
	material_override = soil
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func build_soil_mesh() -> ArrayMesh:
	var weathering := FastNoiseLite.new()
	weathering.seed = 2158
	weathering.frequency = 1.0
	var positions := PackedVector3Array()
	var distances := PackedFloat32Array()
	var colours := PackedColorArray()
	var shoulder_points := PackedVector3Array()
	var shoulder_distances := PackedFloat32Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 31468
	for iz in GRID.y:
		for ix in GRID.x:
			var p := ORIGIN + Vector2(ix, iz) * STEP
			p += Vector2(rng.randf_range(-0.075, 0.075), rng.randf_range(-0.075, 0.075))
			var roughness := weathering.get_noise_2d(p.x * 0.63, p.y * 0.63)
			var margin := _yard_margin(p) + 0.48 * roughness
			positions.append(Vector3(p.x, SOIL_Y + roughness * 0.002, p.y))
			distances.append(margin)
			colours.append(_sediment(p, margin, weathering).srgb_to_linear().lightened(0.025))
			# A thin scatter crosses the straight, raised edges of the authored road modules.
			# Its two irregular contours sit clear of both the lane and the yard below.
			var edge := _road_tile_margin(p)
			var wiggle := 0.34 * roughness + 0.14 * sin(p.x * 1.46 + p.y * 0.93)
			shoulder_points.append(Vector3(p.x, 0.081 + roughness * 0.002, p.y))
			shoulder_distances.append(minf(margin, minf(0.42 + wiggle - edge, 0.34 + edge)))

	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in GRID.y - 1:
		for ix in GRID.x - 1:
			var a := iz * GRID.x + ix
			var b := a + 1
			var c := a + GRID.x
			var d := c + 1
			if maxf(maxf(distances[a], distances[b]), maxf(distances[c], distances[d])) < 0:
				continue
			_ground_triangle(surface, PackedInt32Array([a, b, c]), positions, colours, distances)
			_ground_triangle(surface, PackedInt32Array([b, d, c]), positions, colours, distances)
			if maxf(maxf(shoulder_distances[a], shoulder_distances[b]), maxf(shoulder_distances[c], shoulder_distances[d])) >= 0.0:
				_ground_triangle(surface, PackedInt32Array([a, b, c]), shoulder_points, colours, shoulder_distances)
				_ground_triangle(surface, PackedInt32Array([b, d, c]), shoulder_points, colours, shoulder_distances)
	_rim_details(surface, rng)
	surface.index()
	return surface.commit()


func _yard_margin(p: Vector2) -> float:
	# Joined, rounded tracks follow the shop's skewed facade, the tree square and the north passage.
	var frontage := _track(p, Vector2(1.8, -5.3), Vector2(14.4, -5.1), 3.55, 4.70)
	var board := _track(p, Vector2(14.4, -5.1), Vector2(17.2, -5.8), 4.70, 3.65)
	var counter := _track(p, Vector2(4.5, -5.9), Vector2(10.1, -11.8), 2.15, 2.48)
	var north := _track(p, Vector2(14.2, -7.2), Vector2(13.8, -24.0), 3.65, 3.28)
	return maxf(maxf(frontage, board), maxf(counter, north))


func _track(p: Vector2, start: Vector2, end: Vector2, start_radius: float, end_radius: float) -> float:
	var axis := end - start
	var t := clampf((p - start).dot(axis) / axis.length_squared(), 0.0, 1.0)
	return lerpf(start_radius, end_radius, t) - p.distance_to(start + axis * t)


func _road_tile_margin(p: Vector2) -> float:
	var frontage := Vector2(8.0, 2.7) - (p - Vector2(9.4, -5.1)).abs()
	var north := Vector2(2.7, 8.0) - (p - Vector2(13.95, -15.9)).abs()
	return maxf(minf(frontage.x, frontage.y), minf(north.x, north.y))


func _sediment(p: Vector2, margin: float, noise: FastNoiseLite) -> Color:
	var clay := noise.get_noise_2d(p.x * 0.8, p.y * 0.8)
	var fleck := noise.get_noise_2d(p.x * 3.2, p.y * 3.2)
	var dust := DUST_DARK.lerp(DUST_LIGHT, clampf(0.52 + clay * 0.68 + fleck * 0.31, 0, 1))
	# Pick up the warmer aggregate on either shoulder of the rotated frontage modules.
	var flank := absf(absf(p.y + 5.1) - 2.7)
	var shoulder := (1.0 - smoothstep(0.03, 0.78, flank)) * (1.0 - smoothstep(0.1, 1.1, p.x - 17.4))
	dust = dust.lerp(VERGE, shoulder * 0.18)
	var edge := smoothstep(0.0, 1.35, margin + clay * 0.34)
	var transition := TURF.lerp(VERGE, clampf(0.35 + fleck * 0.7, 0, 1))
	return transition.lerp(dust, edge)


func _ground_triangle(st: SurfaceTool, ids: PackedInt32Array, points: PackedVector3Array,
		colours: PackedColorArray, distances: PackedFloat32Array) -> void:
	# Clip triangles crossing the verge at the true contour instead of exposing the tile grid.
	var polygon := PackedVector3Array()
	var paint := PackedColorArray()
	for side in 3:
		var a := ids[side]
		var b := ids[(side + 1) % 3]
		if distances[a] >= 0.0:
			polygon.append(points[a])
			paint.append(colours[a])
		if (distances[a] >= 0.0) != (distances[b] >= 0.0):
			var at := distances[a] / (distances[a] - distances[b])
			polygon.append(points[a].lerp(points[b], at))
			paint.append(colours[a].lerp(colours[b], at))
	for i in range(1, polygon.size() - 1):
		for vertex: int in [0, i, i + 1]:
			st.set_normal(Vector3.UP)
			st.set_color(paint[vertex])
			st.add_vertex(polygon[vertex])


func _rim_details(st: SurfaceTool, rng: RandomNumberGenerator) -> void:
	for sample in 1050:
		var p := Vector2(rng.randf_range(-0.8, 21.7), rng.randf_range(-27.2, 0.3))
		var margin := _yard_margin(p)
		if margin < -0.30 or margin > 1.48:
			continue
		var base_y := SOIL_Y + 0.006 if margin >= 0.05 else 0.006
		var centre := Vector3(p.x, base_y, p.y)
		var size := rng.randf_range(0.03, 0.089)
		var color := Color("#aa9a83").lerp(Color("#7f715d"), rng.randf())
		var dx := Vector3(size, 0, size * 0.18)
		var dz := Vector3(-size * 0.12, 0, size * 0.56)
		for v: Vector3 in [centre - dx, centre + dx, centre + dz, centre - dx, centre - dz, centre + dx]:
			st.set_color(color)
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
		if sample % 4 == 0 and margin < 0.72:
			for blade in 4:
				var shift := Vector3(rng.randf_range(-0.063, 0.063), 0, rng.randf_range(-0.063, 0.063))
				var foot := centre + shift
				var tip := foot + shift * 0.45 + Vector3.UP * rng.randf_range(0.08, 0.17)
				var tint := Color("#8b8b55").lerp(Color("#a69a64"), rng.randf())
				for v: Vector3 in [foot - dx * 0.25, tip, foot + dx * 0.25, foot + dx * 0.25, tip, foot - dx * 0.25]:
					st.set_color(tint)
					st.set_normal(Vector3.UP)
					st.add_vertex(v)
