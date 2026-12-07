extends Node3D
## Station axis: +Y is up, -Z leads from intake to the platforms. Metres.

const VoxelSet := preload("res://remnant/world/voxel_set.gd")
const Dressing := preload("res://remnant/world/station_dressing.gd")
const INK := "172b32"
const TILE := "92aaa2"
const TEAL := "168780"
const IVORY := "e6ddbd"
const AMBER := "ed9854"
const SIGNAL := "ffb451"
const JADE := "61f9bf"
const MARKERS := {
	"supply": Vector3(-3.3, 0.85, 12.9), "curio": Vector3(-9.8, 0.98, 4.9),
	"battery1": Vector3(10.1, 1.02, 3.6), "monitor": Vector3(12.9, 1.45, 1.0),
	"key": Vector3(7.4, 1.03, 3.7), "lock": Vector3(-12.9, 1.15, 0.35),
	"chest": Vector3(-13.0, 0.96, -2.6), "gate": Vector3(0, 1.0, -4.72),
	"battery2": Vector3(8.3, 0.95, -18.0), "pack": Vector3(-7.7, 0.83, -18.25),
	"cache": Vector3(-12.0, 1.72, -22.85), "shaft": Vector3(17.8, 1.05, -11.0),
	"blast": Vector3(-19.9, 1.4, -12.1), "pillar": Vector3(-34.3, 1.35, -16.4),
	"lift": Vector3(-43.0, 1.0, -23.9), "sun": Vector3(-32.2,0.82,-18.8),
}

var setpiece := VoxelSet.new()
var dressing: RefCounted
var _gates: Dictionary = {}
var _pickups: Dictionary = {}
var _powered_lamps: Array[OmniLight3D] = []
var _environment := Environment.new()
var _key_light := DirectionalLight3D.new()


func _ready() -> void:
	setpiece.name = "StationArchitecture"
	add_child(setpiece)
	if ResourceLoader.exists("res://remnant/ui/sans.ttf"):
		setpiece.set_font(load("res://remnant/ui/sans.ttf"))
	_lighting()
	_structure()
	_concourse()
	_platform()
	dressing = Dressing.new()
	dressing.dress_station(setpiece)
	dressing.bronze_mask(setpiece, Vector3(0.0,3.66,-0.3), 1.07)
	for x in [-0.71,0.71]:
		setpiece.b(x,4.44,-0.48,0.07,1.08,0.09,"7b7459")
	_arena()
	_gated_objects()
	_loot()
	setpiece.finish()


func spawn_point() -> Vector3:
	return Vector3(0, 0.15, 16.8)


func marker(id: String) -> Vector3:
	return MARKERS.get(id, Vector3.ZERO)


func enemy_spawns() -> Dictionary:
	return {
		"puppet": [Vector3(-8.0, 0.08, 1.9), Vector3(-11.3, 0.08, 6.8), Vector3(11.3, 0.08, -0.5)],
		"dog": [Vector3(-3.2, 0.06, -11.4), Vector3(13.5, 0.06, -14.1)],
		"guard": [Vector3(-11.3, 0.08, -11.2)], "boss": [Vector3(-36.8, 0.10, -16.5)]
	}


func zone_at(pos: Vector3) -> String:
	if pos.x < -21.0:
		return "D"
	if pos.z < -5.1:
		return "C"
	if pos.z < 9.1 and pos.x < -3.2:
		return "B1"
	if pos.z < 9.1 and pos.x > 3.2:
		return "B2"
	return "A"


func set_dark(v: bool) -> void:
	setpiece.fixtures_on(not v)
	for lamp in _powered_lamps:
		lamp.visible = not v
	_environment.ambient_light_energy = 0.22 if v else 0.51
	_key_light.light_energy = 0.10 if v else 0.67
	_environment.fog_density = 0.017 if v else 0.009


func set_used(id: String) -> void:
	if _pickups.has(id):
		_pickups[id].visible = false
	if _gates.has(id):
		open_gate(id)


func open_gate(id: String) -> void:
	_gate_state(id, true)


func close_gate(id: String) -> void:
	_gate_state(id, false)


func show_sun() -> void:
	if _pickups.has("sun"):
		_pickups.sun.visible = true


func _gate_state(id: String, opened: bool) -> void:
	if not _gates.has(id):
		return
	var panel: Node3D = _gates[id]
	panel.visible = not opened
	for child in panel.get_children():
		if child is StaticBody3D:
			child.collision_layer = 0 if opened else 1


func _lighting() -> void:
	var environment_node := WorldEnvironment.new()
	_environment.background_mode = Environment.BG_COLOR
	_environment.background_color = Color("152c32")
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.ambient_light_color = Color("99b7c3")
	_environment.ambient_light_energy = 0.51
	_environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	_environment.fog_enabled = true
	_environment.fog_light_color = Color("254647")
	_environment.fog_density = 0.009
	_environment.fog_sky_affect = 0.0
	environment_node.environment = _environment
	add_child(environment_node)
	_key_light.rotation_degrees = Vector3(-51, -37, 0)
	_key_light.light_color = Color("f9e7d0")
	_key_light.light_energy = 0.67
	_key_light.shadow_enabled = true
	_key_light.shadow_opacity = 0.74
	_key_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_key_light.directional_shadow_max_distance = 45.0
	add_child(_key_light)
	for spec in [[Vector3(0,3.7,12),"f7bd72"],[Vector3(-9,3.7,3),"d59364"],[Vector3(10,3.7,3),"a7f0eb"],[Vector3(6,4,-11),"a6ede1"],[Vector3(-12,4,-13),"e7ae6a"]]:
		_powered_lamps.append(setpiece.light(spec[0], spec[1], 2.6, 9.5))
	setpiece.light(Vector3(-37, 4, -17), "52d19e", 2.2, 15)
	setpiece.light(Vector3(0, 3, 17), "df8d51", 1.5, 7)


func _structure() -> void:
	# Three contiguous floor plates. The tracks sit 22 cm below the platform.
	setpiece.b(0,-0.28,7.5,32,0.56,25.2,"687e7e",true)
	setpiece.b(0,-0.285,-10.6,42.20,0.56,11.30,"718487",true)
	setpiece.b(0,-0.45,-21.05,42.2,0.46,9.85,"485b5e",true)
	setpiece.b(-34.35,-0.30,-15.7,26.95,0.6,28.4,"595e56",true)
	# Ticket hall and shops. Breaks at z=-5 are the gates and the broken lane.
	_wall(0,20.1,32.4,0.4,4.9)
	_wall(-16.1,7.5,0.4,25.4,4.9)
	_wall(16.1,7.5,0.4,25.4,4.9)
	_wall(-9.9,-5.05,12.4,0.5,4.9)
	_wall(11.0,-5.05,10.1,0.5,4.9)
	# Exterior of the platform. West wall has a single opening to the altar.
	_wall(0,-25.9,42.4,0.5,5.8)
	_wall(21.15,-15.5,0.45,21,5.8)
	_wall(18.45,-5.05,5.4,0.5,5.8)
	_wall(-18.45,-5.05,5.4,0.5,5.8)
	_wall(-21.05,-7.38,0.5,5,5.8)
	_wall(-21.05,-20.2,0.5,11.7,5.8)
	# Enclose both sides of the D door where the chambers have different depths.
	_wall(-21.06,-3.42,0.48,3.8,7.4)
	_wall(-21.06,-27.87,0.48,4.2,7.4)
	_wall(-47.65,-15.6,0.5,28.5,7.4)
	_wall(-34.4,-1.45,27,0.45,7.4)
	_wall(-34.4,-29.85,27,0.45,7.4)
	setpiece.b(0,5.15,7.5,32.4,0.32,25.4,"283b41",false,VoxelSet.SHELL)
	setpiece.b(0,6.0,-15.6,42.4,0.38,21.5,"202f38",false,VoxelSet.SHELL)
	setpiece.b(-34.5,8.25,-15.6,27.3,0.4,29.0,"202e31",false,VoxelSet.SHELL)
	# Offset tile courses with sparse aggregate chips. No one-node-per-tile cost.
	for i in range(-8,8):
		for j in range(-2,10):
			var shade := ["627776","748781","6e827f","718582"]
			setpiece.b(i*2+1,0.002,j*2+1,1.975,0.014,1.975,shade[absi(i*31+j*19)%4])
	for j in range(-3,10,2):
		setpiece.b(0,4.84,j*2+1,32.1,0.34,0.46,"485c5e")
		for i in [-8,0,8]:
			setpiece.b(i,4.59,j*2+1,3.8,0.16,0.48,INK)
			setpiece.b(i,4.48,j*2+1,3.45,0.07,0.23,"fff0c4",false,VoxelSet.FIXTURE)
	for side in [-1,1]:
		for j in range(-3,10):
			setpiece.b(side*15.84,1.35,j*2+1,0.12,2.3,1.956,"9fac9f")
			setpiece.b(side*15.70,1.77,j*2+1,0.14,0.25,1.99,TEAL)
	# Raised tactile route, with different coloured wayfinding at each decision.
	for j in range(-5,17):
		for k in [-0.14,0.0,0.14]:
			setpiece.b(0.9+k,0.026,j,0.074,0.03,0.9,"d0b06b")
	for i in range(-18,19):
		setpiece.b(i,0.027,-9.5,0.9,0.035,0.15,"c8ab66")


func _wall(x: float, z: float, width: float, depth: float, height: float) -> void:
	setpiece.b(x,height*0.5,z,width,height,depth,"607477",true)
	setpiece.b(x,0.22,z,width+0.04,0.44,depth+0.04,"344b50")
	setpiece.b(x,height-0.45,z,width+0.035,0.14,depth+0.035,"384d50")


func _concourse() -> void:
	# Inspection posts and the hanging enamel concourse sign.
	for x in [-5.5,5.5]:
		setpiece.b(x,1.28,10.35,0.74,2.56,0.8,TILE,true)
		setpiece.b(x,2.85,10.35,0.92,0.6,0.94,TEAL)
		setpiece.b(x,3.6,10.35,0.18,1.4,0.18,INK)
	setpiece.b(0,3.53,10.35,11.8,1.05,0.38,"162d31")
	setpiece.b(0,3.02,10.56,11.8,0.09,0.08,AMBER,false,VoxelSet.BEACON)
	setpiece.letter(Vector3(0,3.7,10.559),"青 铜 诡 面 站    /    BRONZE MASK",0.46,"fff0cc")
	setpiece.letter(Vector3(0,3.29,10.559),"03   ────────   地下站台   PLATFORMS   ↓",0.22,"9dd4c1")
	# Side rooms use glazed openings and short dividers, preserving wayfinding.
	for x in [-4.15,4.15]:
		_wall(x,6.8,0.34,3.8,3.3)
		_wall(x,-2.8,0.34,3.8,3.3)
		setpiece.b(x,3.36,2.1,0.72,0.4,13.55,TEAL)
	_wall(-9.35,-2.48,0.35,5.2,3.7)
	_wall(-15.33,0.09,1.5,0.32,3.7)
	_wall(-10.29,0.09,1.87,0.32,3.7)
	setpiece.b(-12.9,3.04,0.10,3.85,1.32,0.35,INK,true)
	setpiece.letter(Vector3(-12.9,2.95,0.31),"遗失物库   /   VAULT",0.3,IVORY)
	setpiece.b(-10.0,3.0,8.8,9.7,0.87,0.23,INK)
	setpiece.letter(Vector3(-10.0,3.0,8.935),"B1   地下商街    /    ARCADE",0.40,"f5d6ab")
	setpiece.b(10.0,3.0,8.8,9.7,0.87,0.23,TEAL)
	setpiece.letter(Vector3(10.0,3.0,8.935),"B2   站务控制    /    CONTROL",0.40,"f0e5c6")
	# Waist-high cabinets and heavy kit offer real line-of-sight cover.
	setpiece.b(-3.4,0.35,12.9,1.8,0.7,1.04,"404d46",true)
	setpiece.b(-9.8,0.45,4.9,1.55,0.90,0.85,"82583f",true)
	setpiece.b(9,0.44,3.55,5.20,0.88,0.85,"3d5457",true)
	setpiece.b(13.05,0.53,0.8,3.7,1.06,1.35,"3c585a",true)
	setpiece.b(-13,0.41,-2.65,1.75,0.82,1.05,"776043",true)
	for x in [-3.05,-1.32,1.32,3.12]:
		setpiece.b(x,0.53,-5.0,0.58,1.06,1.85,"526767",true)
		setpiece.b(x,1.07,-5.0,0.65,0.09,1.96,"d2c9a8")
		setpiece.b(x,1.125,-4.36,0.26,0.035,0.27,"53dba6",false,VoxelSet.BEACON)
	setpiece.b(0,3.02,-5.0,7.0,0.59,0.35,INK)
	setpiece.letter(Vector3(0,3.03,-4.807),"C   ↓   双轨站台  /  PLATFORMS",0.33,IVORY)


func _platform() -> void:
	for x in range(-20,21):
		setpiece.b(x,0.02,-15.8,0.97,0.05,0.4,"d8b457")
		for z in [-17.4,-19.54,-22.1,-24.3]:
			setpiece.b(x,-0.10,z,1.0,0.12,0.10,"9b9f92")
		for z in [-18.56,-23.22]:
			setpiece.b(x,-0.18,z,0.38,0.07,3.5,"6b5b4b")
	for x in [-16,-5,5,16]:
		setpiece.b(x,2.69,-8.0,0.82,5.38,0.82,"728b89",true)
		setpiece.b(x,1.62,-8.0,0.93,0.48,0.93,TEAL)
		setpiece.b(x,5.45,-14.8,0.65,0.37,20,"41565a")
		setpiece.b(x,5.16,-11.25,0.26,0.12,4.2,"e5f8dc",false,VoxelSet.FIXTURE)
	setpiece.b(0,3.75,-8.1,9.4,1.0,0.38,INK)
	setpiece.letter(Vector3(0,3.78,-7.89),"←  封印祭坛     │     维修竖井  →",0.42,IVORY)
	setpiece.letter(Vector3(0,3.42,-7.89),"SEAL CHAMBER           SERVICE EXIT",0.16,"7bcab4")
	dressing_train(8,-18.64,9.8,"c3c8ac",1)
	dressing_train(-7.75,-18.98,9.5,"a4b8ae",2)
	dressing_train(-12.5,-24.06,8.5,"879c98",3)
	for id in ["battery2","pack","cache"]:
		var pos := marker(id)
		var height := 0.59 if id!="cache" else 0.91
		setpiece.b(pos.x,pos.y-height*0.5-0.11,pos.z,0.81,height,0.53,"586963",true)
		setpiece.b(pos.x,pos.y-0.09,pos.z,0.88,0.09,0.58,"a09876")
	# Shaft A is on a raised maintenance landing with a front-facing ramp.
	setpiece.b(18.1,0.37,-12.2,5.0,0.74,3.0,"647778",true)
	var ramp := Basis(Vector3.RIGHT,deg_to_rad(15))
	setpiece.box(Vector3(18.1,0.33,-9.35),Vector3(4.6,0.15,3.12),Color("707a6e"),true,0,ramp)
	for i in range(7):
		setpiece.b(18.1,0.10+i*0.097,-8.05-i*0.36,4.56,0.055,0.095,"ceb47a")
	for x in [15.86,20.34]:
		setpiece.b(x,1.55,-12.2,0.17,1.65,2.8,AMBER)
		setpiece.b(x,2.45,-12.4,0.3,3.5,0.45,TEAL)
	setpiece.b(18.1,3.92,-12.46,4.95,0.62,0.55,TEAL)
	setpiece.letter(Vector3(18.1,3.93,-12.16),"A   维修竖井  /  EXIT",0.35,IVORY)
	for i in range(8):
		setpiece.b(18.1,1.08+i*0.39,-13.2,1.42,0.10,0.12,"d9ac64")
	for x in [17.40,18.80]:
		setpiece.b(x,2.64,-13.24,0.11,3.55,0.18,AMBER)
	# Sloped maintenance crossings provide a walking route back out of the rail bed.
	for x in [-15.2,0.1,13.9]:
		setpiece.box(Vector3(x,-0.155,-17.16),Vector3(2.15,0.10,2.12),Color("8d9284"),true,0,Basis(Vector3.RIGHT,deg_to_rad(-6.0)))
		for bar in range(4):
			setpiece.b(x,-0.005-bar*0.05,-16.22-bar*0.47,2.02,0.026,0.07,"dec080")


func dressing_train(x: float, z: float, length_m: float, enamel: String, number: int) -> void:
	# Open platform-side doors allow walking through the central bay.
	var deck_y := 0.16 if number != 3 else 0.74
	setpiece.b(x,deck_y-0.13,z,length_m,0.26,2.5,"4b5350",true)
	setpiece.b(x,deck_y+2.39,z,length_m+0.16,0.19,2.66,enamel)
	setpiece.b(x,deck_y+0.99,z-1.22,length_m,1.98,0.18,enamel,true)
	for side in [-1,1]:
		var end_x: float = x+side*(length_m*0.5-0.09)
		setpiece.b(end_x,deck_y+1.17,z,0.2,2.34,2.50,enamel,true)
		var wing: float = (length_m-2.6)*0.5
		var mid: float = x+side*(1.3+wing*0.5)
		setpiece.b(mid,deck_y+0.50,z+1.18,wing,1.0,0.15,enamel,true)
		setpiece.b(mid,deck_y+0.72,z+1.29,wing,0.22,0.09,TEAL)
		setpiece.b(mid,deck_y+1.46,z+1.18,wing-0.30,0.76,0.15,"233f47",true)
		setpiece.b(mid,deck_y+1.46,z+1.28,0.13,0.76,0.07,enamel)
		setpiece.b(mid,deck_y+2.05,z+1.18,wing,0.43,0.18,enamel,true)
		setpiece.b(mid,deck_y+2.07,z+1.30,wing,0.12,0.07,AMBER)
		setpiece.b(mid,deck_y+0.39,z-0.82,wing-0.4,0.35,0.47,"47666b",true)
	setpiece.b(x,deck_y+2.08,z+1.26,2.3,0.37,0.15,INK)
	setpiece.letter(Vector3(x,deck_y+2.07,z+1.365),"0%d   /   撤空列车" % number,0.185,"f7cc83")
	if number != 3:
		var ramp_depth := -16.0-(z+1.03)
		var pitch := atan2(deck_y,ramp_depth)
		setpiece.box(Vector3(x,deck_y*0.5-0.05,-16.0-ramp_depth*0.5),Vector3(2.42,0.10,ramp_depth+0.1),Color("768179"),true,0,Basis(Vector3.RIGHT,pitch))


func _arena() -> void:
	for x in [-40,-28]:
		for z in [-21.8,-9.8]:
			setpiece.b(x,0.22,z,1.95,0.44,1.95,"575d53",true)
			setpiece.b(x,3.42,z,1.28,6.64,1.28,"60716a",true)
			setpiece.b(x,5.75,z,1.48,0.26,1.48,"b49359")
			setpiece.b(x,2.05,z,1.41,0.65,1.41,"3f7161")
			setpiece.b(x,6.87,z,2.06,0.5,2.06,"7b7e69")
	for k in range(32):
		var angle := TAU*k/32.0
		var at := Vector3(-34.5+cos(angle)*8.6,0.02,-15.7+sin(angle)*8.6)
		setpiece.box(at,Vector3(0.20,0.04,1.25),Color("9b854e"),false,0,Basis(Vector3.UP,-angle))
	setpiece.b(-34.4,0.32,-16.6,1.55,0.64,1.55,"403f36",true)
	var core := VoxelSet.new()
	add_child(core)
	core.b(-34.4,1.25,-16.6,0.82,1.75,0.81,"90a777",true)
	core.b(-34.4,2.15,-16.6,1.13,0.17,1.13,"96ecc1",false,VoxelSet.BEACON)
	for i in range(4):
		core.b(-34.4,0.70+i*0.38,-16.6,0.87,0.075,0.87,"bdab77")
	core.finish()
	_gates["pillar"] = core
	for side in [-1,1]:
		setpiece.b(-43+side*1.68,1.84,-25.0,0.32,3.68,0.6,"837354",true)
	setpiece.b(-43,3.70,-25.0,3.8,0.45,0.64,"887755")
	setpiece.b(-43,1.72,-26.42,3.35,3.44,0.27,"243e42",true)
	setpiece.b(-43,1.48,-26.23,2.98,0.20,0.12,"68d6af",false,VoxelSet.BEACON)
	setpiece.letter(Vector3(-43,3.65,-24.65),"B   紧急电梯",0.30,IVORY)
	dressing.bronze_tree(setpiece,Vector3(-41.9,0,-16.65))
	dressing.altar_walls(setpiece)


func _gated_objects() -> void:
	for id in ["gate","lock","blast","shaft","lift"]:
		var door := VoxelSet.new()
		door.name = "Door_" + id
		add_child(door)
		if id == "gate":
			door.b(0,0.74,-5.00,2.18,0.68,0.15,"cb7951",true)
			door.b(0,0.88,-4.90,2.06,0.12,0.07,IVORY)
		elif id == "lock":
			door.b(-12.9,1.26,0.11,3.66,2.52,0.28,"596361",true)
			for i in range(7):
				door.b(-12.9,0.2+i*0.34,0.274,3.55,0.08,0.06,"72837c")
			door.b(-12.9,1.20,0.34,0.44,0.50,0.15,"d69948")
		elif id == "blast":
			door.b(-21.05,2.20,-12.11,0.64,4.4,4.78,"3a6158",true)
			for sign_dir in [-1,1]:
				for i in range(4):
					door.b(-20.69,0.62+i*0.78,-12.1+sign_dir*(0.28+i*0.32),0.14,0.45,0.49,"ab9261")
			door.b(-20.68,2.80,-12.1,0.18,0.46,0.46,"65ffd1",false,VoxelSet.BEACON)
			setpiece.b(-21.0,5.2,-12.11,0.7,1.65,4.9,INK,true)
			setpiece.letter(Vector3(-20.61,4.76,-12.11),"D   封印祭坛",0.48,IVORY,PI/2)
		elif id == "shaft":
			door.b(18.1,1.92,-13.03,1.90,2.4,0.16,"435250",true)
			for i in range(6):
				door.b(18.1,1.12+i*0.33,-12.93,1.75,0.09,0.1,"b68e55")
		elif id == "lift":
			door.b(-43,1.72,-25.25,3.10,3.44,0.27,"364d4d",true)
			for side in [-1,1]:
				door.b(-43+side*0.72,1.72,-25.09,1.22,2.98,0.07,"65776c")
			door.b(-43,1.72,-25.09,0.06,3.44,0.07,"e29b56",false,VoxelSet.BEACON)
		door.finish()
		_gates[id] = door


func _loot() -> void:
	for id in ["supply","curio","battery1","key","chest","battery2","pack","cache","sun"]:
		var item := VoxelSet.new()
		item.position = marker(id)
		item.name = "Pickup_" + id
		add_child(item)
		match id:
			"sun":
				for i in range(20):
					var angle := TAU*i/20
					item.b(cos(angle)*0.54,sin(angle)*0.54,0,0.17,0.17,0.14,"f8bd6a",false,VoxelSet.BEACON)
					if i%4 == 0:
						for step in range(4):
							item.b(cos(angle)*step*0.15,sin(angle)*step*0.15,0,0.16,0.16,0.16,"b7aa72")
				item.b(0,0,0.08,0.26,0.26,0.11,"a4ffcd",false,VoxelSet.BEACON)
				item.visible = false
			"battery1","battery2":
				item.b(0,0.10,0,0.57,0.32,0.38,"ce9e4d")
				item.b(0,0.10,0.2,0.31,0.14,0.03,JADE,false,VoxelSet.BEACON)
				item.b(0,0.29,0,0.24,0.09,0.16,"35454a")
			"key":
				item.b(0,0.08,0,0.35,0.08,0.24,"f0bb70",false,VoxelSet.BEACON)
			"curio":
				item.b(0,0.19,0,0.47,0.38,0.33,"61a38c")
				for side in [-1,1]:
					item.b(side*0.22,0.38,0,0.18,0.21,0.18,"d5b775")
				item.b(0,0.20,0.18,0.25,0.07,0.04,JADE,false,VoxelSet.BEACON)
			_:
				item.b(0,0.06,0,0.85,0.38,0.53,"926b48" if id!="supply" else "d9cec0")
				for offset in [-0.28,0.28]:
					item.b(offset,0.07,0,0.10,0.4,0.56,"384c4b")
				item.b(0,0.10,0.28,0.25,0.12,0.04,"f3a451",false,VoxelSet.BEACON)
		item.finish()
		_pickups[id] = item
