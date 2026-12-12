extends Node3D
## Presentation only. Root origin is ground contact, +Z faces the southern approach.

const Blocks := preload("res://village/actors/blocks.gd")
const SEGMENTS := 32
const RADIUS := 1.07
const HALF_WIDTH := 0.75
const STRAP_THICKNESS := 0.026


static func coil() -> Node3D:
	var visual := Node3D.new()
	visual.name = "Coil"
	var roll := Node3D.new()
	roll.name = "VisualRoot"
	roll.position.y = RADIUS + STRAP_THICKNESS
	roll.rotation.y = deg_to_rad(-32.0)
	visual.add_child(roll)
	var steel := Blocks.new()
	# Unlike a capped cylinder, the roll has a dark passage right through it.
	_shell(steel, -HALF_WIDTH, HALF_WIDTH, RADIUS, Color("a9bccb"))
	_shell(steel, HALF_WIDTH, -HALF_WIDTH, 0.34, Color("405168"))
	for sign_x: int in [-1, 1]:
		var edge: float = HALF_WIDTH * sign_x
		var lip: float = edge + sign_x * 0.012
		_rim(steel, edge, 0.34, 0.39, Color("364961"))
		_rim(steel, lip, 0.39, 0.43, Color("eaf1f5"))
		for ring: int in range(8):
			var inside: float = 0.43 + ring * 0.074
			_rim(steel, edge, inside, inside + 0.020, Color("5b7182"))
			_rim(steel, edge, inside + 0.020, inside + 0.074,
					Color("c5d1d7") if ring % 2 else Color("a1b4c5"))
		_rim(steel, lip, 1.022, RADIUS, Color("e1edf0"))
		# Two raised steel bands with golden catches.
		var offset: float = 0.52 * sign_x
		_shell(steel, offset - 0.065, offset + 0.065, RADIUS + 0.014, Color("2b3847"))
		_shell(steel, offset - 0.038, offset + 0.038, RADIUS + STRAP_THICKNESS, Color("e28e27"))
		steel.block(offset, 0.0, RADIUS + 0.042, 0.18, 0.25, 0.07, Color("443f40"))
		steel.block(offset, 0.0, RADIUS + 0.085, 0.134, 0.135, 0.035, Color("ffc44a"))
		steel.block(offset, 0.0, RADIUS + 0.109, 0.051, 0.051, 0.025, Color("544542"))
	steel.build(roll, "RolledSheet", true)
	return visual


static func _polar(x: float, radius: float, segment: int) -> Vector3:
	var angle: float = TAU * segment / SEGMENTS
	return Vector3(x, radius * cos(angle), radius * sin(angle))


static func _shell(mesh: Blocks, x0: float, x1: float, r: float, tint: Color) -> void:
	for i: int in range(SEGMENTS):
		var glint: float = pow(absf(cos((i - 3.0) * TAU / SEGMENTS)), 14.0)
		var shade: Color = tint.lerp(Color.WHITE, glint * 0.36)
		mesh.quad(_polar(x0, r, i), _polar(x0, r, i + 1),
				_polar(x1, r, i + 1), _polar(x1, r, i), shade)


static func _rim(mesh: Blocks, x: float, inner: float, outer: float, tint: Color) -> void:
	for i: int in range(SEGMENTS):
		var start: int = i if x > 0 else i + 1
		var end: int = i + 1 if x > 0 else i
		mesh.quad(_polar(x, inner, start), _polar(x, outer, start),
				_polar(x, outer, end), _polar(x, inner, end), tint)


static func bin() -> Node3D:
	var visual := Node3D.new()
	visual.name = "GreenBin"
	var plastic := Blocks.new()
	const DARK := Color("115549")
	const GREEN := Color("188366")
	const LIGHT := Color("38b576")
	const IVORY := Color("fff2ce")
	plastic.block(0, 0.16, 0, 0.59, 0.22, 0.52, DARK)
	plastic.block(0, 0.42, 0, 0.64, 0.51, 0.56, GREEN)
	plastic.block(0, 0.75, 0, 0.68, 0.29, 0.60, GREEN)
	for side: int in [-1, 1]:
		plastic.block(0.31 * side, 0.11, -0.18, 0.10, 0.22, 0.20, Color("333642"))
		plastic.block(0.368 * side, 0.11, -0.18, 0.025, 0.11, 0.11, Color("817f70"))
		plastic.block(0.27 * side, 0.47, 0.30, 0.045, 0.69, 0.035, LIGHT)
		plastic.block(0.35 * side, 0.72, 0, 0.07, 0.085, 0.41, DARK)
		plastic.block(0.35 * side, 0.79, 0, 0.085, 0.068, 0.44, LIGHT)
		plastic.block(0.26 * side, 0.94, -0.342, 0.11, 0.11, 0.06, DARK)
	plastic.block(0, 0.885, 0, 0.77, 0.07, 0.68, Color("0e483b"))
	plastic.block(0, 0.95, 0, 0.80, 0.073, 0.72, LIGHT)
	plastic.block(0, 0.993, -0.01, 0.68, 0.045, 0.55, GREEN)
	plastic.block(0, 0.956, 0.36, 0.26, 0.05, 0.085, Color("b5e180"))
	plastic.block(0, 0.085, 0.285, 0.28, 0.055, 0.108, Color("343e46"))
	# Stencilled sprout set in a cream enamel plate.
	plastic.block(0, 0.57, 0.317, 0.36, 0.35, 0.015, DARK)
	plastic.block(0, 0.58, 0.328, 0.328, 0.314, 0.012, IVORY)
	plastic.block(0, 0.551, 0.338, 0.033, 0.125, 0.008, GREEN)
	plastic.block(0, 0.496, 0.338, 0.168, 0.029, 0.008, GREEN)
	for side: int in [-1, 1]:
		plastic.block(side * 0.054, 0.602, 0.338, 0.082, 0.064, 0.008, GREEN)
		plastic.block(side * 0.086, 0.646, 0.338, 0.074, 0.044, 0.008, LIGHT)
	plastic.build(visual, "VisualRoot")
	return visual
