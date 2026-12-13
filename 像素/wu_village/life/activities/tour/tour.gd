extends "../site.gd"
## 旅客的身体由正式村庄持有，出工和回院在同一个节点上交接。
const Roster = preload("company_list.gd")
const Company = preload("../../classmates/company.gd")
const STAGES:=[preload("school_pass.gd"),preload("rain_tile.gd")]
var actors: Dictionary={}
var station: Dictionary={}
var spots_by_name: Dictionary={}
var scenes: Array=[]
var reacting: Dictionary={}
var shoulders: Dictionary={}
var watching: Dictionary={}

func build() -> void:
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
			watching[id]=actor.position
		else:
			host.people.passing.erase(id)
			watching.erase(id)

func spots() -> void:
	spots_by_name.clear()
	if host.locked!="" or not host.item().is_empty(): return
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
