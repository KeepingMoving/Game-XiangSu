extends Node3D
## Visuals only. The stage owns placement, facing (+Z in local space) and time.

const MODELS := {
	"G07": preload("models/g07.glb"),
	"G08": preload("models/g08.glb"),
	"G09": preload("models/g09.glb"),
	"G33": preload("models/g33.glb"),
	"N01": preload("models/n01.glb"),
	"N03": preload("models/n03.glb"),
	"N04": preload("models/n04.glb"),
	"N08": preload("models/n08.glb"),
	"N09": preload("models/n09.glb"),
	"N10": preload("models/n10.glb"),
}
const SHADOW := preload("../visitors/contact_shadow.tres")
const SPREAD := {
	"G07": Vector2(0.73, 0.57), "G08": Vector2(0.77, 0.76),
	"G09": Vector2(0.79, 0.61), "G33": Vector2(0.77, 0.73),
	"N01": Vector2(0.89, 0.83), "N03": Vector2(0.69, 1.13),
	"N04": Vector2(1.25, 1.03), "N08": Vector2(0.52, 0.49),
	"N09": Vector2(0.74, 0.61), "N10": Vector2(0.82, 0.66),
}

var _id: String
var _phase: float
var _body: Node3D
var _eyes: Node3D
var _parts: Dictionary[String, Node3D] = {}
var _rest: Dictionary[String, Vector3] = {}


static func make(parent: Node3D, id: String, at: Vector3) -> Node3D:
	if not MODELS.has(id):
		return null
	var actor = new()
	actor.name = id
	actor.set_meta("visitor_id", id)
	actor.position = at
	actor._build(id)
	parent.add_child(actor)
	return actor


func _build(id: String) -> void:
	_id = id
	_phase = float(id.hash() % 113) * 0.053
	var scene: PackedScene = MODELS[id]
	var model := scene.instantiate() as Node3D
	model.name = "Model"
	add_child(model)
	for part: Node3D in model.find_children("*", "Node3D", true, false):
		_parts[part.name] = part
		_rest[part.name] = part.position
	_body = _parts.Body
	_eyes = _parts.Eyes
	var shadow := MeshInstance3D.new()
	shadow.name = "ContactShadow"
	shadow.mesh = SHADOW
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var spread: Vector2 = SPREAD[id]
	shadow.scale = Vector3(spread.x, 1, spread.y)
	shadow.position.y = 0.012
	add_child(shadow)


func pose(seconds: float, action: String) -> void:
	var sitting := action == "sit"
	var working := action == "work"
	var react := action == "react"
	var walk := sin(seconds * 9.0 + _phase) if action == "walk" else 0.0
	var breath := sin(seconds * 2.75 + _phase)
	var wave := sin(seconds * (5.1 if working else 2.4) + _phase)
	var effort := 0.72 + wave * 0.28 if working else 0.0
	var surprise := 1.0 if react else 0.0
	var blink := fposmod(seconds + _phase, 3.71)
	_eyes.scale.y = 0.16 if blink < 0.14 else (1.28 if react else 1.0)
	var adult := _id == "G07" or _id == "G08"
	var height := 1.0 + breath * 0.011 + absf(walk) * 0.018 + surprise * 0.042
	if sitting and not adult:
		height -= 0.14
	_body.scale.y = height
	if adult:
		_human(sitting, walk, wave, effort, surprise)
		return
	if _id != "N04":
		_step("FootLeft", walk, sitting)
		_step("FootRight", -walk, sitting)
	match _id:
		"G09":
			_turn("Clapper", 0, 0, wave * (0.17 + 0.61 * effort + surprise * 0.56))
		"G33":
			_turn("EarLeft", 0.38 * effort, wave * 0.21, 0.17 + effort * 0.75 + wave * 0.085)
			_turn("EarRight", -0.24 * effort, -wave * 0.24, -0.14 - surprise * 0.5 + wave * 0.09)
			_turn("Tile", -0.21 * effort, 0, 0.08 * wave)
		"N01":
			_turn("Lid", -0.15 * effort - 0.09 * surprise, 0, 0)
			_turn("Valve", 0, 2.6 * effort + wave * 0.15, 0.19 * wave * effort)
		"N03":
			_step("BackLeft", -walk, sitting)
			_step("BackRight", walk, sitting)
			_turn("Slipper", 0, 0.14 * wave, wave * 0.08 + effort * 0.43)
			_turn("Tail", 0, 0, sin(seconds * 9.1) * (0.34 + effort * 0.49))
			_turn("EarLeft", 0, 0, -0.52 * effort - surprise * 0.41)
			_turn("EarRight", 0, 0, 0.36 * effort + surprise * 0.54)
		"N04":
			_turn("Tail", 0, 0, 0.19 * wave + effort * 0.46)
			_turn("Head", 0.14 if sitting else -0.12 * effort, walk * 0.16, wave * 0.095)
		"N08":
			_turn("Cap", 0, wave * 0.3, 0.051 * wave + 0.117 * effort - walk * 0.102)
		"N09":
			_turn("Kerchief", 0, wave * 0.11, 0.055 * wave + effort * 0.08)
			_parts.FootLeft.position.z += 0.08 * effort
		"N10":
			_turn("Sign", 0, 0, -0.22 + 0.035 * wave + effort * 0.45 + 0.17 * surprise)
			_parts.Sign.position = _rest.Sign + Vector3.UP * (0.107 * effort)
			_turn("SpoonLeft", 0, 0, wave * 0.13 + effort * 0.13)
			_turn("SpoonRight", 0, 0, -wave * 0.13 - effort * 0.13)


func _human(sitting: bool, walk: float, wave: float, effort: float, surprise: float) -> void:
	# Fold the hip then counter-rotate the calf so both shoe soles keep their plane.
	var bend := 1.47 if sitting else 0.29 * walk
	var thigh := -_rest.CalfLeft.y
	_body.position.y = -thigh * (1.0 - cos(bend)) * _body.scale.y
	_turn("ThighLeft", -bend, 0, 0)
	_turn("CalfLeft", bend, 0, 0)
	var right := -bend if sitting else bend
	_turn("ThighRight", right, 0, 0)
	_turn("CalfRight", -right, 0, 0)
	_turn("ArmLeft", walk * 0.43 - 0.07, 0, -0.08 - surprise * 0.61)
	var lift := 0.43 + effort * 1.03 + surprise * 0.63
	_turn("ArmRight", -lift - walk * 0.37, 0, 0.13 + 0.06 * wave)
	if _id == "G07":
		_turn("Bottle", lift + wave * 0.06, 0, 0.14 * effort)
		_turn("Twist", 0, effort * 2.2, 0)
	else:
		_turn("Ticket", lift, 0, wave * 0.13 + 0.25 * effort)


func _step(part: String, stride: float, sitting: bool) -> void:
	var offset := Vector3(0, maxf(stride, 0.0) * 0.036, stride * 0.061)
	if sitting:
		offset.z = 0.068
	_parts[part].position = _rest[part] + offset


func _turn(part: String, x: float, y: float, z: float) -> void:
	_parts[part].basis = Basis.from_euler(Vector3(x, y, z))
