extends RefCounted
## One set of packed normal, pigment and wear maps shared by room, hall and props.
const MAPS := {
	"wash_map":preload("res://room404/assets/materials/lime.png"),
	"chip_map":preload("res://room404/assets/materials/stone.png"),
	"board_map":preload("res://room404/assets/materials/timber.png"),
	"iron_map":preload("res://room404/assets/materials/metal.png"),
	"weave_map":preload("res://room404/assets/materials/cloth.png")
}

static func apply(mat:ShaderMaterial)->void:
	for key:String in MAPS:
		mat.set_shader_parameter(key,MAPS[key])
