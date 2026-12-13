extends "site.gd"
const Person = preload("../people/person.gd")
const Pomelo = preload("../companions/pomelo.gd")
const SEAT := Vector3(6,0,4)
const TREE := Vector3(3.1,0,2.5)
var corner
var cat
var reader
var seeds
var time := 0.0
var roll := 0.0
var page := 0.0
var press := 0.0
var pull := 0.0
var _paw
var _tags := []
var _newspaper

func initial() -> Dictionary:
	return {"paper":0,"rim":0,"nest":0,"press":false,"cat_home":"nest","cat_at":Vector3.ZERO,
		"discovered":false,"saw":false,"auto":false,"corner":false,"early":true}

func build() -> void:
	corner = Person.empty_seat()
	add_child(corner)
	corner.position = SEAT
	host.eye.reading_at=SEAT+Vector3.UP*1.26
	corner.rotation.y = PI
	cat = Pomelo.new()
	add_child(cat)
	_paw = Model.blocks(cat,Vector3(0.3,0.32,0.4),"Claw",[
		[0,0,0,19,14,35,"badb2c"],[0,2,17,16,13,9,"f8eea4"],[0,1,22,7,7,2,"f39069"]])
	seeds = Model.blocks(self,Vector3(4.35,0.1,5.3),"Seed",[
		[0,0,0,16,13,19,"c78534"],[-1,6,0,15,5,12,"efc44a"],[4,11,0,6,9,4,"6b8632"]])
	_newspaper = Model.blocks(self,Vector3(2.7,2.9,1.6),"FlyingPage",[
		[0,0,0,46,3,33,"f3daa7"],[0,2,9,38,1,6,"a5311f"],[0,2,-1,32,1,4,"866d4c"]])
	_newspaper.rotation.x = 0.68
	for i in 3:
		var tag := Model.blocks(self,TREE+Vector3((i-1)*0.41,0.3,0),"Charm",[
			[0,36,0,27,62,6,"975622"],[0,36,4,23,54,3,"ebbf76"],[0,72,0,3,20,3,"b0231d"],
			[0,2,0,7,19,3,"d63827"],[0,32,6,12,20,1,"a63221"]])
		Model.label(tag,Vector3(0,0.33,0.08),["借","云","鸡"][i],"fff4d6",0.18)
		_tags.append(tag)
	Model.span(self,TREE+Vector3(-0.72,1.34,0),TREE+Vector3(0.72,1.34,0),0.06,"a37b45")
	for x in [-0.73,0.73]: Model.cube(self,TREE+Vector3(x,0.66,0),Vector3(0.08,1.32,0.08),"7c4d2d")
	tick(0)

func _holding() -> bool:
	var r: Dictionary = host.people.all[1]
	return r.act=="read" and r.p.distance_to(SEAT)<0.08

func tick(dt: float) -> void:
	time += dt
	var held := _holding()
	corner.visible = not held
	reader = host.sites.people.actors[1] if held else corner
	if not data.saw and diary.state.elapsed>90 and not data.auto and held:
		data.auto = true
		page = 1
		press = 1
	_newspaper.visible = data.auto
	var tease: bool = data.early and not data.saw and held
	roll = move_toward(roll,0.0,dt*0.09)
	page = move_toward(page,0.0,dt*0.92)
	press = move_toward(press,0.0,dt*0.6)
	pull = move_toward(pull,0.0,dt*1.32)
	var wave: float = 0.06+0.06*sin(time*4.5) if tease and time>8 else 0.0
	var foot: float = maxf(press,0.52 if tease and time>20 else 0.0)
	reader.set_reading(roll,maxf(page,wave),foot)
	reader.set_curtain(pull)
	var nesting: bool = data.cat_home=="nest"
	cat.visible = data.cat_home!="off"
	cat.position = reader.socket("nest").global_position if nesting else data.cat_at
	cat.position.y += 0.017+sin(time*3.4)*0.011
	cat.scale = Vector3.ONE*(0.51 if nesting else 0.79)
	var serving := _serving_at()
	cat.rotation.y = host.eye.yaw if serving.is_finite() else cos(time*1.4)*0.13
	var asleep: bool = (nesting and pull<0.06) or data.cat_home in ["quiet","box"]
	cat.move(time,serving.is_finite(),asleep)
	if serving.is_finite(): cat.position += serving-cat.mouth.global_position
	_paw.visible = pull>0.06
	_paw.position.z = 0.45+0.5*sin(PI*pull)
	seeds.visible = not data.discovered
	seeds.position.x = 4.12+0.58*exp(-time*0.25)*cos(time*1.88)
	if host.sites.has("market"):
		seeds.position=host.sites.market.wake.sample("seed",Vector3(seeds.position.x,0.10,seeds.position.z),dt,seeds.visible)
	seeds.rotation.z = -seeds.position.x*9
	for i in _tags.size():
		_tags[i].rotation.z = 0.085*sin(time*2.3+i)
		_tags[i].position.y = 0.47+clampf(1.0-time*0.72+i*0.28,0,1)*2.5

## 同一只阿柚在三个场地间帮忙，只有承接状态才按嘴定位，不修改规则持有的落点。
func _serving_at() -> Vector3:
	if data.cat_home=="kitchen":
		if host.sites.has("delivery") and host.sites.delivery.state=="cat": return host.sites.delivery.relay_point()
		if host.sites.has("pond") and host.sites.pond.state=="pass": return host.sites.pond.ball
	if data.cat_home=="crater" and host.sites.has("crater") and host.sites.crater.rig.mode=="cat":
		return host.sites.crater.rig.cargo
	return Vector3.INF

func spots() -> void:
	spot("paper","翻报纸",reader.socket("paper").global_position,0.39,"看另一面的连载",0.12)
	spot("rim","推一把钢卷",reader.socket("rim").global_position,0.47,"单手只能挪一寸")
	spot("nest","掀小帘",reader.socket("nest").global_position+Vector3(0,0.35,0.3),0.56,"卷心里有呼噜声",0.21)
	spot("signs","树下换签",TREE+Vector3.UP*0.92,0.75,"可随时回来换两张")
	if not data.discovered: spot("seed","拾一粒槐籽",seeds.position,0.26,"籽上系着三根红绳")
	if data.auto: spot("branch","抖下报纸",Vector3(2.7,1.6,1.6),0.6,"报纸挂在枝头")

func on_shift(new_day: bool) -> void:
	if new_day:
		data.auto = false
		data.saw = false
		data.early = true

func use(id: String,_hold: bool) -> void:
	data.early = false
	match id:
		"paper","branch":
			data.saw = true
			data.paper += 1
			data.auto = false
			page = 1.0
			press = 1.0
			if _holding(): diary.meet("r01","一人压一角翻报纸",1)
			diary.news("paper","晨报翻到了下一面","吴大爷说，欲知后事，明早还来。",1)
			if not diary.state.yesterday.is_empty():
				say("昨日头条   "+diary.state.yesterday[0].title,"paper")
			else:
				say("吴大爷压住了另一角，连载翻过去了。" if _holding() else "报纸下压着一叠填字谜。","paper")
		"rim":
			data.rim += 1
			roll = 0.1
			if data.cat_home=="nest": pull = 1.0
			if _holding(): diary.meet("r01","使劲推了十厘米",0)
			say("只动了十厘米，阿柚还推了回来。" if data.cat_home=="nest" else "只动了十厘米。让大爷换只脚试试。","ratchet")
		"assist":
			data.press = true
			press = 1
			roll = -0.1
			host.audio.play_cue("knock")
		"nest":
			data.nest += 1
			pull = 1.0
			if data.cat_home=="nest":
				diary.meet("G01","阿柚伸爪拉上帘子",1)
				diary.news("G01","帘子开了半寸","阿柚用尾巴又把门关上了。",2)
				say("阿柚把帘子拽了回去。","cat")
			else: say("被窝还热着，阿柚出门了。","paper")
		"seed","signs":
			data.discovered = true
			host.sites.skills.choose()
	diary.save()
