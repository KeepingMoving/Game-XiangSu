extends Node3D
## +Y up, north/deeper = -Z. A/B use street datum 0, tracks and altar use -4 m.

const Kit := preload("res://remnant/world/voxel_set.gd")
const Layout := preload("res://remnant/world/station_layout.gd")
const Details := preload("res://remnant/world/station_details.gd")
const Surge := preload("res://remnant/world/station_surge.gd")
const Air := preload("res://remnant/world/station_atmosphere.gd")
const Visit := preload("res://remnant/world/station_profile.gd")
const PROFILES := [preload("res://remnant/world/visit_01.tres"), preload("res://remnant/world/visit_02.tres"), preload("res://remnant/world/visit_03.tres")]
const MARKERS := {
	"supply":Vector3(-4.3,0.95,32.3), "curio":Vector3(-13.4,1.05,15.8),
	"toy":Vector3(-30.8,0.83,18.1), "key":Vector3(-8.4,1.03,19.2),
	"battery1":Vector3(18.8,1.0,12.2), "monitor":Vector3(23.8,1.1,7.3),
	"bell":Vector3(14.8,0.93,19.2), "ammo_b2":Vector3(10.5,0.94,9.0),
	"lock":Vector3(-26.7,1.04,11.45), "chest":Vector3(-30.7,0.92,5.2),
	"jade":Vector3(-23.1,0.93,5.6), "gate":Vector3(0.4,-1.5,-3.95),
	"battery2":Vector3(7.1,-2.99,-17.0), "ammo_c1":Vector3(19.6,-3.05,-20.8),
	"pack":Vector3(-19.7,-2.9,-32.5), "station_key":Vector3(-15.2,-2.98,-31.2),
	"smg":Vector3(-23.3,-2.96,-31.5), "fuse":Vector3(-12.0,-3.03,-33.0),
	"cache":Vector3(19.8,-2.26,-35.9), "compass":Vector3(25.6,-2.21,-35.9),
	"shaft":Vector3(39.5,-2.9,-14.6), "shaft2":Vector3(-43.2,-2.9,-15.0),
	"root1":Vector3(32.1,-2.95,-11.4), "root2":Vector3(40.4,-2.88,-23.4),
	"backup":Vector3(12.2,1.02,5.4), "blast":Vector3(-3.6,-2.79,-40.1),
	"boss_supply":Vector3(-8.2,-3.02,-38.3), "shrine":Vector3(4.6,-3.12,-50.8),
	"evidence":Vector3(-15.7,-3.03,-67.7), "pillar":Vector3(-4.0,-2.74,-59.86),
	"lift":Vector3(37.0,-2.95,-70.1), "sun":Vector3(15,-2.92,-94.6)
}
const RECOVERY := {
	"A":Vector3(-3,0.56,35), "B1":Vector3(-10,0.56,13), "B2":Vector3(17,0.56,16),
	"B3":Vector3(-26,0.56,13.2), "C":Vector3(4,-3.44,-21),"C1":Vector3(4,-3.44,-21),
	"C2":Vector3(-18,-3.44,-26.5), "C3":Vector3(15,-3.44,-25.5),
	"C4":Vector3(-39,-3.44,-16),"C5":Vector3(34,-3.44,-18),
	"D":Vector3(-6,-3.44,-38),"D1":Vector3(-6,-3.44,-38),"D2":Vector3(-6,-3.44,-38)
}

var visit := 1
var traits: Array = []
var profile: Visit = PROFILES[0]
var geometry := Kit.new()
var _points: Dictionary = {}
var _gates: Dictionary = {}
var _pickups: Dictionary = {}
var _powered_lamps: Array[OmniLight3D] = []
var _env := Environment.new()
var _key_light := DirectionalLight3D.new()
var _focus: Node3D
var _sun_shown := false
var _dark := false
var _surge := Surge.new()
var _air := Air.new()
var _overgrown := false

func configure(number: int, active_traits: Array = []) -> void:
	assert(not is_node_ready(), "Configure a visit before adding the station to the tree.")
	visit = clampi(number,1,3)
	profile = PROFILES[visit-1]
	traits = active_traits.duplicate()

func _ready() -> void:
	_points = MARKERS.duplicate()
	if visit != 2:
		_points.erase("root1")
		_points.erase("root2")
	if visit != 3:
		_points.erase("backup")
		_points.erase("fuse")
		_points.erase("shaft2")
	else:
		_points.erase("shaft")
	if visit == 1:
		_points.erase("cache")
	if "hoard" in traits:
		_points["toy"] = Vector3(29.4,-3.1,-25.3)
	geometry.name = "StationArchitecture"
	geometry.batch_by_room = true
	add_child(geometry)
	geometry.set_font(preload("res://remnant/ui/sans.ttf"))
	_lighting()
	Layout.new().build(geometry, profile, traits)
	Details.new().build(self, geometry)
	geometry.finish()
	add_child(_air)
	add_child(_surge)

func spawn_point() -> Vector3:
	return Vector3(0,0.10,37.0)

func markers() -> Dictionary:
	return _points.duplicate()

func map_walls() -> Array[Rect2]:
	return geometry.map_walls()

func marker(id: String) -> Vector3:
	return _points.get(id, MARKERS.get(id, Vector3.ZERO))

func bind_focus(node: Node3D) -> void:
	_focus = node
	_surge.bind_target(node)

func _process(_delta: float) -> void:
	if is_instance_valid(_focus):
		geometry.set_focus(_focus.global_position)

func area_at(pos: Vector3) -> String:
	if pos.z < -75 or (pos.x>18 and pos.z < -60):
		return "D2"
	if pos.z < -42:
		return "D1"
	if pos.y < -2.6:
		if pos.x < -32 and pos.z > -24: return "C4"
		if pos.x > 30 and pos.z > -25: return "C5"
		if pos.z < -27 and pos.x < -8: return "C2"
		if pos.z < -27 and pos.x > 7: return "C3"
		return "C1"
	if pos.z >= 24: return "A"
	if pos.x < -19.5 and pos.z < 11.1 and pos.z > 2: return "B3"
	return "B1" if pos.x < -2 else "B2" if pos.x > 3 else "A"

func zone_at(pos: Vector3) -> String:
	var area := area_at(pos)
	if area.begins_with("C") or area.begins_with("D"): return area.left(1)
	return "B1" if area == "B3" else area

func set_recovery(area: String) -> void:
	if _pickups.has("corpse"):
		_pickups.corpse.queue_free()
		_pickups.erase("corpse")
	_points.erase("corpse")
	if area.is_empty(): return
	_points.corpse = RECOVERY.get(area,RECOVERY.A)
	Details.new().pickup(self,"corpse",_points.corpse)

func enemy_spawns() -> Dictionary:
	var puppets := _spawn_list([Vector2(-13,13),Vector2(-34,17),Vector2(-8,6),Vector2(-16,19)],profile.arcade_puppets,0)
	puppets.append_array(_spawn_list([Vector2(20,17),Vector2(6,5)],profile.control_puppets,0))
	puppets.append_array(_spawn_list([Vector2(-3,-24),Vector2(24,-24),Vector2(12,-16)],profile.platform_puppets,-4))
	var dogs := _spawn_list([Vector2(-17,8)],profile.arcade_dogs,0)
	dogs.append_array(_spawn_list([Vector2(8,17),Vector2(25,14)],profile.control_dogs,0))
	dogs.append_array(_spawn_list([Vector2(-22,-23),Vector2(25,-14),Vector2(11,-24)],profile.platform_dogs,-4))
	if "gate" in traits and not dogs.is_empty():
		dogs[0] = Vector3(28,-3.91,-20.0)
	elif "patrol" in traits and not dogs.is_empty():
		dogs[0] = Vector3(5.5,0.09,6.3)
	return {"puppet":puppets,"dog":dogs,"guard":[Vector3(-13,-3.92,-25.4)],"boss":[Vector3(-7,-3.92,-61.4)]}

func _spawn_list(candidates: Array, count: int, height: float) -> Array[Vector3]:
	var result: Array[Vector3] = []
	for i in mini(count,candidates.size()):
		var pos: Vector2 = candidates[i]
		result.append(Vector3(pos.x,height+0.08,pos.y))
	return result

func reinforcement_spawns() -> Array[Vector3]:
	if visit == 3:
		return [Vector3(-19,-3.92,-23),Vector3(-31,-3.92,-34)]
	return [Vector3(12,-3.92,-25),Vector3(27,-3.92,-35)]

func _lighting() -> void:
	var sky := WorldEnvironment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color("101820")
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color("8a9cac")
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	_env.fog_enabled = true
	_env.fog_light_color = Color("293b47")
	_env.fog_light_energy = 0.63
	_env.fog_sky_affect = 0.0
	sky.environment = _env
	add_child(sky)
	_key_light.rotation_degrees = Vector3(-48,-51,0)
	_key_light.light_color = Color("bdcfd8")
	_key_light.shadow_enabled = true
	_key_light.shadow_opacity = 0.68
	_key_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_key_light.directional_shadow_max_distance = 39.0
	add_child(_key_light)
	for spec in [[Vector3(6.5,3.1,29.5),"83b9c0"],[Vector3(-16,2.8,13),"e8b789"],[Vector3(17,2.8,10),"8bd1c4"],[Vector3(-16,-1,-28),"83aeba"],[Vector3(36,-1,-16),"efaf71"],[Vector3(-4,0,-61),"7bcaa4"]]:
		_powered_lamps.append(geometry.light(spec[0],spec[1],2.65,8.8))
	set_dark(false)

func set_overgrowth(value: bool) -> void:
	_overgrown = value
	_surge.arm(_overgrown or (visit==3 and _dark))

func set_dark(value: bool) -> void:
	_dark = value
	if _surge.is_inside_tree(): _surge.arm(_overgrown or (visit==3 and _dark))
	geometry.fixtures_on(not value)
	for lamp in _powered_lamps: lamp.visible = not value
	_env.ambient_light_energy = 0.12 if value else 0.29
	_key_light.light_energy = 0.115 if value else 0.46
	_env.fog_density = 0.012 if value else 0.008
	_air.set_blackout(value)

func show_sun() -> void:
	_sun_shown = true
	if _pickups.has("sun"): _pickups.sun.show()

func set_used(id: String) -> void:
	if _pickups.has(id): _pickups[id].hide()
	if _gates.has(id): open_gate(id)

func open_gate(id: String) -> void:
	_set_gate(id,true)
	if id == "lift": _set_gate("escape",true)

func close_gate(id: String) -> void:
	_set_gate(id,false)

func register_gate(id: String, mesh: Kit) -> void:
	assert(not _gates.has(id))
	_gates[id] = mesh

func register_pickup(id: String, mesh: Kit) -> void:
	assert(not _pickups.has(id))
	_pickups[id] = mesh

func _set_gate(id: String, opened: bool) -> void:
	if not _gates.has(id): return
	var door: Node3D = _gates[id]
	door.visible = not opened
	for child in door.get_children():
		if child is StaticBody3D:
			child.collision_layer = 0 if opened else 1
