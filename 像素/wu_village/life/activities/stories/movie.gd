extends "story.gd"
## B019 露天场，桌椅、布面与取景扇区在一张实景里。
const SCREEN := Vector3(76,2.07,-81.7)
const LENS := Vector3(76.0,1.82,-76.28)
const SEAT := Vector3(73.63,0.04,-78.75)
const BRIGHT:=SEAT+Vector3(0.29,0.0,0.38)
var quiet:=Gate.new(60)
var _place:=BRIGHT
const CLIP := Vector3(77.34,1.05,-78.07)
const HOLE := Vector3(74.72,1.35,-77.89)
var lantern: Node3D
var guest: Node3D
var cloth: Node3D
var veil: Node3D
var light: SpotLight3D
var image: Node3D
var frame: Node3D
var pixel: Node3D
var ball: Node3D
var stars := []
var bench: Node3D
var poster: Node3D
var _value := 0.0

func initial() -> Dictionary:
	return {"up":false,"clear":false,"clip":false,"sky":false,"screened":false}

func build() -> void:
	prepare("E03",Vector3(76,0,-77))
	lines = "吴奶奶把被子围成围脖，留一线光给人回家。"
	cloth = Scenery.laundry(self,SCREEN)
	guest = Ensemble.make(self,"G11",BRIGHT)
	guest.rotation.y = PI
	frame = Model.blocks(self,LENS,"Projector",[
		[0,-54,0,12,120,10,"694832"],[0,0,0,55,42,40,"6e8b87"],[0,-2,-22,32,26,17,"26404a"],
		[-24,37,0,33,39,13,"2f4343"],[24,37,0,33,39,13,"2f4343"],[0,-64,0,77,7,44,"90562b"]])
	Scenery.table(self,LENS-Vector3.UP*LENS.y)
	for i in 4:
		Scenery.seat(self,Vector3(74.6+i*1.23,0,-75.4))
	Scenery.seat(self,SEAT-Vector3.RIGHT*0.65)
	lantern = Ensemble.make(self,"G06",Vector3(77.52,0,-75.92))
	lantern.rotation.y = PI
	for pos in [CLIP,HOLE]:
		var p: Vector3 = pos
		Model.cube(self,p-Vector3.UP*0.5,Vector3(0.08,p.y+0.04,0.08),"775229")
		Model.cube(self,p,Vector3(0.49,0.4,0.27),"b63720" if pos==CLIP else "dfb04c")
		Model.label(self,p+Vector3.UP*0.37,"夹子" if pos==CLIP else "竹筛","ffebc2",0.68)
	Model.signpost(self,Vector3(78.2,0,-76.82),"天黑看球",1.49)
	veil = Model.root(self,Vector3.ZERO,"Shade")
	Model.cube(veil,Vector3.UP*0.02,Vector3(1.5,0.012,1.6),"1f273b",0,0.58)
	Model.cube(veil,Vector3.UP*2.5,Vector3(1.58,0.05,1.52),"b67a45")
	Model.cube(veil,Vector3(0.73,1.25,-0.7),Vector3(0.09,2.5,0.09),"875432")
	image = Model.root(self,SCREEN+Vector3.BACK*0.12,"Screen")
	Model.cube(image,Vector3.ZERO,Vector3(3.91,1.52,0.07),"2e765c",0.11)
	for x in [-1.69,0,1.69]:
		Model.cube(image,Vector3(x,0,0.052),Vector3(0.027,1.39,0.031),"d7d5a3",0.52)
	var circle := Model.hoop(image,Vector3(0,0,0.08),0.32,0.038,"f8db77",0.5)
	circle.rotation.x = PI/2
	for i in 11:
		var star := Model.cube(image,Vector3(-1.55+(i%6)*0.59,sin(i*8.34)*0.63,0.108),Vector3.ONE*0.089,"ffdfa4",0.62)
		stars.append(star)
	ball = Model.dish(image,Vector3.BACK*0.07,0.119,0.119,0.12,"fff7c9",0.65)
	ball.rotation.x = PI/2
	pixel = Model.dish(self,LENS-Vector3.BACK*0.34,0.12,0.12,0.07,"ffeaac",0.9)
	pixel.rotation.x = PI/2
	light = SpotLight3D.new()
	add_child(light)
	light.position = LENS-Vector3.BACK*0.43
	light.light_color = Color("ffddab")
	light.spot_range = 8.4
	light.spot_angle = 23.5
	light.light_energy = 1.8
	bench = Model.root(self,Vector3(72.2,0,-77.67),"StarCorner")
	for i in [-1,1]:
		Scenery.seat(bench,Vector3(i*0.49,0,0.26))
	Model.dish(bench,Vector3(0,0.19,-0.53),0.66,0.5,0.34,"539095")
	Model.dish(bench,Vector3(0,0.36,-0.53),0.61,0.61,0.016,"45518e",0.18)
	for i in 10:
		Model.cube(bench,Vector3(0.35*sin(i),0.395,-0.54+0.29*cos(i*4.3)),Vector3.ONE*0.054,"ffe7a6",0.82)
	poster = Model.signpost(self,Vector3(78.66,0,-78.96),"今夜加映",1.53)
	poster.name = "BallPoster"
	tick(0.0)

func spots() -> void:
	spot("screen","重放一场" if data.done else ("收白被" if data.up else "拉起白被"),LENS-Vector3.UP*0.54,0.54,"被子拉开，光才落上去。")
	if data.done: return
	spot("clip","挪遮光夹",CLIP,0.38,"夹子挪过去，水母就有了阴凉。")
	spot("pinhole","松开一孔" if not data.clear else "收紧竹筛",HOLE,0.41,"夹太紧，没人看得清。")
	spot("stars","转向槐树" if not data.sky else "转回茶摊",Vector3(78.25,1.0,-76.99),0.38,"透亮的小孔会变成星星。")

func use(id: String,_hold: bool) -> void:
	if data.done: replay_here(); return
	match id:
		"screen":
			data.up = not data.up
			note("cloth","拉起白被" if data.up else "",{"act":"挂幕","own":true})
			if data.up and host.sites.people.memories.active.has(9): host.audio.play_cue("clearing")
			say("白被拉好了。松一孔，看看后排。" if data.up else "被子收起了。","paper")
		"clip":
			data.clip = not data.clip
			note("clip","往后挪夹子" if data.clip else "",{"act":"挪夹","own":true})
			say("杯子轻轻晃了一下。" if data.clip else "茶杯又在光里发抖。","ratchet")
		"pinhole":
			data.clear = not data.clear
			note("light","松开一孔" if data.clear else "",{"act":"筛光","reaction":"光路"})
			say("一线光漏了出来。" if data.clear else "白茫茫的一片。","wedge")
		"stars":
			data.sky = not data.sky
			note("sky","转向树冠" if data.sky else "",{"act":"转向"})
			say("细孔透出满天星。" if data.sky else "又能看球了。","spring")
	touch()

func observe() -> void:
	data.up = false
	data.clip = true

func _shade_at(p:Vector3) -> float:
	var cover:=Gate.coverage(veil.position.x-p.x,1.5,1.04)*Gate.coverage(veil.position.z-p.z,1.6,1.04)
	var skills:Dictionary=host.sites.skills.data
	if skills.shade>0:
		var v:Vector3=skills.shade_at-p
		cover=maxf(cover,Gate.coverage(v.x,3,1.04)*Gate.coverage(v.z,3,1.04))
	if host.sites.has("market") and host.sites.market.covers(p): return 1.0
	return cover

func on_shift(next:bool) -> void:
	super(next)
	quiet.leave()

func reopen() -> void:
	quiet.leave()
	_place=BRIGHT

func _approach(dt:float) -> void:
	var drawn:=quiet.shade(_shade_at(SEAT),dt)
	var hint:=0.13*sin(PI*quiet.steps/60.0)
	_place=_place.move_toward(SEAT if drawn else BRIGHT.lerp(SEAT,hint),dt*2.19)
	guest.position=_place+Vector3.UP*(0.18+0.077*sin(now*2.6))
	guest.rotation.y=PI-0.29*hint
	_value=_shade_at(_place)

func tick(dt: float) -> void:
	var active := live(dt)
	var near := close(center,31)
	bench.visible = data.routes.has("星空")
	poster.visible = data.routes.has("球赛")
	light.visible = near and data.up and data.clear
	if not near and dt>0:
		quiet.leave()
		return
	veil.position = SEAT+Vector3.RIGHT*(0.0 if data.clip else -1.86)
	cloth.scale.y = move_toward(cloth.scale.y,1.0 if data.up else 0.09,dt*1.68)
	cloth.position.y = (1.0-cloth.scale.y)*0.83
	pixel.visible = data.up
	var beam_open: bool = data.up and data.clear and cloth.scale.y>=0.995 and host.focus.clear_line(light.position,SCREEN)
	image.visible = beam_open
	for i in stars.size(): stars[i].visible = data.sky or i<7
	ball.visible = not data.sky
	ball.position = Vector3(1.6*sin(now*2.2),0.5*sin(now*3.4),0.12)
	_approach(dt)
	if not active: return
	var visible_rows := 0
	for i in [0,1,2,3]:
		if host.focus.clear_line(Vector3(74.6+i*1.23,1.27,-75.4),SCREEN): visible_rows+=1
	if timer.feed(Gate.movie(_value,visible_rows,beam_open),dt):
		var method := "星空" if data.sky else "球赛"
		var proof: Array=[trace("B019/projector","放映",["cloth","light","sky"],"%d 排看清%s"%[visible_rows,method],"晚灯"),
			trace("G11","柳一人",["clip"] if data.clip else [],"暗处看满两秒","柳一人")]
		if done("吴奶奶洗出一场球","晚灯说，后面也看得见。",method,proof):
			diary.meet("G06",method+"散场还在叫好",2)
			diary.meet("G11","给后排让了视线",1)
			diary.save()
