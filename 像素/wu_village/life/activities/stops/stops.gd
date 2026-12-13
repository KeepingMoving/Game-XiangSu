extends "../site.gd"
## 站牌手动点亮。足迹和车票分开，经过一个地点不会把它变成目的站。
const Ticket = preload("ticket.gd")
const NORTH:=13
const SECONDS:=3.0
# 从各站沿路侧退开。保留原来的落脚点、店门、晒绳和钓台主通道。
const OFFSET := [
	Vector2(-1.62,1.28),Vector2(-1.13,1.68),Vector2(-1.52,1.27),Vector2(-1.33,-0.85),
	Vector2(0.89,-1.42),Vector2(-1.62,0.42),Vector2(-1.69,-0.45),Vector2(-1.78,0.42),
	Vector2(-1.53,1.0),Vector2(1.83,0.84),Vector2(0.44,1.66),Vector2(0.86,1.48),
	Vector2(-1.43,0.74),Vector2(1.61,-1.10),Vector2(-1.81,-0.13)
]
var pins: Array[Node3D]=[]
var line: int=-1
var rolling:=0.0
var card: Ticket
var stops: Array

func initial() -> Dictionary:
	return {"lit":{}}

func build() -> void:
	stops=host.guide.STOPS
	for i in stops.size():
		if i==NORTH:
			pins.append(null)
			continue
		var pole:=Model.blocks(self,point(i),"Stop%02d"%i,[
			[0,-192,0,23,12,19,"776854"],[0,-98,0,7,196,7,"845034"],
			[0,-47,0,8,7,8,"f6d581"],[0,-38,0,8,8,8,"c54d26"],
			[0,0,0,55,32,9,"133f3e"],[0,1,1,51,27,9,"57927f"],
			[0,18,0,63,5,17,"264c44"],[0,22,0,54,5,13,"31635d"],
			[-13,2,6,17,10,3,"faedce"],[-13,6,7,12,3,3,"2c4941"],
			[-18,-4,6,5,6,3,"1c3632"],[-8,-4,6,5,6,3,"1c3632"]])
		pole.rotation.y=atan2(-OFFSET[i].x,-OFFSET[i].y)
		var number:=Model.label(pole,Vector3(0.10,0.014,0.067),"%02d"%(i+1),"fff0c6",0.17)
		number.billboard=BaseMaterial3D.BILLBOARD_DISABLED
		number.outline_size=0
		number.visibility_range_begin=0.1
		var lamp:=Model.cube(pole,Vector3(0,0.285,0),Vector3(0.11,0.085,0.11),"ffd577",1.5)
		lamp.name="Lit"
		lamp.visible=lit(i)
		pins.append(pole)

func point(i: int) -> Vector3:
	if i==NORTH: return host.sites.market.STATION
	return stops[i][1]+Vector3(OFFSET[i].x,1.98,OFFSET[i].y)

func spots() -> void:
	if host.locked!="" or not host.item().is_empty(): return
	for i in stops.size():
		if i==NORTH or not close(point(i),4.5): continue
		spot("stop_%d"%i,"搭折路车" if lit(i) else "摸站牌 · "+stops[i][0],point(i),0.34,"先走过，回头就能坐车来。",-0.17)

func use(id: String,_hold: bool) -> void:
	touch(id.get_slice("_",1).to_int())

func lit(i: int) -> bool:
	return data.lit.has(i)

func touch(i: int) -> void:
	if i<0 or i>=stops.size() or not close(point(i),3.25): return
	var first:=not lit(i)
	var prior: bool=diary.state.visits.has(i)
	if first:
		data.lit[i]=true
		diary.state.visits[i]=true
		if diary.save()!=OK:
			data.lit.erase(i)
			if not prior: diary.state.visits.erase(i)
			say("车票没盖上章，请再摸一下。")
			return
		if pins[i]: pins[i].get_node("Lit").show()
		host.audio.play_cue("ratchet")
	host.guide.map(("点亮了"+stops[i][0]+"。换一站试试。" if data.lit.size()>1 else "第一站点亮了。走到另一站再摸摸站牌，就能免费坐回来。") if first else "")

func nearest() -> int:
	var dist:=2.75
	var chosen:=-1
	for i in data.lit:
		var radius: float = Vector2(host.feet.x-point(i).x,host.feet.z-point(i).z).length()
		if radius>=dist or absf(host.feet.y)>0.5: continue
		if host.focus.clear_line(host.feet+Vector3.UP*1.35,point(i)):
			dist=radius
			chosen=i
	return chosen

func allowed(i: int) -> bool:
	if not lit(i) or host.sites.doors.occupied or host.sites.crater.underground(): return false
	return nearest()>=0 or diary.state.owned.has("T09")

func board(i: int) -> void:
	if line>=0 or not allowed(i): return
	if not host.guide.clear_hands(): return
	var here:=nearest()
	if here==i:
		host.ui.dismiss()
		say("已经在"+stops[i][0]+"了。")
		return
	line=i
	rolling=0.0
	card=Ticket.new()
	card.setup(stops[here][0] if here>=0 else "路边招手",stops[i][0],i+1)
	host.controls.clear()
	host.ui.show_page("fold","吴慢慢   /   折路班车","路正对折，扶好帽子。

开往   "+stops[i][0]+"

"+stops[i][2]+"。",[
		["这就到站",arrive]],"空格、回车或点按跳过   ·   三秒到站",Callable(),card,false)
	host.audio.play_cue("ratchet")

func roll(dt: float) -> void:
	if line<0 or host.ui.page!="fold" or not host.foreground: return
	rolling+=dt
	card.fraction=minf(1,rolling/SECONDS)
	card.queue_redraw()
	if rolling+0.000001>=SECONDS: arrive()

func arrive() -> void:
	if line<0 or host.ui.page!="fold" or not host.foreground: return
	var to:=line
	line=-1
	card=null
	if not allowed(to):
		host.ui.dismiss()
		say("站台收了，稍后再来。")
		return
	host.guide.travel(stops[to][1],stops[to][0])

func safe_arrival(p: Vector3) -> Vector3:
	var avoid: Array=host.people.passing.values()
	for r in host.people.all.values(): avoid.append(r.p)
	for actor: Node3D in host.sites.home.seats.guest.values():
		if actor.is_visible_in_tree() and absf(actor.global_position.y)<1.65:
			avoid.append(actor.global_position*Vector3(1,0,1))
	var market=host.sites.market
	avoid.append(host.sites.pond.dog.data.at)
	var teacher=host.sites.lesson.guest
	if teacher and teacher.is_visible_in_tree(): avoid.append(teacher.global_position)
	if market.goose.visible: avoid.append(market.goose.global_position)
	if market.basket.visible: avoid.append(market.basket.global_position)
	# 车把与车尾都要让开。所选目的地不牵动车上的人和物。
	for z in [-1.09,0.0,1.09]:
		avoid.append(market.bike.to_global(Vector3(0,0,z)))
	for i in pins.size(): avoid.append(point(i)*Vector3(1,0,1))
	for placed: Vector3 in avoid:
		if p.distance_squared_to(placed)<0.92: return host.paths.near(p,avoid,1.06)
	return p
