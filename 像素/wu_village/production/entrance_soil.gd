@tool
extends MeshInstance3D

const DUST := Color("#a79d97")
const SHOULDER := Color("#998773")

## Loose soil washes over the southern end of the packed lane. Heights are
## relative to the lip of the last road tile. The rim sinks below the field.
func _ready() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const COLUMNS := 44
	const ROWS := 16
	for row in ROWS + 1:
		for column in COLUMNS + 1:
			var x := lerpf(-3.35, 3.35, float(column) / COLUMNS)
			var z := lerpf(-1.75, 0.88, float(row) / ROWS)
			var wear := 0.19 * sin(x * 1.95) + 0.12 * sin(x * 4.7 + 0.6)
			wear += 0.05 * sin(x * 9.6 - z * 4.8)
			var approach := smoothstep(-1.35 + wear, -0.10 + wear, z)
			var bank := 1.0 - smoothstep(2.81, 3.32, absf(x))
			var departure := 1.0 - smoothstep(0.23, 0.83, z)
			var y := lerpf(-0.045, 0.086, approach * bank * departure)
			var side := smoothstep(2.36, 2.63, absf(x))
			var packed := DUST.lerp(SHOULDER, side).srgb_to_linear()
			# Match the lane where it first meets the wash. The remainder uses
			# the very same mineral surface as the field underneath.
			var exposure := smoothstep(-0.55 + wear, 0.57 + wear, z)
			packed.a = maxf(exposure, smoothstep(2.54, 2.78, absf(x)))
			surface.set_normal(Vector3.UP)
			surface.set_color(packed)
			surface.add_vertex(Vector3(x, y, z))
	for row in ROWS:
		for column in COLUMNS:
			var index := row * (COLUMNS + 1) + column
			for corner: int in [index, index + 1, index + COLUMNS + 1,
					index + 1, index + COLUMNS + 2, index + COLUMNS + 1]:
				surface.add_index(corner)
	mesh = surface.commit()
