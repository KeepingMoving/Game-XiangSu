extends RefCounted
## 一次出手锁定一格。地块、耗时、产物由 Soil 判定，相机和手部分别检查遮挡。
const Soil=preload("soil.gd")
const Place=preload("stations.gd")
const Model=preload("../../scenery/shapes.gd")
const NONE=Vector2i(-1000,-1000)
var site
var host
var soil: Soil
var aim := NONE
var _pending := NONE
var _remain := 0.0
var _duration := 0.0
var _depth := 0
var _cool := 0.0
var _timer := 0.0
var _dust := 0.0
var _preview: Node3D
var _extent: Node3D
var _veins: Node3D
var _guide: Node3D
var _markers := 0.0

func _init(scene) -> void:
	site=scene
	host=scene.host
	soil=site.soil
	_preview=Model.root(site,Vector3.ZERO,"DigGrid")
	_extent=Model.root(_preview,Vector3.ZERO,"NineCells")
	_veins=Model.root(_preview,Vector3.ZERO,"Ore")
	for x in range(-1,2):
		for z in range(-1,2):
			var middle := x==0 and z==0
			var tile := Model.cube(_preview if middle else _extent,Vector3(x,0,z),Vector3(0.93,0.03,0.93),"ffe37e" if middle else "e6ae4f",0.45,0.39)
			tile.set_meta("offset",Vector2i(x,z))
	for i in 3: Model.cube(_veins,Vector3(-0.28+i*0.28,0.1,0.07*(i%2)),Vector3(0.085,0.16,0.085),"8defff",0.49)
	_preview.hide()
	_guide=Model.cube(_preview,Vector3.UP*0.45,Vector3.ONE*0.95,"79f8c3",0.35,0.19)
	_guide.hide()

func spots() -> void:
	if not host.item().is_empty(): return
	for row in [["slope",Place.STAND],["shoal",Place.BANK],["crater",Place.PIT_SPADE]]:
		site.spot("spade_"+row[0],"借破铁锹",row[1]+Vector3.UP*0.69,0.51,"左键挖土，右键垫回去。每处每天前六锹有收成。")

func equip(tool: String) -> bool:
	if not Soil.TOOLS.has(tool) or tool=="A06": return false
	if tool!="破铁锹" and not host.diary.state.owned.has(tool): return false
	if host.locked!="" or not host.item().is_empty() and not site.holds("spade"): return false
	if site.holds("spade"): stow()
	if tool=="破铁锹": host.diary.state.owned[tool]=1
	var title: String=site.Catalog.GOODS[tool][0] if site.Catalog.GOODS.has(tool) else tool
	if not site.take("spade",title,"",{"tool":tool}): return false
	site.say(title+"    左键挖一锹，短按右键垫一格，R 收起。","click")
	return true

func stroke() -> float:
	return 1.0-_remain/_duration if _remain>0.0 else 0.0

func cancel() -> void:
	_remain=0
	_pending=NONE
	_preview.hide()

func stow() -> void:
	cancel()
	if site.holds("spade"): host.drop()

func _pick() -> Vector2i:
	var hit: Vector3=host.eye.cursor_at(host.cursor)
	# 第三人称看进窄土坑时，先撞到的是远侧壁；取射线碰撞前一毫米所在的空格。
	var c:=Soil.cell(hit-host.eye.project_ray_normal(host.cursor)*0.001)
	if soil.zone(c)=="": return NONE
	var gap:=hit.y+soil.depth(c)
	if gap< -0.08 or gap>1.02: return NONE
	if not _reach(c): return NONE
	return c

func _reach(c: Vector2i) -> bool:
	var hand: Vector3=host.feet+Vector3.UP*1.18
	var p:=Vector3(c.x+0.5,0.03-soil.depth(c),c.y+0.5)
	return hand.distance_squared_to(p)<9.0 and host.focus.clear_line(hand,p)

func _bodies() -> Array:
	var list := []
	for person in host.people.all.values(): list.append(person.p)
	list.append(host.sites.square.cat.global_position)
	list.append(host.sites.pond.dog.data.at)
	if host.sites.has("home"):
		for actor in host.sites.home.seats.guest.values(): list.append(actor.global_position)
	var skills: Dictionary=host.sites.skills.data
	if skills.roll>0: list.append(skills.roll_at)
	return list

func fill() -> bool:
	if _remain>0 or _cool>0: return true
	var c := _pick()
	if c==NONE: return false
	if not soil.fill(c,host.feet,_bodies()):
		_markers=3.0 if soil.data.blocks.size()>=Soil.LIMIT else 0.0
		site.say("垫块都压着东西。先挪开，再拆上层标记块。" if _markers>0 else "这里有人，先腾出空位。","knock")
		return true
	var key:=soil.zone(c)
	site.ground.rebuild(key)
	if soil.reclaimed!="" and soil.reclaimed!=key: site.ground.rebuild(soil.reclaimed)
	_cool=0.17
	host.audio.play_cue("drop")
	host.diary.save()
	return true

func strike() -> bool:
	if _remain>0: return true
	var c:=_pick()
	if c==NONE:
		site.say("刚刷的大白墙！只挖红薯坡、坑北松土和浅滩。","knock")
		return true
	_pending=c
	_depth=soil.depth(c)
	_duration=Soil.TOOLS[host.item().tool][2]
	_remain=_duration
	host.gesture("sweep",_duration)
	host.audio.play_cue("ratchet")
	return true

func surface_at(pos: Vector3) -> float:
	var c:=Soil.cell(pos)
	return float(-soil.depth(c)) if soil.zone(c)!="" else 0.0

func can_impact(pos: Vector3) -> bool:
	var c:=Soil.cell(pos)
	var name:=soil.zone(c)
	return name!="" and soil.depth(c)<Soil.BOTTOM[name] and absf(host.feet.y+soil.depth(c))<=2.0

func impact(pos: Vector3) -> void:
	var c:=Soil.cell(pos)
	if soil.zone(c)!="" and absf(pos.y+soil.depth(c))<0.12: _mine(c,"A06")

func _mine(c: Vector2i,tool: String) -> void:
	var surface := soil.depth(c)
	var result:=soil.dig(c,tool)
	if result.is_empty():
		site.say("到底了。试试旁边的格子。","knock")
		return
	site.ground.rebuild(soil.zone(c))
	site.view.dust.position=Vector3(c.x+0.5,-surface,c.y+0.5)
	_dust=0.39
	if tool=="A06":
		host.audio.play_cue("drop")
		return
	var text: String="翻开 %d 格土"%result.count
	if result.amount>0: text+="    "+result.loot+" ×%d"%result.amount
	if result.gift: text+="    任务薯 +1"
	site.say(text,"accept" if result.amount>0 else "drop",2.7)
	if result.gift and soil.data.gifts==3 and not site.data.active:
		site._intro()
		host.guide.track("陨石坑",Place.RING)
	host.diary.save()

func refresh() -> void:
	for area in soil.refresh(host.feet): site.ground.rebuild(area)

func _grid() -> void:
	aim=_pending if _pending!=NONE else _pick()
	_preview.visible=aim!=NONE
	if aim==NONE: return
	var key:=soil.zone(aim)
	var d:=soil.depth(aim)
	var tool: String=host.item().tool
	_preview.position=Vector3(aim.x+0.5,-d+0.052,aim.y+0.5)
	_extent.visible=tool!="破铁锹"
	_veins.visible=tool=="T07" and d<Soil.BOTTOM[key]
	if _extent.visible:
		for tile in _extent.get_children():
			var c: Vector2i=aim+tile.get_meta("offset")
			tile.visible=soil.zone(c)==key and soil.depth(c)==d
	_guide.visible=host.press.code==MOUSE_BUTTON_RIGHT and soil.can_fill(aim,host.feet,_bodies())
	var surface := "第 %d 层"%mini(d+1,Soil.BOTTOM[key]) if d>=Soil.start(key) else "垫高 %d 米"%(Soil.start(key)-d)
	var hint := surface+"    左键 挖    右键 垫    R 收"
	if tool=="T07" and d>=Soil.start(key): hint=("红薯土" if d<4 else ("零件矿脉" if d<10 else "星砂矿脉"))+"   "+hint
	host.hud.hint=hint

func tick(dt: float) -> void:
	_timer+=dt
	if _timer>=0.29:
		_timer=0.0
		refresh()
	_markers=maxf(0.0,_markers-dt)
	_cool=maxf(0.0,_cool-dt)
	if _dust>0:
		_dust=maxf(0.0,_dust-dt)
		var f := 1.0-_dust/0.39
		site.view.dust.visible=_dust>0
		for i in 9:
			var mote: Node3D=site.view.dust.get_child(i)
			mote.position=Vector3(cos(i*2.03)*f*0.43,sin(f*PI)*(0.34+0.09*(i%5)),sin(i*2.03)*f*0.43)
			mote.scale=Vector3.ONE*(1.03-f)
	if not site.holds("spade"):
		if _pending!=NONE: cancel()
		_preview.hide()
		return
	if _remain>0:
		_remain=maxf(0.0,_remain-dt)
		if _remain<0.000001:
			if soil.depth(_pending)==_depth and _reach(_pending): _mine(_pending,host.item().tool)
			cancel()
	_grid()

func overlay(hud) -> void:
	if _markers>0 and site.holds("spade"):
		for cell: Vector3i in soil.data.blocks:
			if cell+Vector3i.UP in soil.data.blocks: continue
			var pos:=Vector3(cell)+Vector3(0.5,1.05,0.5)
			if site.close(pos,10) and host.eye.visible_at(pos) and host.focus.clear_line(host.eye.position,pos): hud.draw_arc(host.eye.screen(pos),12,0,TAU,20,hud.Yellow,2)
	if _remain>0:
		var p: Vector2=host.eye.screen(_preview.position)
		hud.draw_arc(p,20,-PI/2,-PI/2+TAU*stroke(),36,hud.Yellow,4)
