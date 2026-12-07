extends RefCounted
## One coloured cube batch per rigid limb. Dimensions and centres are in authoring voxels.
var _step: float
var _poses: Array[Transform3D] = []
var _tints: Array[Color] = []
static var _cube: BoxMesh

func _init(voxel_size := 0.04) -> void:
	_step = voxel_size

func piece(x: float,y: float,z: float,w: float,h: float,d: float,tint: Color) -> void:
	var size := Vector3(w,h,d)*_step
	_poses.append(Transform3D(Basis.from_scale(size), Vector3(x,y,z)*_step))
	_tints.append(tint)

func attach(parent: Node3D, title: String) -> void:
	if _poses.is_empty(): return
	if _cube == null:
		var finish := StandardMaterial3D.new()
		finish.vertex_color_use_as_albedo = true
		finish.vertex_color_is_srgb = true
		finish.roughness = 0.83
		_cube = BoxMesh.new()
		_cube.material = finish
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = _cube
	batch.instance_count = _poses.size()
	for i in _poses.size():
		batch.set_instance_transform(i,_poses[i])
		batch.set_instance_color(i,_tints[i])
	var rendered := MultiMeshInstance3D.new()
	rendered.name = title
	rendered.multimesh = batch
	parent.add_child(rendered)
