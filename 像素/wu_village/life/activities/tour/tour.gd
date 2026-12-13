extends "../site.gd"
## 旅客的身体由正式村庄持有，出工和回院在同一个节点上交接。
const Roster = preload("company_list.gd")
const Company = preload("../../classmates/company.gd")
const STAGES:=[
	preload("school_pass.gd"),preload("rain_tile.gd"),
	preload("steam.gd"),preload("chimes.gd"),preload("cat_flap.gd"),
	preload("radio.gd"),preload("sniff.gd"),preload("powder.gd"),
]
var kit: Node3D
var actors: Dictionary={}
var station: Dictionary={}
var spots_by_name: Dictionary={}
var scenes: Array=[]
var reacting: Dictionary={}
var shoulders: Dictionary={}
var watching: Dictionary={}

func part(id: String,at: Vector3,angle:=0.0) -> MeshInstance3D:
	var mesh: MeshInstance3D=kit.get_node(id)
	mesh.position=at
	mesh.rotation=Vector3(0,angle,0)
	mesh.show()
	return mesh

func build() -> void:
	var movable:=preload("trips.glb").instantiate()
	add_child(movable)
	kit=movable.get_node("Excursion")
	for part_node in kit.get_children():
		part_node.hide()
		part_node.visibility_range_end=34.0
	for row in preload("grounds.gd").FURNITURE:
		Model.body(self,row[0]+Vector3.UP*row[1].y*0.5,row[1])
	host.eye.visitors=watching
	for id in Roster.GROUND:
		var place: Array=Roster.GROUND[id]
		var actor:=Company.make(self,id,place[0])
		actor.rotation.y=place[1]
		actors[id]=actor
		var h: float=Roster.HEIGHT[id]
		shoulders[id]=Model.body(actor,Vector3.UP*h*0.48,Vector3(0.41,h*0.93,0.41),8)
		host.people.passing[id]=actor.position
	for script in STAGES:
		var stage=script.new()
		add_child(stage)
		scenes.append(stage)
		for id in stage.IDS: station[id]=stage
		stage.setup(self,actors,data.get_or_add(stage.IDS[0],{}))

func yaw(id: String) -> float:
	return Roster.GROUND[id][1]

func approach(id: String) -> Vector3:
	return actors[id].position*Vector3(1,0,1)+Vector3.BACK.rotated(Vector3.UP,yaw(id))*1.59

func response(id: String,answer: int) -> void:
	reacting[id]=2.23
	if station.has(id): station[id].answer(id,answer)

func busy(id: String) -> bool:
	return station.has(id) and station[id].busy(id)

func action(id: String) -> String:
	if reacting.get(id,0.0)>0.0: return "react"
	if station.has(id): return station[id].action(id)
	return "idle"

func dining(id: String) -> bool:
	if not host.sites.has("home"): return false
	return host.sites.home.seats.curled.has(id)

func prepare_frame() -> void:
	station.N08.restore()

func tick(dt: float) -> void:
	for stage in scenes: stage.tick(dt)
	for id in actors:
		if reacting.has(id):
			reacting[id]-=dt
			if reacting[id]<=0.0: reacting.erase(id)
		var actor: Node3D=actors[id]
		var away:=dining(id)
		var ground: bool=not away and actor.visible and actor.position.y<0.74
		var on_road: bool=ground and (not station.has(id) or not station[id].rolling(id))
		shoulders[id].collision_layer=8 if on_road else 0
		if on_road:
			host.people.passing[id]=actor.position*Vector3(1,0,1)
		else:
			host.people.passing.erase(id)
		if ground and not busy(id): watching[id]=actor.position
		else: watching.erase(id)

func spots() -> void:
	spots_by_name.clear()
	if host.locked!="": return
	if not host.item().is_empty():
		if holds("steamer"): station.N01.spots()
		elif host.sites.pond.holds("cane"): station.N03.spots()
		return
	for stage in scenes: stage.spots()

func offer(stage,key: String,label: String,at: Vector3,radius: float,hint: String,rank:=0.0) -> void:
	if not close(at,14): return
	spots_by_name[key]=stage
	spot(key,label,at,radius,hint,rank)

func use(id: String,hold: bool) -> void:
	if not spots_by_name.has(id): return
	spots_by_name[id].use(id,hold)

func contact(id: String,action_name: String) -> void:
	if not host.sites.home.visit.seen(id): diary.meet(id,action_name)
	reacting[id]=1.7

func on_shift(next_day: bool) -> void:
	for stage in scenes: stage.shift(next_day)

func motion(v: Vector3,dt: float) -> Vector3:
	return station.N01.lift(v,dt)

func recall() -> void:
	if holds("steamer"): station.N01.return_basket()

func release_item(_throwing: bool) -> void:
	if holds("steamer"): station.N01.load_lid()

func keypress(k: int) -> bool:
	if k!=KEY_ESCAPE or not holds("steamer"): return false
	recall()
	return true
