extends "res://room404/player.gd"

const REACH_V4 := 2.75
const CONE := .965925826
var focus_filter:Callable
var light_query:Callable
var ghost_query:Callable

func _can_use(tag:String)->bool:
	return focus_filter.call(tag) if focus_filter.is_valid() else not GlobalState.prompt(tag).is_empty()

var _sweep := ShapeCast3D.new()
var _volume := SphereShape3D.new()

func _ready() -> void:
	super()
	_volume.radius = .25
	_sweep.shape = _volume
	_sweep.collision_mask = 8|16
	_sweep.collide_with_areas = true
	_sweep.enabled = false
	camera.add_child(_sweep)

func may_assist(direct: String, candidate: String) -> bool:
	return direct in ["","wall","floor","ceiling"] and candidate not in ["","boss_ally"]

## Assisted anchors can sit just outside a surface. Nothing else may
## intervene between the eye and the anchor, including a nearby wall.
func visible_contact(tag: String, anchor: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(camera.global_position, anchor, 1|4|8|16)
	ray.collide_with_areas = true
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.is_empty() or hit.collider.get_meta("tag","") == tag

## Use the closest raw physical hit, before the mobile assist sweep can move
## it onto a nearby object. Glass coordinates live on the television model.
func _on_glass(hit:Dictionary)->bool:
	if not hit:return false
	var body:Node3D=hit.collider
	if not body.has_meta("crt_glass") or body.global_basis.z.dot(hit.normal)<.99:return false
	var point:Vector3=body.get_parent_node_3d().to_local(hit.position)
	for pane:Rect2 in body.get_meta("crt_glass"):
		if pane.has_point(Vector2(point.x,point.y)):return true
	return false

func scan(points: Dictionary, mobile: bool) -> Dictionary:
	var eye: Vector3 = camera.global_position
	var forward: Vector3 = -camera.global_basis.z
	var query := PhysicsRayQueryParameters3D.create(eye, eye + forward*24.,1|4|8|16)
	query.collide_with_areas = true
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	var at: Vector3 = hit.get("position",eye+forward*24.)
	var depth: float = at.distance_to(eye)
	var tag: String = hit.collider.get_meta("tag","") if hit else ""
	var use: String = tag if depth<=REACH_V4 and _can_use(tag) else ""
	var fire_tag: String = tag
	var mark: String = tag
	var best: float = 1.001 if use else (CONE if mobile else .979)
	var fire_distance: float = 100.
	var revealing: bool = not light_query.call() if light_query.is_valid() else not PowerGridManager.circuits.light
	if mobile and tag in ["","wall","floor","ceiling"]:
		_sweep.target_position = Vector3.FORWARD * minf(23.,depth+.08)
		_sweep.force_shapecast_update()
		for i: int in _sweep.get_collision_count():
			var body: Object = _sweep.get_collider(i)
			var label: String = body.get_meta("tag","")
			if not may_assist(tag,label): continue
			var contact: Vector3 = _sweep.get_collision_point(i)
			if contact.distance_to(eye)<fire_distance and contact.distance_to(eye)<depth+.18:
				fire_tag = label
				fire_distance = contact.distance_to(eye)
				at = contact
	for key: String in points:
		var offset: Vector3 = points[key]-eye
		var along: float = offset.dot(forward)
		if along<0.01 or along>depth+.48 and key!=tag: continue
		var d: float = offset.length()
		var cosine: float = along/d
		var radial: float = (offset-forward*along).length()
		if d<=REACH_V4 and cosine>best and _can_use(key):
			best = cosine
			use = key
		if revealing and key.begins_with("T") and d<5.2 and radial<.42:
			mark = key
		if key=="tv" and cosine>.935 and tag in ["tv","wall",""]:
			mark = "tv"
		if tag.begins_with("boss_") or along>=fire_distance or radial>(.25 if mobile else .11): continue
		if not (key.begins_with("brick") or key in ["trash","notice","boss_meter","boss_abacus","boss_contract","boss_shadow","boss_mirror","boss_bell"]): continue
		fire_distance = along
		fire_tag = key
		at = points[key]
	if mark=="tv" and not _on_glass(hit):mark="tv_surround"
	if tag.begins_with("T") and (tag.length()==3):
		fire_tag = "wall"
	var item:String=tag if depth<=REACH_V4 else ""
	if use and (not item or item in ["wall","floor","ceiling","table","wardrobe","tv"]):item=use
	if fire_tag in ["trash","boss_contract","bed"] and depth<=REACH_V4+.25:item=fire_tag
	if tag=="boss_contract" and depth<=4.4:item=tag
	if depth<=REACH_V4 and tag in ["bed","mirror","altar"] and (ghost_query.call(tag) if ghost_query.is_valid() else GlobalState.s.ghosts.has(tag)):item=tag
	return {"use":use,"fire":fire_tag,"point":at,"mark":mark,"item":item}

func bearing(target: Vector3) -> float:
	var relative: Vector3 = global_basis.inverse()*(target-global_position)
	return atan2(relative.x,-relative.z)
