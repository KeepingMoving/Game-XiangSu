extends "../site.gd"
const Flight = preload("flight.gd")
const Kitchen = preload("kitchen.gd")
const NAMES := ["低桌","屋檐","鲸碗"]
const CAT := Vector3(23.79,0,-9.25)
const SERVE := Vector3(23,0,-6.3)
var flight := Flight.new()
var view := Kitchen.new()
var bowls: Array
var clock := 0.0
var progress := 0.0
var state := "free"
var forecast := {}
var shot := {}
var _carry := 0.0
var _first := -1
var _last := -1
var _relay := Vector3.ZERO
var _caught := false
var _bounced := false
var _would_miss := false
var _cat_ready := false
var _aim := Vector3.ZERO
var _map: Image
var _placing := false
var _ladder := Vector3.ZERO
var _guide := 0.0
var _last_foot := Vector3.ZERO
var _last_prediction := -1
var _last_gap: Dictionary={}
var _basket := false
var _timer := 0.0
var _trail: Dictionary={}

func initial() -> Dictionary:
	return flight.initial()

func build() -> void:
	add_child(view)
	bowls = view.bowls
	_map = host.street.terrain.get_image()
	if _map.is_compressed(): _map.decompress()
	flight.barrier = barrier
	flight.is_water = is_water
	_last_foot = host.feet
	if holds("rice") and data.issued==host.item().uid:
		state="hand"
		var net: String=host.item().get("net","")
		if net in ["O","U"] and diary.state.world.get("letters",{}).get("ground",{}).has(net):
			state="net"
		else: host.item().erase("net")
		if state=="hand" and host.sites.square.data.cat_home=="kitchen": call_cat(CAT)
	else: data.issued = ""
	if data.raised and not close(Kitchen.STEEL,4): data.raised = false
	tick(0)

func is_water(p: Vector3) -> bool:
	if absf(p.x+30)<1.65 and p.z>41.8 and p.z<51.65: return false
	if p.x< -30 and p.x> -42 and absf(p.z-42+0.5*(p.x+30))<1.08: return false
	var px := Vector2i((Vector2(p.x,p.z)/256+Vector2.ONE*0.5)*Vector2(_map.get_size()))
	if not Rect2i(Vector2i.ZERO,_map.get_size()).has_point(px): return false
	var patch := _map.get_pixelv(px)
	return patch.b-patch.r*0.94>0.46

func barrier(a: Vector3,b: Vector3) -> float:
	if b.y<=0: return -1.0
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,3))
	if hit.is_empty(): return -1.0
	return clampf(a.distance_to(hit.position)/maxf(0.00001,a.distance_to(b)),0,1)

func spots() -> void:
	spot("tray","手上有一颗" if state=="hand" else "再开一锅" if flight.complete(data) else "拿颗汤圆",Kitchen.TRAY,0.65,"手放，或朝三只碗长按左键。",0.66 if state=="free" else -0.42)
	spot("kitchen_tea","喝口茶",Vector3(24.48,1.1,-7.28),0.41,"借住屋和公厨只记一次新客茶。")
	spot("ladder","爬上屋檐",Kitchen.LADDER+Vector3.UP*1.2,0.5,"端着也能上去。")
	spot("rope","挂上绳篮",Kitchen.ROPE,0.53,"挂好后会滑向鲸碗。")
	spot("steel","借卷升高" if not data.raised else "稳稳落地",Kitchen.STEEL+Vector3.UP*(3.13 if data.raised else 0.78),0.48,"从五米多高的地方送出去。")
	spot("lotus","挪荷叶",data.leaf+Vector3.UP*0.38,0.75,"按 Q，再点地面放下。")
	spot("low","手放低碗",bowls[0].position,0.52,"端到碗边一米内轻按左键。")
	if host.feet.y>2.4: spot("ledge","送进檐碗",bowls[1].position,0.75,"檐口旁边也可以轻放。")
	if data.miss>=2: spot("train","让云鲸等一等",Vector3(24.1,1,-5.5),0.5,"停十八秒，够练两手。")

func use(id: String,_hold: bool) -> void:
	match id:
		"kitchen_tea":
			if host.sites.has("home"): host.sites.home.tea()
			else: _sip()
		"tray":
			if flight.complete(data):
				host.menu("again","这锅已经上齐了","再来一锅可以换个做法，已得的工分不变。",[["换空碗，再来一次",again],["换成桂花馅",again.bind("flower")],["来一锅红糖的",again.bind("sugar")],["留在桌上",host.ui.dismiss]])
			else: serve()
		"low","ledge": _place(0 if id=="low" else 1)
		"lotus": _arrange()
		"train":
			data.pause = 18
			say("云鲸停了十八秒。上次没中的位置画着虚线。","water")
		"ladder":
			if state not in ["hand","free"] or (state=="free" and not host.item().is_empty()): return
			state = "climb"
			progress = 0
			host.locked = code
			_ladder = host.feet
			say("扶稳梯子。到了檐口，按 E 把汤圆放进碗。","step")
		"rope":
			if not holds("rice") or state!="hand": say("去红托盘拿一颗，再挂篮。"); return
			if data.dishes[2]!="": say("上面那桌已经有了。"); return
			data.pond = false
			state = "rope"
			progress = 0
			host.locked = code
			say("拉绳上去，让篮子自己滑。","ratchet")
		"steel":
			if state not in ["hand","free"]: return
			data.raised = not data.raised
			if data.raised:
				host.player.position = Kitchen.STEEL+Vector3.UP*2.96
				host.eye.tilt = 0.17
				say("高处出手，能越过屋檐。再按 E 下来。","ratchet")
			else: host.move_to(Kitchen.STEEL+Vector3.BACK*1.04)

func _sip() -> void:
	var gain: int = diary.settle("tea","welcome")
	say("新客茶    +1 工分" if gain>0 else "茶还温着。","water")

func again(flavor:="rice") -> void:
	host.ui.dismiss()
	data.flavor = flavor
	data.pot += 1
	data.dishes = ["","",""]
	data.issued = ""
	data.stamps = []
	data.chain = []
	data.special = false
	data.replay = true
	data.miss = 0
	data.frog_hint=Vector3.ZERO
	data.pond = false
	data.trace = PackedVector3Array()
	data.last_result=""
	diary.save()
	say({"rice":"新锅上桌，换个办法吧。","flower":"桂花馅点了金色的花。","sugar":"红糖那一锅，碗里多了一朵红花。"}[flavor],"paper")

func serve() -> void:
	if state!="free" or not host.item().is_empty():
		say("手里那一颗还在呢。")
		return
	var uid: String = diary.identity("rice%d"%data.pot)
	var label: String = {"rice":"汤圆","flower":"桂花汤圆","sugar":"红糖汤圆"}[data.flavor]
	if not take("rice",label,uid,{"pot":data.pot,"kind":data.flavor,"light":true,"cool":true}): return
	if not flight.take(data,host.item()): host.drop(); return
	if absf(host.eye.yaw)<0.18 and host.eye.mode=="third" and close(SERVE,3.4): host.eye.tilt = 0.16
	state = "hand"
	_caught = false
	_bounced = false
	_would_miss = false
	_first = -1
	_last = -1
	data.pond = false
	call_cat(CAT)
	diary.save()
	say("瞄准荷叶，看看金线通向哪只碗。" if data.dishes[1]=="" and data.leaf.distance_to(SERVE)<6 else "端到碗边轻放，或按住左键瞄准。","accept",2.7)

func call_cat(p: Vector3) -> bool:
	var sq: Dictionary = host.sites.square.data
	if sq.cat_home in ["busy","off","yard","quiet"]: return false
	sq.cat_home = "kitchen"
	sq.cat_at = p
	_cat_ready = true
	return true

func _arrange() -> void:
	if state not in ["free","hand"] or (not close(SERVE,16) and not close(Flight.PIER,13)): return
	_placing = not _placing
	if _placing:
		host.locked = code
		say("在八米内点地放荷叶。右键取消。","paper")
	else: host.locked = ""

func press_item() -> bool:
	if _placing:
		var p: Vector3 = host.eye.floor_hit(host.cursor,0.15)
		if host.feet.distance_to(p)>8.15 or (not is_water(p) and not host.paths.walkable(p)):
			say("这里放不平，试试浅水或空地。","knock")
			return true
		data.leaf = p
		data.frog_hint=Vector3.ZERO
		data.moved = true
		_arrange()
		diary.save()
		say("笑禾把叶子托稳了。","spring")
		return true
	return state in ["air","climb","rope","guide"]

func keypress(k: int) -> bool:
	if k==KEY_Q and (close(SERVE,16) or close(Flight.PIER,13)) and host.locked in ["",code] and (host.item().is_empty() or holds("rice")):
		_arrange()
		return true
	if k==KEY_ESCAPE and _placing:
		_arrange()
		return true
	if k==KEY_SPACE and state=="air" and not _caught:
		_catch()
		return true
	if k==KEY_G and state=="air":
		var front: Vector3 = host.feet+Vector3.UP*1.54+Vector3.FORWARD.rotated(Vector3.UP,host.eye.yaw)*1.3
		view.caught.position = front
		view.caught.show()
		_timer = 0.7
		return true
	return state in ["rope","climb"] and k==KEY_SPACE

func relay_point() -> Vector3:
	return _relay

func _catch() -> void:
	if host.item().get("relayed",false):
		say("这一颗已经接过了。","cat")
		return
	var sq = host.sites.square
	var cat: Vector3 = sq.cat.position
	var clear: bool = _cat_ready and sq.data.cat_home=="kitchen" and host.focus.clear_line(cat+Vector3.UP*0.5,shot.p)
	if not flight.can_relay(shot,host.item(),cat,clear):
		say("阿柚够不着，汤圆还在飞。","cat")
		return
	_would_miss = _last_prediction<0 and _last_prediction!=Flight.NET
	host.item().relayed=true
	if not _trail.is_empty():
		Trail.link(_trail,"阿柚接住","阿柚",diary.state.day,{"reaction":"接力","partner":"G01","saved":_would_miss})
	_relay = shot.p+Vector3.UP*1.38
	var collision := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(shot.p,_relay,3))
	if not collision.is_empty(): _relay = collision.position-Vector3.UP*0.08
	_caught = true
	state = "cat"
	sq.data.cat_at = _relay-Vector3.UP*1.12
	host.press.clear()
	diary.save()
	host.eye.tilt = minf(host.eye.tilt,-0.052)
	say("阿柚接住了。再瞄一回，换只碗也行。","cat")

func _place(i: int) -> void:
	if state!="hand" or not holds("rice"):
		say("红托盘里的汤圆随便取。")
		return
	var hand: Vector3 = host.feet+Vector3.UP*1.42
	var dest: Vector3 = bowls[i].position
	# 脚边被桌腿挡住时，仍能把手伸到碗里；最后仍由同一有效半径验收。
	hand = hand.move_toward(Vector3(dest.x,hand.y,dest.z),0.62)
	if data.dishes[i]!="": say("这只碗已经收过一颗了。"); return
	if flight.horizontal(hand,dest)>flight.radius(data,i) or absf(hand.y-dest.y)>0.65 or not host.focus.clear_line(hand,dest):
		say("再靠近碗沿一点。","knock")
		return
	_accept(i,"手放",hand)

func _aim_at() -> Vector3:
	var pointer: Vector2 = host.cursor
	var score := INF
	var pick := -1
	for i in 3:
		var p: Vector3 = bowls[i].position
		if not host.eye.visible_at(p): continue
		var distance: float = pointer.distance_to(host.eye.screen(p))
		if distance<score:
			score = distance
			pick = i
	var leaf_dist: float = pointer.distance_to(host.eye.screen(data.leaf)) if host.eye.visible_at(data.leaf) else INF
	if leaf_dist<score and leaf_dist<68:
		_last = -1
		return host.eye.aim_near(pointer,data.leaf,1.48)
	if score<92 and pick>=0:
		_last = pick
		return host.eye.aim_near(pointer,bowls[pick].position,flight.radius(data,pick))
	_last = -1
	var floor_y := 1.42 if state!="cat" else _relay.y
	return host.eye.floor_hit(pointer,floor_y)

func _begin(label: String,action: String) -> void:
	var uid: String=host.item().uid
	_trail=Trail.start(diary.identity("E13"),uid,host.item().title,diary.state.day)
	Trail.link(_trail,label,"我",diary.state.day,{"act":action})

func _new_shot() -> Dictionary:
	_aim = _aim_at()
	var high: bool = data.raised or (host.feet.y>2.75 and state!="cat")
	var pos: Vector3 = _relay if state=="cat" else host.feet
	var next:=flight.launch(pos,_aim,2 if state=="cat" else (1 if high else 0))
	if host.sites.has("letters"): next.frames=host.sites.letters.frames().duplicate(true)
	return next

func _watch() -> int:
	if _last>=0: return _last
	if data.dishes.count("")==1: return data.dishes.find("")
	return -1

func _forecast(toss: Dictionary) -> Dictionary:
	return flight.preview(data,toss,_watch())

func release_item(throwing: bool) -> void:
	if not holds("rice") or state not in ["hand","cat"] or _placing: return
	if not throwing and state=="hand":
		var nearest := 0
		for i in [1,2]:
			if host.feet.distance_to(bowls[i].position)<host.feet.distance_to(bowls[nearest].position):
				nearest = i
		_place(nearest)
		return
	shot = _new_shot()
	forecast = _forecast(shot)
	_last_gap=forecast.get("gap",{})
	_last_prediction = forecast.hit
	if not _caught:
		_first = _last
		var high: bool=shot.lift and data.raised
		_begin(("借钢卷抛向" if high else "抛向")+(NAMES[_first] if _first>=0 else "空中"),"钢卷" if high else "投掷")
	else: Trail.link(_trail,"改给"+(NAMES[_last] if _last>=0 else "另一边"),"我",diary.state.day,{"act":"二传"})
	data.trace = forecast.track
	state = "air"
	_carry = 0
	host.locked = code
	host.gesture("throw",0.48)
	host.audio.play_cue("spring")
	data.flights += 1

func _air_step() -> void:
	var was: bool = shot.bounce
	var old_corner: bool=shot.has("corner")
	var result := flight.step(data,shot,0.0)
	if not old_corner and shot.has("corner"):
		Trail.link(_trail,"沿拐角转弯","活字 L",diary.state.day,{"act":"改向","own":true,"reaction":"导向"})
	if shot.bounce and not was:
		_bounced = true
		var moved: bool=data.get("moved",false)
		var proof: Dictionary={"reaction":"弹力","partner":"G02","own":moved}
		if moved: proof.act="挪叶"
		Trail.link(_trail,"笑禾弹高","笑禾",diary.state.day,proof)
		view.leaf.laugh()
		view.burst(shot.bump)
		host.audio.play_cue("spring")
	if result.is_empty() and _timer>0 and shot.p.distance_to(view.caught.position)<0.58:
		_release()
		state = "hand"
		call_cat(CAT)
		say("竹篓抄住了，再投一次。","accept")
		return
	if result.is_empty(): return
	match result.hit:
		Flight.NET:
			_release()
			state="net"
			host.sites.letters.catch_at(result.letter)
		0,1,2: _accept(result.hit,"猫接" if _caught else ("荷叶" if _bounced else ("钢卷" if shot.lift else "直抛")))
		3:
			state = "guide"
			progress = 0.0
			_guide = 0.22
		_: _miss(result)

func _accept(i: int,method: String,hand:=Vector3.INF) -> void:
	var item: Dictionary = host.item()
	var preview := data.duplicate(true)
	var accepted: bool = flight.accept(preview,item,i) if not hand.is_finite() else flight.place(preview,item,hand,i)
	if not accepted:
		_miss({"p":view.food.position,"hit":-1})
		return
	if method=="手放": _begin("轻轻放下","手放")
	if method=="绳篮": _begin("挂进绳篮","绳篮")
	if method=="围兜": Trail.link(_trail,"顺围兜滑下","吨吨",diary.state.day,{"reaction":"导向","partner":"G04"})
	var end: Dictionary=_trail.duplicate(true)
	if not Trail.seal(end,item.uid,NAMES[i]+"收到",diary.state.day):
		_restore()
		return
	var proof: Array=[]
	for prior in data.chain:
		if prior.has("proof"): proof.append(prior.proof)
	proof.append(end)
	var stamps:=Trail.stamps(proof)
	var special: bool = data.special or (i==2 and _caught and _first==1)
	var fact := {"uid":item.uid,"day":diary.state.day,"method":method,"accepted":i,"intent":_first,
		"proof":end,"cat":_caught,"leaf":_bounced,"before":item.get("source",""),"after":Flight.KEYS[i]}
	var confirm := func():
		flight.accept(data,item,i)
		data.stamps = stamps
		data.chain.append(fact)
		data.special = special
		if special and flight.complete(data): data.guest_day=diary.state.day+1
		data.miss = 0
		data.trace = PackedVector3Array()
		data.last_result=""
		if _caught: diary.meet("G01","帮忙接住汤圆",2)
		if _bounced: diary.meet("G02","一弹上桌",2)
		host.drop()
	var done := flight.complete(preview)
	if done:
		var title := "今日送菜最远送到天上" if special else "三只碗终于坐齐了"
		var text := "吴婶说他瞄的是屋檐，阿柚坚持是自己改的地址。" if special else "最后一颗靠"+method+"。吴婶又多添了一副筷子。"
		if not mark("E13",title,text,stamps,method,confirm,proof,"猫窝" if special else "檐碗"): _restore(); return
	else:
		if diary.confirm("","",[],confirm)<0: _restore(); return
		say(NAMES[i]+"收到了。    %d / 3"%data.chain.size(),"accept")
	view.burst(bowls[i].position)
	_release()

func retake() -> void:
	if state!="net" or not holds("rice"): return
	state="hand"
	call_cat(host.feet+Vector3.RIGHT*1.2)

func _restore() -> void:
	_release()
	state = "hand"
	host.locked = ""
	say("存档写入失败，这一颗先放回手里。")

func _distance(gap: Dictionary) -> String:
	if gap.is_empty(): return ""
	if gap.filled: return NAMES[gap.index]+"已有了"
	if gap.height>0.01: return "低了 %.1f 米"%gap.height
	if gap.has("point"):
		var depth: float=gap.side-flight.radius(data,gap.index)
		if depth>0: return "离碗沿 %.1f 米"%maxf(depth,0.1)
	return ""

func _miss(hit: Dictionary) -> void:
	data.miss += 1
	data.previous = hit.p
	data.last_result=_distance(_last_gap) if hit.hit==-1 else ""
	if data.miss==1:
		var dir: Vector3=hit.p-data.leaf
		dir.y=0
		data.frog_hint=dir.normalized()*0.44
	view.burst(hit.p)
	if hit.hit==-4:
		flight.wet(data)
		data.pond = true
		if host.sites.pond.dog.splash(diary.state.day,hit.p):
			diary.news("splash","空着的狗碗","咚！大黄扔下饭碗，去听汤圆落水的声音了。",3)
		else:
			diary.news("splash","鲸停下看了十八秒","水面留了两圈金泡。下一竿试试。",3)
		say("云鲸停了十八秒，下一批鱼影多了甜味。","water")
	elif hit.hit==-3:
		say("被实物挡住了。换个角度试试。","knock")
	else:
		var detail: String=data.last_result
		if detail.is_empty(): detail="落在了地上"
		if _caught and _last==2:
			say(detail+"。再试时，瞄准鲸碗前面的小青圈。","drop")
		elif _last_gap.get("filled",false):
			say(detail+"。还在飞时，按 J 请阿柚换一桌。","drop")
		elif _caught:
			say(detail+"。阿柚接过一次了，重新来吧。","drop")
		else:
			say(detail+"。试试荷叶，或在空中按 J 请猫接。","drop")
	data.issued = ""
	host.drop()
	_release()
	diary.save()

func _release() -> void:
	_trail={}
	_cat_ready = false
	_caught = false
	_bounced = false
	_would_miss = false
	_first = -1
	_last = -1
	_last_prediction = -1
	_last_gap={}
	state = "free"
	host.locked = ""
	forecast = {}
	shot = {}
	_placing = false
	_timer = 0.0
	if diary.state.world.square.cat_home=="kitchen": diary.state.world.square.cat_at = CAT

func recall() -> void:
	if _placing:
		_arrange()
		return
	if data.issued=="" or not holds("rice"): return
	data.issued = ""
	host.drop()
	_release()
	say("没上桌的那份回到了锅里。","paper")
	diary.save()

func cancelled() -> void:
	forecast = {}
	if _placing:
		_placing = false
		host.locked = ""

func on_shift(new_day: bool) -> void:
	if state in ["cat","air","guide","rope","climb"]: _restore_safe()
	if new_day and state=="free" and host.sites.square.data.cat_home=="kitchen":
		host.sites.square.data.cat_home="nest"

func guest_at_nest() -> bool:
	if data.get("guest_day",0)!=diary.state.day or state!="free": return false
	if host.sites.square.data.cat_home!="nest" or not close(host.sites.square.SEAT,14): return false
	return flight.complete(data) and (not host.sites.has("pond") or host.sites.pond.state=="free")

func _restore_safe() -> void:
	_release()
	if holds("rice"): state = "hand"

func leaving() -> void:
	if state in ["cat","air","guide","rope","climb"]: _restore_safe()

func motion(v: Vector3,_dt: float) -> Vector3:
	if state=="climb": return Vector3.ZERO
	if data.raised and host.feet.distance_to(Kitchen.STEEL+Vector3.UP*2.96)<0.84:
		if absf(v.x)+absf(v.z)>0.1 or v.y>0:
			data.raised = false
		else:
			host.controls.velocity_y = 0
			return Vector3.ZERO
	if not data.raised and host.feet.y>0 and _last_foot.y>data.leaf.y and host.feet.y<=data.leaf.y and v.y<0 and flight.horizontal(host.feet,data.leaf)<=Flight.LEAF_RADIUS:
		host.controls.velocity_y = 13.28
		return Vector3(v.x*0.64,13.28,v.z*0.64)
	return v

func tick(dt: float) -> void:
	clock += dt
	_timer = maxf(0,_timer-dt)
	view.caught.visible = _timer>0
	if state=="air":
		_carry += dt
		while _carry+0.0000001>=Flight.STEP and state=="air":
			_air_step()
			flight.clock(data,Flight.STEP)
			_carry -= Flight.STEP
	else: flight.clock(data,dt)
	_last_foot = host.feet
	if state=="climb":
		progress += dt
		host.player.position = _ladder.lerp(Kitchen.LEDGE,clampf(progress/1.32,0,1))
		host.controls.velocity_y = 0
		if progress>=1.32:
			state = "hand" if holds("rice") else "free"
			host.locked = ""
	elif state=="rope":
		progress += dt
		if progress>=2.32:
			shot = {"p":view.basket.position,"v":Vector3.DOWN*0.7,"time":0.0,"bounce":false,"relay":false,"lift":false}
			if flight.horizontal(shot.p,bowls[2].position)<=flight.radius(data,2): _accept(2,"绳篮")
			else: _miss({"p":shot.p,"hit":-1})
	elif state=="guide":
		progress += dt
		if progress>=_guide: _accept(2,"围兜")
	if not data.pond and holds("rice") and close(Flight.PIER,14): data.pond = true
	if _placing:
		host.hud.hint = "左键  移动荷叶    右键  取消"
	elif holds("rice"):
		if host.press.aiming() and state in ["hand","cat"]: forecast = _forecast(_new_shot())
		elif state not in ["air","guide"]: forecast = {}
		if state=="cat": host.hud.hint = "瞄青圈，看见「能接」再松手" if data.dishes[2]=="" else "阿柚接住了    再瞄一次送出去"
		elif state=="air": host.hud.hint = "空格 / J  阿柚接力     G  抄篓" if not host.item().get("relayed",false) else "已接过一次    G  抄篓"
		elif state=="net": host.hud.hint="字牌接住了    E 取回     R 收回公厨"
		elif state=="hand": host.hud.hint = "汤圆    轻点放下   长按瞄准    Q 挪叶    R 收回"
	view.animate(self,dt)
	view.food.visible = holds("rice")
	if not view.food.visible: return
	match state:
		"net":
			var id: String=host.item().net
			view.food.position=diary.state.world.letters.ground[id].p+Vector3.UP*(Flight.RAIL_HEIGHT[id]+0.15)
		"air": view.food.position = shot.p
		"guide": view.food.position = shot.p.lerp(bowls[2].position,progress/_guide)
		"cat": view.food.position = _relay
		"rope": view.food.position = view.basket.position+Vector3.UP*0.09
		_:
			var hand: Vector3 = host.sites.people.visitor.socket("serve").global_position
			view.food.position = hand+Vector3.UP*0.23
			if host.press.aiming(): view.food.position = _new_shot().p

func overlay(h) -> void:
	if _placing:
		var p: Vector3 = host.eye.floor_hit(host.cursor,0.15)
		if host.eye.visible_at(p): h.draw_circle(host.eye.screen(p),20,h.Yellow,false,2.5)
	if not holds("rice") and not close(SERVE,4): return
	if data.miss>=1 and not data.trace.is_empty():
		draw_track(h,data.trace,-1,true)
		if data.last_result!="" and host.eye.visible_at(data.previous) and not host.press.aiming():
			_tag(h,host.eye.screen(data.previous),"上次  "+data.last_result,Color("65372dda"))
	if state=="cat" and data.dishes[2]=="" and not data.pond:
		_lead(h)
	if not forecast.is_empty() and host.press.aiming():
		draw_forecast(h,forecast)
		var p: Vector3 = forecast.p
		if host.eye.visible_at(p):
			var end: Vector2 = host.eye.screen(p)
			var will: bool = forecast.hit>=0 or forecast.hit==Flight.NET
			h.draw_circle(end,10,h.Green if will else h.Red)
			h.draw_circle(end,7,h.Yellow if will else h.Cream,false,2.2)
			var label: String = NAMES[mini(2,forecast.hit)]+"  能接" if forecast.hit>=0 else "差一点"
			if forecast.hit==Flight.NET: label=forecast.letter+"  接住"
			if not will:
				var reason:=_distance(forecast.get("gap",{}))
				if reason!="": label=reason
				if forecast.hit==-3: label="被挡住了"
			else:
				var pts:=PackedVector2Array([end+Vector2(-4,0),end+Vector2(-1,3),end+Vector2(5,-4)])
				h.draw_polyline(pts,h.Cream,2.0,true)
			_tag(h,end,label,h.Green if will else h.Red)

func _tag(h,point: Vector2,copy: String,ink: Color) -> void:
	var w: float=h.width(copy,16)+24
	var at:=Vector2(clampf(point.x-w/2,14,h.size.x-w-14),clampf(point.y+18,84,h.size.y-186))
	h.patch(at,Vector2(w,31),ink)
	h.print_at(at+Vector2(w/2,22),copy,16,h.Cream,true)

func _lead(h) -> void:
	# 猫接后的新段参考时间为 1.04 秒。这里只画预测位置，仍要靠玩家自己调整。
	var aim:=flight.bowl(data,2,1.04)
	if not host.eye.visible_at(aim): return
	var next: Vector2=host.eye.screen(aim)
	var at: Vector2=host.eye.screen(bowls[2].position)
	var water:=Color("7dfbdc")
	if next.distance_to(at)>17:
		for i in range(0,9,2):
			h.draw_line(at.lerp(next,i/10.0),at.lerp(next,(i+1)/10.0),h.Ink,3.4,true)
			h.draw_line(at.lerp(next,i/10.0),at.lerp(next,(i+1)/10.0),water,1.7,true)
	h.draw_circle(next,14,h.Ink,false,5,true)
	h.draw_circle(next,14,water,false,2.7,true)
	h.draw_circle(next,2.6,water)

func draw_forecast(h,path: Dictionary) -> void:
	draw_track(h,path.track,path.split,false)
	if not path.has("corner"): return
	var a: Vector3=path.corner
	var b: Vector3=a+path.turn
	if not host.eye.visible_at(a) or not host.eye.visible_at(b): return
	var start: Vector2=host.eye.screen(a)
	var axis: Vector2=start.direction_to(host.eye.screen(b))
	if axis==Vector2.ZERO: return
	var end: Vector2=start+axis*40
	for pt in [start,end-axis*10+axis.orthogonal()*7,end-axis*10-axis.orthogonal()*7]:
		h.draw_line(pt,end,Color("4a301b"),7.5,true)
		h.draw_line(pt,end,h.Yellow,4.0,true)

func draw_track(h,track: PackedVector3Array,split: int,old: bool) -> void:
	for j in range(1,track.size()):
		if j%2==0 or not host.eye.visible_at(track[j]) or not host.eye.visible_at(track[j-1]): continue
		var a: Vector2 = host.eye.screen(track[j-1])
		var b: Vector2 = host.eye.screen(track[j])
		var color: Color = Color("ffd657") if split!=-1 and j>split else Color("fffbe1")
		if old: color = Color("efb59496")
		h.draw_line(a,b,Color("4d382566"),4.4,true)
		h.draw_line(a,b,color,2.4,true)
		if split!=-1 and j>split and not old: h.draw_line(a+Vector2.RIGHT*4,b+Vector2.RIGHT*4,color,1.6,true)
