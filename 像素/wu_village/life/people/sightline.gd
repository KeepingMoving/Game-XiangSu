extends RefCounted
## 与角色骨骼、触发和瞄准解耦。只在第三人称时为选中的物件让出视线。
var material:=ShaderMaterial.new()
var silhouette: Array[MeshInstance3D]=[]
var original: Array[Material]=[]
var active:=false
var _k:=0.0

func _init(actor: Node3D) -> void:
	material.shader=preload("sightline.gdshader")
	for mesh: MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
		if mesh.name==&"ContactShadow" or not mesh.mesh: continue
		var paint:=mesh.mesh.surface_get_material(0) as BaseMaterial3D
		if not paint or not paint.vertex_color_use_as_albedo: continue
		silhouette.append(mesh)
		original.append(mesh.material_override)

func _refresh(show: bool) -> void:
	if show==active: return
	active=show
	for i in silhouette.size():
		silhouette[i].material_override=material if show else original[i]

func restore() -> void:
	_k=0.0
	_refresh(false)

func tick(host,dt: float) -> void:
	var eye=host.eye
	var focus=host.focus
	var valid: bool=eye.mode=="third" and not eye.in_wall and not host.photo
	var possible: bool=valid and host.locked=="" and not host.dragging and focus.revealed() and focus.spots.has(focus.target)
	if possible:
		var target: Dictionary=focus.spots[focus.target]
		var hit: Vector3=target.p
		var from: Vector3=eye.position
		var bottom: Vector3=host.feet+Vector3.UP*0.62
		var top:=bottom+Vector3.UP*0.94
		var line:=Geometry3D.get_closest_points_between_segments(from,hit,bottom,top)
		var separation: float=line[0].distance_to(line[1])
		var near: bool=separation<0.55 and from.distance_to(line[0])<from.distance_to(hit)-0.18
		possible=near
	_k=move_toward(_k,0.82 if possible else 0.0,dt*8.5) if valid else 0.0
	_refresh(_k>0.0)
	if active: material.set_shader_parameter("amount",_k)
