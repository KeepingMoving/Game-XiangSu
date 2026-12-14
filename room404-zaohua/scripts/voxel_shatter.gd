extends Node3D
## Only active rigid bodies participate in physics. Retired cubes are reused FIFO.
const COLORS := ["C92A2A","7C482B","B87D4B","E6DEC8","D4A750","2E5873","FF55CC","26E070"]
var _pool: Array[RigidBody3D] = []
var _ttl: PackedFloat32Array
var _meshes: Array[BoxMesh] = []
var _shape := BoxShape3D.new()
var _cursor: int = 0
var _beam := MeshInstance3D.new()
var _beam_time: float = 0
var _glow := StandardMaterial3D.new()

func _ready() -> void:
	_shape.size = Vector3.ONE*.082
	for hex: String in COLORS:
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(hex)
		paint.roughness = .69
		var box := BoxMesh.new()
		box.material = paint
		box.size = _shape.size
		_meshes.append(box)
	var ray := BoxMesh.new()
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ray.material = _glow
	_beam.mesh = ray
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam)
	_beam.hide()

func _add_piece() -> void:
	var body := RigidBody3D.new()
	body.collision_mask = 1
	body.collision_layer = 32
	body.mass = .1
	body.can_sleep = true
	body.physics_material_override = PhysicsMaterial.new()
	body.physics_material_override.bounce = .34
	var hit := CollisionShape3D.new()
	hit.shape = _shape
	body.add_child(hit)
	var box := MeshInstance3D.new()
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(box)
	add_child(body)
	_pool.append(body)
	_ttl.append(0.)

func beam(from: Vector3, to: Vector3, gold: bool) -> void:
	if from.distance_squared_to(to)<.001: return
	_beam_time = .08
	_glow.albedo_color = Color("FFD27D") if gold else Color("90eaff")
	_beam.position = (to+from)*.5
	_beam.look_at(to,Vector3.RIGHT if absf((to-from).normalized().y)>.97 else Vector3.UP)
	_beam.scale = Vector3(.026,.026,from.distance_to(to))
	_beam.show()

func burst(at: Vector3, count: int, style: String) -> void:
	var cap: int = 120 if DeviceAdapter.is_mobile else 280
	var base: int = 0
	match style:
		"wall","contract": base=2
		"brick","table","bed","mirror": base=1
		"boss": base=4
		"trash": base=6
	var wide: bool = style=="contract" or style=="wall"
	for i: int in count:
		var index: int = _cursor%cap
		_cursor = (index+1)%cap
		if index>=_pool.size(): _add_piece()
		var body: RigidBody3D = _pool[index]
		var visual: MeshInstance3D = body.get_child(1)
		visual.mesh = _meshes[(base+randi_range(0,2))%_meshes.size()]
		visual.scale = Vector3.ONE*randf_range(.66,1.24)
		body.freeze = false
		body.sleeping = false
		body.collision_layer = 32
		body.collision_mask = 1
		body.show()
		var offset := Vector3(randf_range(-1,1),randf_range(-1,1),randf_range(-1,1))
		var bounds: Vector3 = Vector3(.18,1.26,1.44) if style=="wall" else Vector3(1.62,1.24,.17)
		body.position = at+offset*(bounds if wide else Vector3(.36,.27,.23))
		body.linear_velocity = offset.normalized()*randf_range(2.5,6.5)+Vector3.UP*2.
		body.angular_velocity = offset*12.
		_ttl[index] = 2.5

func reset() -> void:
	for i: int in _pool.size():
		_retire(i)
	_cursor = 0
	_beam.hide()

func _retire(i: int) -> void:
	_ttl[i] = 0
	var piece: RigidBody3D = _pool[i]
	piece.hide()
	piece.freeze = true
	piece.collision_layer = 0
	piece.collision_mask = 0

func advance(dt: float) -> void:
	if _beam_time>0:
		_beam_time-=dt
		_beam.visible = _beam_time>0
	for i: int in _pool.size():
		if _ttl[i]<=0: continue
		_ttl[i] -= dt
		if _ttl[i]<=0:
			_retire(i)
		elif _ttl[i]<.42:
			_pool[i].get_child(1).scale = Vector3.ONE*(_ttl[i]/.42)
