extends Node3D
## The morning street is fixed in metres, with repeatable ornamental variation.

const Batch = preload("res://wu_village/world/landscape/block_batch.gd")
const Hamlet := preload("landscape/hamlet.gd")
const Bounds := preload("landscape/p1_bounds.gd")
const Countryside := preload("landscape/countryside.gd")
const Garden = preload("res://wu_village/world/landscape/garden.gd")
const Roadside = preload("res://wu_village/world/landscape/roadside.gd")

@export var paving: Shader
@export var terrain: Texture2D
@export var houses: PackedScene
@export var garden_seed := 227
@export_range(1,12,1) var yard_rows := 12
@export_range(20.0, 70.0) var sun_height := 41.0
@export_range(0.0, 4.0) var sunlight := 1.04
@export_range(0.0, 0.1, 0.001) var haze := 0.006
@export var coach_departs := true
@export var kitchen_pole := Vector3(25.2,0,-6.5)

@onready var _coach: Node3D = $Coach
@onready var _gate: Node3D = $NorthGate
var departure_paused := false
var _elapsed := 0.0
var _hamlet := Hamlet.new()

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = garden_seed
	var batch := Batch.new(self)
	_daylight()
	_paving(batch)
	_hamlet.place(self, batch, houses)
	_road(batch)
	_plants(batch,Garden.new(batch, rng))
	_valley(batch,rng)
	restart_departure(true)

## A loaded position may be immediately next to the crossing.
## Only a new game starts far enough away to open the road.
func restart_departure(fresh: bool) -> void:
	var departing := fresh and coach_departs
	_elapsed = 0.0
	_coach.position = Vector3(-3.4,0,-7.0)
	_coach.visible = departing
	_gate.position.x = 9.5 if departing else 0.0
	set_physics_process(departing)

func safe_spawn(point: Vector3) -> Vector3:
	return _hamlet.safe_spawn(point)

func set_claimed(claimed: bool) -> void:
	$RedPouch.visible = not claimed

func _physics_process(delta: float) -> void:
	if departure_paused: return
	_elapsed += delta
	_coach.position.z = -7.0-_elapsed*(6.8+1.82*_elapsed)
	_coach.position.x = -3.4 + smoothstep(0.0,0.95,_elapsed)*3.4
	_gate.position.x = 9.5 * (1.0 - smoothstep(Bounds.EDGE + 4.0, Bounds.EDGE + 16.0, -_coach.position.z))
	if _coach.position.z < -132.0:
		_coach.visible = false
		set_physics_process(false)

func _daylight() -> void:
	var sky_colors := ProceduralSkyMaterial.new()
	sky_colors.sky_top_color = Color("4a98cf")
	sky_colors.sky_horizon_color = Color("ffdfb2")
	sky_colors.sky_curve = 0.35
	sky_colors.ground_horizon_color = Color("ffcfa5")
	sky_colors.sun_angle_max = 12.0
	var sky := Sky.new()
	sky.sky_material = sky_colors
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("bdc3dd")
	env.ambient_light_energy = 0.57
	env.fog_enabled = true
	env.fog_density = haze
	env.fog_light_color = Color("e2cfce")
	env.fog_light_energy = 0.68
	env.fog_sky_affect = 0.08
	var air := WorldEnvironment.new()
	air.name = "MorningSky"
	air.environment = env
	add_child(air)
	var sun := DirectionalLight3D.new()
	sun.name = "MorningLight"
	sun.rotation_degrees = Vector3(-sun_height,171,0)
	sun.light_color = Color("ffe0b8")
	sun.light_energy = sunlight
	sun.shadow_enabled = true
	sun.shadow_bias = 0.029
	sun.shadow_normal_bias = 0.65
	sun.directional_shadow_max_distance = 50.0
	sun.directional_shadow_blend_splits = true
	add_child(sun)
	var bounce := DirectionalLight3D.new()
	bounce.name = "SkyBounce"
	bounce.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	bounce.rotation_degrees = Vector3(-32, -58, 0)
	bounce.light_color = Color("dceaff")
	bounce.light_energy = 0.18
	add_child(bounce)

func _paving(b: Batch) -> void:
	var plane := MeshInstance3D.new()
	var slab := PlaneMesh.new()
	slab.size = Vector2(400.0,400.0)
	var mat := ShaderMaterial.new()
	mat.shader = paving
	mat.set_shader_parameter("terrain",terrain)
	slab.material = mat
	plane.mesh = slab
	plane.name = "SunBakedLane"
	add_child(plane)
	b.solid(Vector3(0,-0.3,0),Vector3(Bounds.EDGE*2+4,0.6,Bounds.EDGE*2+4))

func _road(b: Batch) -> void:
	var road := Roadside.new(b)
	road.poles([Vector3(-40.3,0,-23.8), Vector3(-29.2,0,-23.2), Vector3(-13.3,0,-11.5), Vector3(-7.3,0,2.2), Vector3(-5.7,0,14.2), Vector3(4.8,0,16.5), Vector3(22.5,0,17.5), kitchen_pole])
	road.fence(Vector3(16.3,0,-7.3),0,6)
	road.fence(Vector3(-8.8,0,9.1),90,4)
	road.fence(Vector3(23.0,0,22.5),-90,5)
	b.bake("PowerLines")
	# Close the construction boundary beyond the last P1 address.
	var gate_batch := Batch.new(_gate)
	Roadside.new(gate_batch).barrier(Vector3.ZERO,0,10.0)
	gate_batch.bake("RollingBarrier")
	for angle: float in [0.0,90.0,180.0,-90.0]:
		var rot := Basis(Vector3.UP,deg_to_rad(angle))
		if angle != 0.0:
			road.barrier(rot*Vector3(0,0,-Bounds.EDGE),angle,10.0)
		for side in [-1,1]:
			road.fence(rot*Vector3(58.5*side,0,-Bounds.EDGE),angle,107)
		b.bake("WorksBoundary")
	road.coach(_coach)

func _plants(b: Batch, garden: Garden) -> void:
	garden.locust($RedPouch)
	garden.crops(Vector3(13.8,0,-14.5),6)
	garden.crops(Vector3(-12.3,0,2.4),6,yard_rows)
	b.bake("CornPatches")
	for at: Vector3 in [Vector3(-9,0,-3),Vector3(6,0,-12),Vector3(11.1,0,-10),Vector3(18.5,0,-6.3),Vector3(22,0,15.4),Vector3(4.5,0,13.6),Vector3(-1.8,0,15.6),Vector3(-8,0,4.4),Vector3(22,0,7.8)]:
		garden.tree(at,6.6+cos(at.x),Color("789338"))
		garden.verge(at,Vector3.LEFT,9)
	b.bake("ShadeTrees")
	garden.verge(Vector3(-8,0,3.8),Vector3(0,0,10.4),38)
	garden.verge(Vector3(5,0,13.1),Vector3(6.5,0,0),33)
	garden.verge(Vector3(22.5,0,8),Vector3(0,0,9),22)
	garden.verge(Vector3(2,0,-6.9),Vector3(17,0,0),46)
	garden.verge(Vector3(-2.2,0,-6.15),Vector3(3.5,0,0),14)
	garden.verge(Vector3(-3.5,0,8.5),Vector3(5.1,0,2.4),22)
	b.bake("MarigoldVerge",null,false)
	Countryside.new(b,garden).plant(_hamlet, terrain.get_image())

func _valley(b: Batch, rng: RandomNumberGenerator) -> void:
	# Two terraces: break the skyline into distant uneven outcrops.
	# The baked colours keep distant slopes legible without per-voxel shadows.
	for i in 240:
		var a := i*TAU/240
		var axis := Vector3(sin(a),0,cos(a))
		var near_height := 22.5 + 4.9 * sin(5*a+1.6) + 2.5 * sin(8*a) + 1.7 * cos(17*a)
		var far_height := near_height * 1.65 + sin(4*a)*5.5 + 1.1*cos(11*a)
		var hue := Color("646e7e").lerp(Color("897986"),(sin(13*a)+1)*0.5)
		for j in 3:
			var height := near_height*(1.0-j*0.165) + rng.randf_range(-0.51,0.51)
			var tint := Color("607164").lerp(Color("958861"),(cos(7*a)+1)*0.34)
			b.box(axis*(184.0-j*6.3)+Vector3.UP*(height*0.5-1.0),Vector3(7.1,height,7.1),tint.darkened(j*0.061))
		b.box(axis*205.0+Vector3.UP*(far_height*0.5-2),Vector3(9.0,far_height,9.0),hue)
		if i%2 == 0 and not (absf(axis.x+0.12) < 0.14 and axis.z < 0):
			var pos := axis*rng.randf_range(119.0,139.0) / maxf(absf(axis.x),absf(axis.z))
			var h := rng.randf_range(3.0,8.3)
			var leaves := Color("505e32").lerp(Color("8d943e"),rng.randf())
			b.box(pos+Vector3.UP*h*0.5,Vector3(0.51,h,0.51),Color("6e4231"))
			b.box(pos+Vector3.UP*h*0.78,Vector3(3.65,h*0.57,3.65),leaves)
			b.box(pos+Vector3.UP*h*1.07,Vector3(2.55,h*0.29,2.55),leaves.lightened(0.12))
	b.bake("DistantOrchards",null,false,true)
