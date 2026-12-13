extends Node3D
## 吴二叔有自己的线与木桶。换岗时收竿，桶留在老地方，次日交还借来的鱼。
const M = preload("../../scenery/shapes.gd")
const BUCKET := Vector3(-32.28,0,43.24)
const FLOAT := Vector3(-29.63,0.13,49.72)
const PULL_AT := 8.0
const ROUND := 10.2
const LABEL := "金鱼"
var site
var data: Dictionary
var fish: Node3D
var bob: Node3D
var thread: MeshInstance3D
var ripple: MeshInstance3D
var tip: Node3D

func setup(owner_site) -> void:
	site=owner_site
	data=site.data.get_or_add("uncle",{"landed":false,"day":0,"loan":0,"line":0.0})
	var bucket := M.root(self,BUCKET,"FamilyCreel")
	M.dish(bucket,Vector3.UP*0.31,0.44,0.33,0.6,"bd7940")
	M.dish(bucket,Vector3.UP*0.62,0.411,0.41,0.033,"579da7",0.19)
	for i in 12:
		var plank := M.cube(bucket,Vector3(0,0.32,0.39).rotated(Vector3.UP,i*PI/6),Vector3(0.19,0.61,0.04),"c58a52" if i%2 else "d6975f")
		plank.rotation=Vector3(0.156,i*PI/6,0)
	for h in [0.12,0.53]: M.hoop(bucket,Vector3.UP*h,0.377+h*0.17,0.049,"605344")
	var loop := M.hoop(bucket,Vector3.UP*0.51,0.45,0.028,"5a4c39")
	loop.rotation.x=1.08
	fish=M.blocks(self,Vector3.ZERO,"UnclesGoldfish",[
		[0,0,0,38,22,19,"f08026"],[3,-6,0,29,11,18,"ffd25e"],[21,2,0,10,9,12,"ffbd36"],
		[-11,3,-10,5,5,3,"251c18"],[-11,3,10,5,5,3,"251c18"],[1,11,0,15,7,6,"dc4e15"],
		[-20,0,0,5,7,9,"fa4914"],[26,2,0,10,20,10,"f67121"]])
	bob=M.blocks(self,FLOAT,"RedBobber",[[0,0,0,8,19,8,"fff4c5"],[0,13,0,6,11,6,"e4411a"]])
	thread=M.span(self,FLOAT,FLOAT+Vector3.UP,0.013,"f5ecb8")
	ripple=M.hoop(self,FLOAT,0.31,0.038,"bbf4e4",0.31)
	tip=site.host.sites.people.actors[2].socket("rod_tip")
	tick(0.0)

func lent() -> String:
	return LABEL if data.loan==site.diary.state.day else ""

func dawn() -> void:
	if data.day==site.diary.state.day: return
	data.landed=false
	data.loan=0
	data.line=0.0

func tick(dt: float) -> void:
	var r: Dictionary=site.host.people.all[2]
	var here: bool=r.site==102 and r.owner=="" and r.path.is_empty()
	var fishing: bool=here and r.act=="fish"
	if not here: data.line=0.0
	if fishing:
		data.line+=dt
		if data.line>=ROUND:
			data.line=fmod(data.line,ROUND)
			if not data.landed:
				data.landed=true
				data.day=site.diary.state.day
				if site.close(BUCKET,11):
					site.say("二叔往木桶里添了条金鱼。可以借去找失物。","water")
	var watching: bool=site.close(BUCKET,42)
	visible=watching
	var pulling: bool=not data.landed and fishing and data.line>=PULL_AT
	fish.visible=(data.landed and lent()=="") or pulling
	bob.visible=fishing
	thread.visible=fishing
	ripple.visible=fishing and not pulling
	if not watching: return
	var t: float=site.diary.state.elapsed
	var finish := BUCKET+Vector3(0.076*sin(t*2.5),0.683+0.014*sin(t*3),0.04*cos(t))
	if fishing:
		var bite: float=0.15 if not data.landed and data.line>PULL_AT-1.17 else 0.038
		bob.position=FLOAT+Vector3(0.18*sin(t),bite*sin(t*14.3),0.0)
		ripple.scale=Vector3.ONE*(1.0+0.35*sin(data.line*3.7))
		if pulling:
			var a := clampf((data.line-PULL_AT)/(ROUND-PULL_AT),0,1)
			bob.position=FLOAT.lerp(finish+Vector3.UP*0.14,a)+Vector3.UP*(2.7*sin(a*PI))
		M.beam(thread,tip.global_position,bob.position)
	if fish.visible:
		fish.position=bob.position-Vector3.UP*0.13 if pulling else finish
		fish.rotation=Vector3(0.0,0.26*sin(t*7.2),-1.18 if pulling else 0.12*sin(t*4.0))

func spots() -> void:
	if data.landed and lent()=="":
		site.spot("uncle_catch","看看二叔的木桶",BUCKET+Vector3.UP*0.72,0.5,"金鱼是他钓的，可以问他借。")

func look() -> void:
	var host=site.host
	host.menu("borrow_fish","二叔的木桶","这条金鱼会吐指路的泡泡，借去找东西吧。\n明早我收回来，你自己竿上的那份还在塘里。",
		[["借到院里",borrow],["我就看看",host.ui.dismiss]],"只借一天    ·    借鱼不占首钓")

func borrow() -> void:
	site.host.ui.dismiss()
	if not data.landed or lent()!="": return
	data.loan=site.diary.state.day
	if site.diary.save()!=OK:
		data.loan=0
		site.say("借条没写好，再试一次吧。")
		return
	fish.hide()
	site.host.guide.track("借住屋的饭桌",site.host.sites.home.TABLE)
	site.say("金鱼借到手了。去小院饭桌翻鱼篓，试试找旧物。","water")
