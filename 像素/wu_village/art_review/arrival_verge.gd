extends Node3D

const Batch = preload("res://wu_village/world/voxel_batch.gd")
const LEAVES := [Color("#6d784c"), Color("#879157"), Color("#68734d"), Color("#92965e")]
const STONES := [Color("#887a6a"), Color("#a2927c"), Color("#a89c85"), Color("#978873")]


func _ready() -> void:
	var geometry := Batch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 8941
	# Two garden beds beside the existing road. Leave the crossroad and the gap between them open.
	for bed_z: float in [0.0, -3.1]:
		var length := 2.1
		var center := Vector3(-0.66, 0.033, bed_z)
		geometry.box(center, Vector3(1.12, 0.075, length), Color("#8d7a61"))
		for side: float in [-1.0, 1.0]:
			var post := center + Vector3(0.53, 0.24, side * (length * 0.5 - 0.13))
			geometry.box(post, Vector3(0.065, 0.52, 0.067), Color("#8b7457"))
			geometry.box(post + Vector3(0.0, 0.07, 0.0), Vector3(0.071, 0.055, 0.081), Color("#786957"))
		geometry.box(center + Vector3(0.53, 0.30, 0.0), Vector3(0.046, 0.047, length), Color("#a78f69"))
		for plant in 16:
			var stem := center + Vector3(rng.randf_range(-0.44, 0.36), 0.07, rng.randf_range(-0.88, 0.88))
			for leaf in 5:
				var heading := TAU * leaf / 5.0 + rng.randf_range(-0.3, 0.3)
				var height := rng.randf_range(0.14, 0.30)
				var tilt := Basis(Vector3.UP, heading) * Basis(Vector3.FORWARD, 0.39)
				var offset := tilt * Vector3.UP * (height * 0.45)
				geometry.box(stem + offset, Vector3(0.065, height, 0.10), LEAVES[rng.randi_range(0, 3)], tilt)
		for stone in 12:
			var z := bed_z - 0.94 + 0.17 * stone
			var size := rng.randf_range(0.10, 0.18)
			geometry.box(Vector3(0.17 + rng.randf_range(-0.045, 0.045), 0.036, z),
				Vector3(size, size * 0.55, size * 0.88), STONES[rng.randi_range(0, 3)])
	geometry.attach(self, Batch.palette_material()).name = "BambooSupportsAndGreens"
