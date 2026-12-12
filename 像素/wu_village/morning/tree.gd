extends Node3D
## Interaction belongs to the cloth bag, visually owned by the street.
@export var pouch: Node3D
var claimed := false

func restore(taken: bool) -> void:
	claimed = taken
	if pouch:
		pouch.get_parent().set_claimed(taken)

func target() -> Vector3:
	return pouch.global_position if pouch else global_position + Vector3(0,1.35,1.15)
