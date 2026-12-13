extends Node3D
## All coordinates below are visual only. Supper owns item state and receiver positions.
const Supper := preload("../rules/supper.gd")
const Bowl := preload("bowl.gd")
const Host := preload("host.gd")
const Part := preload("../../actors/voxel_part.gd")

const VIEW_PROBES := [Vector3(0,0.65,0),Vector3(0,1.46,0),Vector3(0,2.10,0)]

var whale := preload("cloud_guest.gd").new()
var cat := preload("you.gd").new()
var leaf := preload("leaf.gd").new()
var lift := preload("steel_lift.gd").new()
var cook := Host.new(Host.Role.COOK)
var uncle := Host.new(Host.Role.UNCLE)
var visitor := Host.new(Host.Role.GUEST)
var bowls: Array[Bowl] = []
var _table := Node3D.new()
var _clock := 0.0
var _cover: Array = []
var _normal := {}
var _mist := StandardMaterial3D.new()
var _behind: Array[bool] = []


func _ready() -> void:
	for node in [whale,cat,leaf,lift,cook,uncle,visitor,_table]:
		add_child(node)
	for i in 3:
		var dish := Bowl.new()
		add_child(dish)
		dish.name = ["Low","Roof","Whale"][i]
		bowls.append(dish)
	whale.name = "CloudWhale"
	cat.name = "Pomelo"
	leaf.name = "Leaf"
	lift.name = "SteelLift"
	cook.name = "Cook"
	uncle.name = "Uncle"
	visitor.name = "Visitor"
	_table.name = "LowTable"
	_table_model()
	cook.position = Supper.COOK
	cook.rotation.y = PI
	visitor.position = Supper.GUEST
	visitor.rotation.y = -1.88
	uncle.position = Supper.UNCLE
	uncle.rotation.y = -2.77
	lift.position = Supper.LIFT
	_mist.vertex_color_use_as_albedo = true
	_mist.vertex_color_is_srgb = true
	_mist.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mist.albedo_color = Color(1,1,1,0.025)
	_cover.append(lift.find_children("*","MeshInstance3D",true,false))
	_cover.append(_table.find_children("*","MeshInstance3D",true,false) + bowls[0].find_children("*","MeshInstance3D",true,false))
	for part in [cat,leaf,whale,bowls[2],bowls[1],cook,uncle,visitor]:
		_cover.append(part.find_children("*","MeshInstance3D",true,false))
	for group in _cover:
		_behind.append(false)
		for mesh in group:
			_normal[mesh] = mesh.material_override


func _reveal_player(index: int, on: bool) -> void:
	if _behind[index] == on:
		return
	_behind[index] = on
	for mesh in _cover[index]:
		mesh.material_override = _mist if on else _normal[mesh]
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if on else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


# Only the scene's real camera can tell which objects obstruct a rotating view.
# Test short world-space segments to the player's feet, face and carried item.
func _occlusion(feet: Vector3, height: float, holding: bool) -> void:
	var camera := get_viewport().get_camera_3d()
	var target := feet + Vector3.UP * height
	var starts := PackedVector3Array()
	var ends := PackedVector3Array()
	for offset: Vector3 in VIEW_PROBES:
		var at := target + offset
		var eye := at + Vector3(0,15,20)
		if camera:
			eye = to_local(camera.project_ray_origin(camera.unproject_position(to_global(at))))
		starts.append(eye)
		ends.append(at)
	_reveal_player(0,height < 2.7 and _between(starts,ends,lift.position+Vector3(-0.42,1.40,0),Vector3(2.02,1.37,0.78)))
	_reveal_player(1,_between(starts,ends,_table.position+Vector3.UP*0.87,Vector3(1.42,0.83,1.42)))
	_reveal_player(2,not holding and _between(starts,ends,cat.position+Vector3.UP*0.67,Vector3(0.83,0.60,0.48)))
	_reveal_player(3,_between(starts,ends,leaf.position+Vector3.UP*0.47,Vector3(0.53,0.43,0.46)))
	_reveal_player(4,_between(starts,ends,whale.position+Vector3(2.60,0,-1.39),Vector3(1.84,1.0,0.94)))
	for i in 2:
		var dish := bowls[2-i]
		_reveal_player(5+i,_between(starts,ends,dish.position,Vector3(dish.rim.scale.x,0.42,dish.rim.scale.x)))
	var index := 7
	for host: Node3D in [cook,uncle]:
		_reveal_player(index,_between(starts,ends,host.position+Vector3.UP*0.93,Vector3(0.41,0.92,0.41)))
		index += 1
	# Supper.GUEST marks the seat, with the shoes hanging below and east of it.
	_reveal_player(index,_between(starts,ends,visitor.position+Vector3(0.20,0.62,0.04),Vector3(0.59,0.90,0.52)))


func _between(starts: PackedVector3Array, ends: PackedVector3Array, center: Vector3, half: Vector3) -> bool:
	var box := AABB(center-half,half*2)
	for i in ends.size():
		if box.intersects_segment(starts[i],ends[i]) != null:
			return true
	return false


func _table_model() -> void:
	var table := Part.new(_table,"Table")
	table.box(0,89,0,258,21,165,"a7381f")
	table.box(0,89,0,165,21,258,"a7381f")
	table.box(0,89,0,218,21,218,"bf3e1f")
	table.box(0,100,0,253,8,163,"fb5922")
	table.box(0,100,0,163,8,253,"fb5922")
	table.box(0,100,0,213,8,213,"f66523")
	table.box(0,53,0,68,91,68,"8d3a21")
	table.box(0,8,0,124,15,124,"73301e")
	for i in [-1,1]:
		for z in [-1,1]:
			var x: int = 87*i
			var y: int = 135*z
			table.box(x,53,y,45,13,44,"f34d27")
			for j in [-1,1]:
				table.box(x+j*15,25,y,9,51,30,"8d3a21")
	Part.finish(_table)


func sync(game, player: Vector3, lift_height: float, delta: float) -> void:
	_clock += delta
	for i in 3:
		bowls[i].display(game.bowls[i],game.radius(i),game.wide,game.served[i],delta)
	whale.position = game.bowls[2]
	whale.move(_clock,game.pause_left > 0)
	leaf.position = game.leaf
	leaf.move(_clock,delta)
	lift.raise_to(lift_height)
	cat.follow(game,_clock,delta)
	_table.position = game.bowls[0] - Vector3.UP * 1.42
	_occlusion(player,lift_height,game.mode == "cat")
	var attention: Vector3 = game.ball if game.mode != "ready" else player
	for host in [cook,uncle,visitor]:
		var look: Vector3 = attention if host.position.distance_squared_to(attention) < 64.0 else host.position - host.basis.z
		host.pose(_clock,delta,to_global(look))


func react(event: Dictionary) -> void:
	if event.get("type","") == "bounce":
		leaf.laugh()
