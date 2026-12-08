extends Node3D

const Batch = preload("res://wu_village/world/voxel_batch.gd")
const BROADCAST = preload("res://wu_village/art_review/models/env_broadcast.glb")
const BRICKS := [Color("#956752"), Color("#9e735a"), Color("#97614c"), Color("#b08365")]
const CROP_LEAVES := [Color("#768849"), Color("#8e9b50"), Color("#9f9e4d"), Color("#677e48")]

@export var pole_at := Vector3(10.95, 0, -17.1)
@export var far_pole_at := Vector3(16.95, 0, -27.6)
@export var bench_at := Vector3(16.12, 0, -8.80)
@export var west_garden_at := Vector3(9.25, 0, -17.2)
@export var east_garden_at := Vector3(19.7, 0, -20.35)


func _ready() -> void:
	var pole := BROADCAST.instantiate() as Node3D
	pole.name = "NorthLaneLoudspeaker"
	pole.position = pole_at
	add_child(pole)
	var geometry := Batch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 8741
	_overhead(geometry)
	_garden(geometry, rng, west_garden_at, true)
	_garden(geometry, rng, east_garden_at, false)
	_tree_seat(geometry)
	_yard_edge(geometry, rng)
	geometry.attach(self, Batch.palette_material()).name = "LaneProps"


func _overhead(g: Batch) -> void:
	var far_top := far_pole_at + Vector3.UP * 4.88
	g.box(far_pole_at + Vector3.UP * 2.47, Vector3(0.16, 4.94, 0.18), Color("#8e8373"))
	g.box(far_top, Vector3(1.15, 0.10, 0.13), Color("#726358"))
	for side: float in [-1.0, 1.0]:
		var pin := Vector3(0.48 * side, 0.15, 0)
		g.box(far_top + pin, Vector3(0.11, 0.19, 0.11), Color("#b4b5a6"))
		var middle := pole_at + Vector3(0.48 * side, 5.25, 0)
		_wire(g, middle, far_top + pin, 0.76)
		_wire(g, middle, Vector3(12.1 + 0.14 * side, 3.36, -10.2), 0.36)


func _wire(g: Batch, first: Vector3, last: Vector3, sag: float) -> void:
	var start := first
	for part in range(1, 10):
		var t := float(part) / 9
		var end := first.lerp(last, t) - Vector3.UP * (4.0 * t * (1.0 - t) * sag)
		var span := end - start
		g.box((start + end) * 0.5, Vector3(0.027, 0.027, span.length() + 0.015),
				Color("#514a43"), Basis.looking_at(span.normalized()))
		start = end


func _garden(g: Batch, rng: RandomNumberGenerator, center: Vector3, maize: bool) -> void:
	var stalk_height := 1.16 if maize else 0.39
	for row in 3:
		var ridge := center + Vector3.LEFT * (row - 1) * 0.57
		g.box(ridge + Vector3.UP * 0.065, Vector3(0.44, 0.13, 2.31), Color("#8b7052"))
		for plant in 6:
			var foot := ridge + Vector3(rng.randf_range(-0.09, 0.09), 0.125, plant * 0.37 - 0.91)
			var h := stalk_height * rng.randf_range(0.75, 1.1)
			g.box(foot + Vector3.UP * h * 0.5, Vector3(0.049, h, 0.049), Color("#889151"))
			for blade in 6:
				var angle := blade * 2.40 + rng.randf_range(-0.23, 0.23)
				var axis := Vector3(cos(angle), 0, sin(angle))
				var reach := 0.18 + 0.06 * (blade % 2)
				var joint := foot + Vector3.UP * h * (0.28 + 0.09 * blade)
				var bend := joint + axis * reach * 0.78 + Vector3.UP * 0.13
				var tip := bend + axis * reach * 0.67 - Vector3.UP * 0.045
				var color: Color = CROP_LEAVES[(row + blade + plant) % CROP_LEAVES.size()]
				_blade(g, joint, bend, 0.094 if maize else 0.142, color)
				_blade(g, bend, tip, 0.076 if maize else 0.10, color)
			if maize:
				g.box(foot + Vector3(0.055, h * 0.68, 0.01), Vector3(0.07, 0.18, 0.08), Color("#c0aa5e"))
				_blade(g, foot + Vector3.UP*h, foot + Vector3(0.12, h + 0.17, 0.04), 0.04, Color("#c8ab68"))


func _blade(g: Batch, a: Vector3, b: Vector3, width: float, color: Color) -> void:
	var span := b - a
	g.box((a + b) * 0.5, Vector3(width, 0.036, span.length()), color, Basis.looking_at(span.normalized()))


func _tree_seat(g: Batch) -> void:
	var wood := Color("#89644c")
	for z: float in [-0.62, 0.62]:
		g.box(bench_at + Vector3(0, 0.20, z), Vector3(0.39, 0.40, 0.21), Color("#8f8778"))
	for x: float in [-0.12, 0.12]:
		g.box(bench_at + Vector3(x, 0.43, 0), Vector3(0.225, 0.10, 1.76), wood)
	var crate := bench_at + Vector3(0.16, 0.0, -1.32)
	g.box(crate + Vector3.UP * 0.07, Vector3(0.50, 0.11, 0.36), Color("#78583f"))
	for side: float in [-1.0, 1.0]:
		for level in 3:
			var y := 0.12 + 0.077 * level
			g.box(crate + Vector3(0, y, 0.18*side), Vector3(0.55, 0.056, 0.045), wood)
			g.box(crate + Vector3(0.25*side, y, 0), Vector3(0.05, 0.056, 0.39), Color("#a27b53"))
	for i in 6:
		g.box(crate + Vector3(i%3 * 0.13 - 0.13, 0.15, floorf(float(i)/3)*0.14-0.07),
				Vector3(0.13, 0.14, 0.12), Color("#a9a477") if i%2 else Color("#9e975f"))


func _yard_edge(g: Batch, rng: RandomNumberGenerator) -> void:
	var wall := Vector3(16.76, 0, -13.35)
	g.box(wall + Vector3.UP * 0.18, Vector3(0.25, 0.36, 3.12), Color("#807568"))
	for row in 3:
		for brick in 7:
			var z := -1.32 + brick * 0.43 + (row%2) * 0.09
			g.box(wall + Vector3(0, 0.067 + 0.124*row, z), Vector3(0.27, 0.113, 0.413),
					BRICKS[rng.randi_range(0, BRICKS.size()-1)])
	for i in 16:
		var p := wall + Vector3(rng.randf_range(-0.32,-0.18), 0, rng.randf_range(-1.42,1.46))
		var h := rng.randf_range(0.12,0.36)
		g.box(p + Vector3.UP*h*0.5, Vector3(0.025,h,0.025), Color("#70834e"))
		_blade(g, p+Vector3.UP*h*0.36, p+Vector3(0.082,h*0.76,0.03), 0.04, Color("#82944d"))
		if i%3 == 0:
			g.box(p+Vector3.UP*h, Vector3(0.085,0.045,0.073), Color("#d5b869"))
