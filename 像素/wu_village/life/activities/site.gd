extends Node3D
## 场地只写自己在 world 中的一页，跨场交接统一向入口提出。
const Model = preload("../scenery/shapes.gd")
const Trail = preload("../domain/trail.gd")
const Catalog = preload("../domain/catalog.gd")
var host
var diary
var data: Dictionary
var code: String

func setup(scene,key: String) -> void:
	host = scene
	diary = host.diary
	code = key
	if not diary.state.world.has(code): diary.state.world[code] = initial()
	data = diary.state.world[code]
	build()

func initial() -> Dictionary:
	return {}

func build() -> void:
	pass

func tick(_dt: float) -> void:
	pass

func spots() -> void:
	pass

func on_shift(_new_day: bool) -> void:
	pass

func use(_id: String,_hold: bool) -> void:
	pass

func keypress(_key: int) -> bool:
	return false

func release_item(_throwing: bool) -> void:
	pass

func recall() -> void:
	pass

func cancelled() -> void:
	pass

func leaving() -> void:
	pass

func spot(id: String,verb: String,p: Vector3,radius:=0.36,hint:="",rank:=0.0) -> void:
	if host.feet.distance_squared_to(p)<202:
		host.focus.offer(code,id,verb,p,radius,hint,rank)

func close(p: Vector3,distance: float) -> bool:
	return host.feet.distance_squared_to(p)<distance*distance

func say(copy: String,cue:="click",duration:=3.6) -> void:
	host.tell(copy,cue,duration)

func take(id: String,title: String,uid:="",other: Dictionary={}) -> bool:
	return host.take(code,id,title,uid,other)

func holds(id: String) -> bool:
	return host.item().get("id","")==id

func mark(event: String,story: String,line: String,stamps: Array=[],method:="",change:=Callable(),proof: Array=[],landmark:="") -> bool:
	return host.outcome(event,story,line,stamps,method,change,proof,landmark)
