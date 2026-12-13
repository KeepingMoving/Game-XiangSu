extends "story.gd"
## B003 北墙。粉笔车落点、飞碟位置和阿柚实际占位共同决定，不能用邀请动作替代。
const ORIGIN := Vector3(30,0,10.2)
const WALL := Vector3(29.65,1.86,11.38)
const BED := Vector3(33.28,0.38,10.25)
const FLOOR := Vector3(30,0.41,7.65)
const EMPTY := Vector3(26.1,1.36,9.42)
var ship: Node3D
var cart: Node3D
var mirror: Node3D
var ring: Node3D
var shade: Node3D
var ladder: Node3D
var _glow: Node3D
var _stir := 0.0

func initial() -> Dictionary:
	return {"chalk":false,"slot":"","quiet":false,"tilt":false,"last":Vector3(32,3.83,6.1)}

func build() -> void:
	prepare("E02",ORIGIN)
	lines = "咔嚓拍了一张倒库失败照。阿柚居然在笑。"
	ship = Ensemble.make(self,"G05",data.last)
	cart = Model.blocks(self,Vector3(30.68,0,10.41),"Chalk",[
		[0,36,0,53,26,37,"397477"],[0,52,0,47,9,27,"fff1d6"],[0,68,-10,10,44,9,"775338"],
		[0,92,-10,46,8,10,"a74a29"],[-30,17,0,10,28,28,"272a2a"],[30,17,0,10,28,28,"272a2a"]])
	Model.signpost(self,Vector3(31.53,0,10.96),"借粉笔",1.21,PI)
	var box := Model.blocks(self,BED,"Quiet",[
		[0,-30,0,105,15,79,"aa6a3b"],[0,-13,0,106,21,82,"c99355"],
		[-48,6,0,9,44,89,"af7442"],[48,6,0,9,44,89,"bd7f44"],[0,3,0,88,14,79,"ee8f62"]])
	box.rotation.y = PI
	Model.shadow(box)
	mirror = Ensemble.make(self,"G13",Vector3(27.83,0,10.41))
	mirror.rotation.y = PI
	ring = Model.hoop(self,WALL,1.17,0.078,"fff5cb",0.53)
	for i in 5:
		var band := Model.hoop(self,EMPTY+Vector3.BACK*0.08*i,1.08,0.22,"7c8384" if i%2 else "545d66")
		band.rotation.x = PI/2
	Model.blocks(self,Vector3(26.15,0,9.4),"Stop",[[0,10,0,233,21,90,"77452a"]])
	shade = Model.dish(self,FLOOR-Vector3.UP*0.37,1.32,1.32,0.02,"263434",0,0.5)
	ladder = Model.root(self,Vector3(28.51,0,11.17),"Steps")
	for i in 7: Model.cube(ladder,Vector3(0,0.1+0.21*i,-0.17*(6-i)),Vector3(0.79,0.16,0.21),"d6ad65")
	_glow = Model.dish(self,Vector3(27.8,1.02,10.02),0.3,0.21,0.34,"fff1c2",1.0)
	_glow.hide()
	tick(0.0)

func spots() -> void:
	spot("chalk","再停一次" if data.done else "推粉笔车",cart.position+Vector3.UP*0.79,0.46,"拿粉笔，再看墙或地面。")
	if data.done: return
	spot("quiet","收起窝垫" if data.quiet else "给阿柚铺窝",BED+Vector3.UP*0.36,0.59,"纸箱安静，别让飞碟压在上面。")
	spot("wall","画墙上车位",WALL,0.69,"让飞碟竖着停。")
	spot("ground","顺着影子画车位",FLOOR+Vector3.UP*0.13,0.67,"可以先到左边转钢卷。")
	spot("roll","转向斜阳",EMPTY,0.64,"在地上投出一片阴凉。")
	spot("coilspot","画空卷车位",EMPTY+Vector3.DOWN*0.75,0.4,"飞碟能倒进空卷。")

func use(id: String,_hold: bool) -> void:
	if data.done: replay_here(); return
	match id:
		"chalk":
			data.chalk = true
			say("粉笔车还剩半截。选北墙、地面或者空卷。","ratchet")
		"quiet":
			var sq: Dictionary = host.sites.square.data
			if not data.quiet and (host.sites.delivery.state in ["cat","air"] or sq.cat_home in ["busy","off","yard"]):
				say("阿柚在接东西，等它先忙完。","cat")
				return
			data.quiet = not data.quiet
			note("nest","铺好窝垫" if data.quiet else "",{"act":"安窝","own":true})
			sq.cat_home = "quiet" if data.quiet else "nest"
			sq.cat_at = BED
			say("箱子铺好了，别惊动它。" if data.quiet else "窝垫收好了。","cat")
		"roll":
			data.tilt = not data.tilt
			note("shadow","转钢卷借阴凉" if data.tilt else "",{"act":"借影","reaction":"阴影"})
			say("空卷投出一圈影子。" if data.tilt else "影子又挪走了。","ratchet")
		_:
			if not data.chalk and not diary.state.owned.has("T05"):
				say("借一借门前的粉笔车。")
				return
			data.slot = "" if id==data.slot else id
			var label: String={"wall":"墙面","ground":"地面","coilspot":"空卷"}.get(data.slot,"")
			note("slot",label+"画圈" if label!="" else "",{"act":"画圈","own":true})
			say("咔嚓让你往后站站。","paper")
	touch()

func _target() -> Vector3:
	match data.slot:
		"wall": return WALL
		"coilspot": return EMPTY
		"ground": return shade.position+Vector3.UP*0.37 if shade.visible else FLOOR
	return Vector3(32,3.83,6.1)

func observe() -> void:
	_stir = 0.24
	host.audio.play_cue("click")

func reopen() -> void:
	if host.sites.square.data.cat_home=="quiet": host.sites.square.data.cat_home = "nest"
	ship.position = data.last

func tick(dt: float) -> void:
	var active := live(dt)
	if not close(ORIGIN,29) and dt>0: return
	_stir -= dt
	_glow.visible = _stir>0
	mirror.pose(now,"react" if _stir>0 else "idle")
	var talent: Dictionary = host.sites.skills.data
	var shade_here: bool = talent.shade>0 and talent.shade_at.distance_to(FLOOR)<2.0
	shade.visible = data.tilt or (host.sites.has("market") and host.sites.market.covers(FLOOR)) or shade_here or data.routes.has("影子")
	shade.position.x = FLOOR.x+(0.56*sin(diary.state.elapsed/2160.0*TAU) if data.routes.has("影子") else 0.0)
	ladder.visible = data.routes.has("墙面")
	var dest := _target()
	ring.position = dest-Vector3.UP*0.36 if data.slot=="ground" else dest+Vector3.BACK*0.11
	ring.rotation.x = 0.0 if data.slot=="ground" else PI/2
	ring.visible = data.slot!=""
	var was := ship.position
	var target := dest
	if data.slot=="": target.y += 0.18*sin(now*3.1)
	if active: ship.position = ship.position.move_toward(target,dt*3.9)
	if data.done: ship.position = dest
	ship.rotation.x = move_toward(ship.rotation.x,PI/2 if data.slot in ["wall","coilspot"] else 0,dt*2.0)
	data.last = ship.position
	if not active: return
	var sq = host.sites.square
	var quiet: bool = sq.data.cat_home=="quiet" and sq.cat.position.distance_to(BED)<0.19
	var parked: bool = data.slot!="" and Gate.parking(ship.position,dest,was.distance_to(ship.position)/maxf(dt,0.0001),BED,quiet)
	if timer.feed(parked,dt):
		var method := "墙面" if data.slot=="wall" else ("空卷" if data.slot=="coilspot" else "影子" if shade.visible else "地面")
		var keys:=["slot"]
		if method=="影子" and data.tilt: keys.append("shadow")
		var proof: Array=[trace("G05","飞碟",keys,method+"停稳","刹不住"),trace("G01","阿柚",["nest"],"安静趴满两秒","阿柚")]
		if done("本村民宿按圈算房","阿柚睡得很稳。飞碟在"+method+"上倒了个库。",method,proof):
			sq.data.cat_home = "nest"
			diary.meet("G05","教飞碟找着车位",2)
			diary.meet("G01","一起住过会飞的民宿",2)
			diary.save()
