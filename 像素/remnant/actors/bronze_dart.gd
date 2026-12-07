extends Node3D

const Voxel := preload("res://remnant/actors/voxel.gd")

var direction := Vector3.FORWARD
var target: CharacterBody3D
var lifetime := 2.3


func _ready() -> void:
	look_at(global_position + direction)
	Voxel.box(self, Vector3.ZERO, Vector3(0.11, 0.11, 0.72), Color("#ff9663"), true)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(target) or not target.get("control_enabled"):
		return
	var end := global_position + direction * 8.6 * delta
	var query := PhysicsRayQueryParameters3D.create(global_position, end, 1 | 2)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		if hit.collider == target:
			target.call("take_hit", 10)
		queue_free()
		return
	global_position = end
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
