extends Node3D

const Avatar = preload("res://village/actors/avatar.gd")
const Props = preload("res://village/actors/props.gd")
const Focus = preload("res://village/player/focus.gd")
const COIL_ID := "quest_prop_steel_coil"
const MAT := Vector3(8, 0, -6)
var elder := Avatar.new()
var coil: Node3D
var bin: Node3D
var machine := Node3D.new()
var targets: Dictionary

func _ready() -> void:
	add_child(elder)
	elder.setup(true)
	elder.position = Vector3(10, 0, -6)
	elder.rotation.y = PI
	coil = Props.coil()
	add_child(coil)
	coil.position = Vector3(14, 0, -10)
	bin = Props.bin()
	add_child(bin)
	bin.position = Vector3(24, 0, 26)
	add_child(machine)
	machine.position = Vector3(0, 0, 5)
	_solid(elder, Vector3(0.62, 1.8, 0.56), 8)
	_solid(machine, Vector3(1.4, 2.05, 0.9), 32)
	_solid(bin, Vector3(0.8, 1.0, 0.7), 32)
	_solid(coil, Vector3(1.65, 2.15, 1.85), 32)
	targets = {"elder":elder, "machine":machine, COIL_ID:coil, "bin":bin}

func _solid(parent: Node3D, size: Vector3, layer: int) -> void:
	var solid := StaticBody3D.new()
	solid.name = "Solid"
	solid.collision_layer = layer
	solid.collision_mask = 0
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	collider.name = "Collider"
	collider.shape = box
	solid.add_child(collider)
	parent.add_child(solid)
	collider.position.y = size.y * 0.5

func sync(step: String, player: CharacterBody3D) -> void:
	var carried := step == "place"
	coil.visible = not carried
	var solid: StaticBody3D = coil.get_node("Solid")
	player.body.set_bag(carried)
	if step == "turn_in" or step == "complete":
		# Keep the rotated coil (1.33 m deep on each side) clear of a player anywhere on the mat.
		var capsule: CapsuleShape3D = player.get_node("Collider").shape
		var clearance: float = player.tuning.mat_radius + capsule.radius + 1.35
		coil.position = MAT + Vector3.FORWARD * clearance
		# A physics tick may still see the old position until the transform is flushed.
		solid.force_update_transform()
	solid.collision_layer = 0 if carried else 32
	if step == "turn_in":
		elder.celebrate()

func goal(step: String) -> Node3D:
	match step:
		"draw": return machine
		"pack": return coil
		"complete": return bin
	return elder

func on_mat(player: Node3D, radius: float) -> bool:
	return player.position.distance_to(MAT) <= radius

func witness(player: Node3D, config: Dictionary) -> bool:
	var diff := player.global_position - elder.global_position
	var dot := -elder.global_basis.z.dot(diff.normalized())
	var eye := elder.global_position + Vector3.UP * 1.5
	var clear := Focus.unobstructed(get_world_3d(), eye, player.global_position + Vector3.UP,
			elder.get_node("Solid").get_rid())
	return preload("res://village/square/witness.gd").sees(diff.length(), dot, clear, config)
