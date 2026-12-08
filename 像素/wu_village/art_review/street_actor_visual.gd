extends RefCounted

const TOURIST := preload("res://wu_village/art_review/models/char_tourist.glb")
const DAHUANG := preload("res://wu_village/art_review/models/char_dahuang.glb")


## Rigid pivots use the original villager controller's left arm, left leg,
## right arm, right leg order. The three held meshes follow their own hand.
static func build_player(host: Node3D) -> Array[Node3D]:
	var scene := TOURIST.instantiate() as Node3D
	host.add_child(scene)
	var actor := scene.get_node("char_tourist") as Node3D
	var arm_left := actor.get_node("ArmLeft") as MeshInstance3D
	var arm_right := actor.get_node("ArmRight") as MeshInstance3D
	var cane := arm_right.get_node("CaneSocket") as MeshInstance3D
	var water := arm_left.get_node("WaterBottle") as MeshInstance3D
	var energy := arm_left.get_node("EnergyCan") as MeshInstance3D
	cane.hide()
	water.hide()
	energy.hide()
	return [arm_left, actor.get_node("LegLeft"), arm_right, actor.get_node("LegRight"), cane, water, energy]


## Both pivots retain gameplay's feed, gaze and tail motion.
static func build_dog(host: Node3D) -> Array[Node3D]:
	var scene := DAHUANG.instantiate() as Node3D
	host.add_child(scene)
	var actor := scene.get_node("char_dahuang") as Node3D
	return [actor.get_node("Head"), actor.get_node("Tail")]
