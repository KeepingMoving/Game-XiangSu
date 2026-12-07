extends Node3D

const Voxel := preload("res://remnant/actors/voxel.gd")
var lifetime := 10.0
var pulse_left := 0.0

func _ready() -> void:
	for i in 11:
		var pos := Vector3((i-5)*0.32,0.28,0)
		Voxel.box(self,pos,Vector3(0.36,0.45+(i%3)*0.19,0.27),Color("#ea8446"),true)

func _physics_process(dt: float) -> void:
	lifetime -= dt
	if lifetime <= 0:
		queue_free()
		return
	pulse_left -= dt
	if pulse_left > 0: return
	pulse_left = 0.7
	for enemy in get_tree().get_nodes_in_group("remnant_enemies"):
		if enemy.is_queued_for_deletion(): continue
		var local := to_local(enemy.global_position)
		if absf(local.x) <= 2.1 and absf(local.z) <= 0.72 and absf(local.y) <= 1.8:
			enemy.receive_strike(16,enemy.aim_point(),"relic")
