extends Node3D
## A playable-run hub backdrop. Camera frames the artifact to the right of the ledger.

const Kit := preload("res://remnant/world/voxel_set.gd")
const Dressing := preload("res://remnant/world/station_dressing.gd")
const TIMBER := "744730"
const GILT := "c79559"
const PAPER := "ffe7b1"
const JADE := "537f70"

var _set := Kit.new()
var _camera := Camera3D.new()


func _ready() -> void:
	add_child(_set)
	if ResourceLoader.exists("res://remnant/ui/sans.ttf"):
		_set.set_font(load("res://remnant/ui/sans.ttf"))
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("1c2c30")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8bacae")
	env.ambient_light_energy = 0.30
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var environment_node := WorldEnvironment.new()
	environment_node.environment = env
	add_child(environment_node)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-48, -37, 0)
	key.light_color = Color("ffdcaf")
	key.light_energy = 0.48
	key.shadow_enabled = true
	key.shadow_opacity = 0.62
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key.directional_shadow_max_distance = 15.0
	add_child(key)
	_room()
	_antiquarian_counter()
	_cabinet()
	_window()
	_family_counter()
	_cast_and_joinery()
	_set.finish()
	_set.light(Vector3(2.9,3.18,2.30),"ffc17d",1.6,4.3)
	_set.light(Vector3(5.5,2.3,-1.4),"87d6cd",1.05,4.5)
	_camera.name = "ShopCamera"
	_camera.fov = 45
	_camera.position = Vector3(0.05,2.12,7.3)
	add_child(_camera)
	_camera.look_at(Vector3(0.38,1.72,-0.7))
	_camera.current = true


func _room() -> void:
	_set.b(0,-0.1,-0.5,17,0.2,15,"604a3c")
	for iz in range(-6,8):
		for ix in range(-3,4):
			_set.b(ix*2.60+(0.7 if iz%2 else 0.0),0.015,iz*0.65,2.58,0.03,0.625,["685540","735943","64513f","806149"][absi(ix*5+iz*7)%4])
	_set.b(0,2.4,-3.01,17,4.8,0.38,"806c53")
	_set.b(0,4.83,-0.7,17,0.28,11,"453d35",false,Kit.SHELL)
	for x in range(-7,9,2):
		_set.b(x,4.58,-1.1,0.22,0.30,9.5,"49382e")
	for z in [-2.65,-0.35,2.55]:
		_set.b(0,4.37,z,17,0.31,0.27,"674735")
	for x in [-4.5,-1.3,1.4,4.1,6.3]:
		_set.b(x,2.35,-2.70,0.22,4.7,0.31,"4d3a30")
	# Printed cloth and floor border frame the low handling table.
	_set.b(2,0.039,1.25,4.45,0.05,3.3,"715347")
	_set.b(2,0.075,1.25,4.29,0.025,3.14,"ac8763")
	_set.b(2,0.091,1.25,4.12,0.02,2.99,"495952")
	for x in range(13):
		for z in [-0.10,2.61]:
			_set.b(0.12+x*0.31,0.107,z,0.17,0.016,0.095,GILT)
	# Hanging timber signboard and the glow of a paper lantern.
	_set.b(1.55,3.8,-2.54,3.50,0.95,0.25,"463c31")
	_set.b(1.55,3.8,-2.377,3.39,0.84,0.07,GILT)
	_set.b(1.55,3.8,-2.323,3.27,0.73,0.06,"40554c")
	_set.letter(Vector3(1.55,3.84,-2.278),"岁 余 旧 物 铺",0.42,"f8d49a")
	for pos in [Vector3(3.7,3.58,-0.45),Vector3(-1.25,3.70,-1.22)]:
		_lantern(pos)


func _antiquarian_counter() -> void:
	for x in [0.6,3.1]:
		for z in [0.56,2.48]:
			_set.b(x,0.62,z,0.20,1.06,0.20,"674530")
			_set.b(x,0.20,z,0.24,0.19,0.24,GILT)
	_set.b(1.84,0.96,1.53,2.95,0.40,2.11,TIMBER)
	_set.b(1.84,1.18,1.53,3.12,0.17,2.30,"ac8052")
	_set.b(1.84,1.272,1.53,2.92,0.035,2.10,"5d6556")
	for x in [0.75,1.35,1.95,2.55,3.05]:
		_set.b(x,0.96,2.60,0.08,0.15,0.035,"c49968")
	# Weathered handling cloth, black mount, and the gilt longitudinal-eye mask.
	_set.b(2.06,1.32,1.28,2.12,0.05,1.22,"8e6b54")
	_set.b(2.06,1.36,1.28,1.68,0.09,0.9,"46493e")
	_set.b(2.06,1.51,1.28,0.43,0.25,0.36,"5d5745")
	Dressing.new().bronze_mask(_set,Vector3(2.06,2.06,1.31),0.80)
	# The hand-written acquisition ticket, stacked inventory books and brushes.
	_set.b(0.84,1.32,1.81,0.61,0.09,0.75,"383f3d")
	_set.b(0.84,1.38,1.81,0.6,0.05,0.73,"d7c098")
	_set.b(0.85,1.436,1.79,0.59,0.06,0.72,"8b5f46")
	_set.b(0.74,1.476,1.80,0.11,0.025,0.61,"ccb98f")
	_set.b(2.5,1.31,2.18,0.51,0.035,0.31,"ead4a8")
	for j in range(3):
		_set.b(2.47,1.335,2.09+j*0.06,0.29-j*0.03,0.012,0.02,"5f5b47")
	for j in range(3):
		_set.b(2.98,1.56,1.05+j*0.07,0.038,0.57+j*0.06,0.038,GILT)
	_set.b(2.98,1.42,1.10,0.27,0.28,0.27,JADE)


func _cabinet() -> void:
	# Chinese medicine cabinet with stepped joinery, removable labelled drawers.
	for x in [-4.6,-2.25,0.1,2.36]:
		for row in range(4):
			for col in range(4):
				var px: float = x-0.82+col*0.55
				var py := 0.28+row*0.39
				_set.b(px,py,-2.28,0.53,0.37,0.85,["745039","805d43","6e4d38"][absi(row+col*5)%3])
				_set.b(px,py+0.07,-1.84,0.22,0.09,0.04,"c4b08c")
				_set.b(px,py-0.06,-1.79,0.08,0.08,0.08,"cfa166")
		_set.b(x,1.71,-2.24,2.27,0.16,1.05,"4b3c30")
	for x in [-4.5,-1.35,0.15,3.43]:
		_set.b(x,2.34,-2.23,0.15,1.23,0.74,"553f30")
	for y in [1.80,2.94]:
		_set.b(-0.55,y,-2.20,8.14,0.12,0.85,"8d6546")
	for i in range(9):
		var x := -4.10+i*0.85
		var c: String = ["759485","9f7553","b0a899","576f63"][i%4]
		var h := 0.13+(i%3)*0.07
		_set.b(x,1.91,-2.17,0.27,0.15,0.26,c)
		_set.b(x,2.03+h*0.5,-2.17,0.40,h+0.12,0.4,c)
		_set.b(x,2.17+h,-2.17,0.28,0.15,0.27,c)
		_set.b(x,2.29+h,-2.17,0.19,0.12,0.19,c)
		_set.b(x,2.36+h,-2.17,0.24,0.05,0.24,"ad976f")


func _window() -> void:
	# Midnight city silhouette beyond a brass lattice, framed in cool light.
	_set.b(5.43,2.5,-2.68,3.62,3.8,0.29,"334f54")
	_set.b(5.43,2.53,-2.48,3.45,3.57,0.14,"527c7e",false,Kit.BEACON)
	for i in range(12):
		var x := 3.91+i*0.27
		var h := 0.8+(i*7%11)*0.16
		_set.b(x,0.86+h*0.5,-2.35,0.24,h,0.11,"354e54")
		for j in range(3):
			if j*0.32+0.3<h:
				_set.b(x,1.02+j*0.32,-2.28,0.075,0.09,0.045,"aebd9f",false,Kit.BEACON)
	for x in [3.68,4.47,5.43,6.39,7.18]:
		_set.b(x,2.5,-2.16,0.12,3.83,0.24,"604b39")
	for y in [0.64,1.46,3.29,3.96,4.37]:
		_set.b(5.43,y,-2.15,3.65,0.14,0.22,"6e543d")
	for x in [4.04,5.01,5.87,6.86]:
		_set.b(x,3.64,-2.03,0.07,0.64,0.09,"a17d57")


func _lantern(p: Vector3) -> void:
	_set.box(p+Vector3.UP*0.57,Vector3(0.035,0.85,0.035),Color("504132"))
	_set.box(p,Vector3(0.46,0.65,0.46),Color("f5cb88"),false,Kit.BEACON)
	_set.box(p,Vector3(0.58,0.41,0.58),Color("ffdb9a"),false,Kit.BEACON)
	for s in [-1,1]:
		_set.box(p+Vector3.UP*s*0.35,Vector3(0.41,0.09,0.41),Color("946842"))
		_set.box(p+Vector3.UP*s*0.21,Vector3(0.56,0.037,0.56),Color("c4905f"))
	_set.box(p+Vector3.DOWN*0.50,Vector3(0.07,0.23,0.07),Color("ad764c"))

func _cast_and_joinery() -> void:
	# Inlaid wire, verdigris pits and a stepped meander on the counter's actual bronze mask.
	var face := Vector3(2.06,2.06,1.31)
	for side in [-1,1]:
		for i in 6:
			var px: float=side*(0.14+i*0.07)
			_set.box(face+Vector3(px,0.29+i*0.008,0.295),Vector3(0.052,0.018,0.022),Color("566c55"))
			_set.box(face+Vector3(px,-0.21+0.027*(i%3),0.315),Vector3(0.04,0.027,0.03),Color("b89254" if i%2 else "578574"))
		for i in 4:
			_set.box(face+Vector3(side*(0.78+i*0.028),0.14+i*0.027,0.10),Vector3(0.05,0.03,0.03),Color("a98a54"))
	for i in 27:
		var at:=Vector3(0.38+i*0.112,1.005,2.602)
		_set.box(at,Vector3(0.077,0.014,0.025),Color("9a8155"))
		_set.box(at+Vector3(0.031,0.02,0),Vector3(0.014,0.047,0.025),Color("9a8155"))
	# Thin uneven ledger edges, cinnabar seals, and individual shop-window lattice joints.
	for i in 9:
		_set.b(0.85,1.37+i*0.006,2.176,0.53-i%3*0.018,0.003,0.016,"9f885e")
	_set.b(2.64,1.34,2.23,0.050,0.007,0.054,"9c4940")
	for x in [3.68,4.47,5.43,6.39,7.18]:
		for y in [1.46,3.29,3.96]:
			_set.b(x,y,-1.996,0.21,0.064,0.072,"9b7950")
			_set.b(x,y,-1.986,0.061,0.20,0.071,"816244")
	for i in 12:
		var x:=1.26+0.13*i
		_set.b(x,1.353,1.85,0.045,0.019,0.085,"b69b6b" if i%3 else "714e3d")

const INSPECTION_POINTS := {
	"father":Vector3(0.42,2.36,-1.80),"cat":Vector3(3.47,1.38,1.96),"ticket":Vector3(2.50,1.35,2.18),
	"shop":Vector3(1.65,1.56,1.40),"display":Vector3(-0.68,2.05,-1.9),"board":Vector3(4.92,1.22,0.27)
}

func inspect_at(screen_point: Vector2) -> String:
	if not is_instance_valid(_camera):
		return ""
	var result := ""
	var best := INF
	for key: String in INSPECTION_POINTS:
		var pos: Vector3 = INSPECTION_POINTS[key]
		var pix := _camera.unproject_position(pos)
		var radius_m := 0.36 if key=="ticket" else 0.63
		var r := _camera.unproject_position(pos+Vector3.RIGHT*radius_m).distance_to(pix)
		var normalized := pix.distance_to(screen_point)/maxf(8.0,r)
		if normalized<1 and normalized<best:
			best=normalized
			result=key
	return result

func _family_counter() -> void:
	# Seated bronze father, the family tabby, and a relief token map of the neighbourhood.
	var at := Vector3(0.42,1.75,-1.8)
	for side in [-1,1]:
		_set.box(at+Vector3(side*0.13,0.16,0.04),Vector3(0.17,0.36,0.25),Color("6d826b"))
		_set.box(at+Vector3(side*0.26,0.48,0.08),Vector3(0.13,0.33,0.20),Color("968e65"))
	_set.box(at+Vector3.UP*0.45,Vector3(0.44,0.56,0.28),Color("6c8874"))
	_set.box(at+Vector3.UP*0.87,Vector3(0.33,0.31,0.28),Color("9c9e71"))
	_set.box(at+Vector3(0,0.9,0.16),Vector3(0.28,0.037,0.06),Color("5c665c"))
	var cat := Vector3(3.47,1.36,1.96)
	_set.box(cat+Vector3.DOWN*0.50,Vector3(0.61,0.85,0.56),Color("644c36"))
	_set.box(cat+Vector3.DOWN*0.06,Vector3(0.82,0.17,0.69),Color("94734d"))
	_set.box(cat+Vector3.UP*0.13,Vector3(0.55,0.31,0.30),Color("ac8b64"))
	_set.box(cat+Vector3(-0.18,0.31,0.08),Vector3(0.28,0.28,0.24),Color("c8a578"))
	for x in [-0.29,-0.08]:
		_set.box(cat+Vector3(x,0.49,0.06),Vector3(0.11,0.15,0.13),Color("ad8b62"))
		_set.box(cat+Vector3(x+0.02,0.35,0.21),Vector3(0.045,0.042,0.03),Color("334a43"))
	_set.box(cat+Vector3(0.30,0.27,-0.03),Vector3(0.13,0.37,0.12),Color("967450"))
	var board := Vector3(4.92,1.12,0.27)
	_set.box(board+Vector3.DOWN*0.51,Vector3(1.35,0.95,0.9),Color("5b4934"))
	_set.box(board,Vector3(1.98,0.13,1.46),Color("b89163"))
	_set.box(board+Vector3.UP*0.08,Vector3(1.87,0.05,1.37),Color("607f72"))
	for x in range(5):
		for z in range(3):
			var height := 0.08+0.07*((x*7+z)%4)
			_set.box(board+Vector3((x-2)*0.33,0.12+height*0.5,(z-1)*0.38),Vector3(0.19,height,0.21),Color("c0b090" if x!=3 else "af7562"))
