extends "res://tests/audio/apartment.gd"
## The same contract / route conditions as tests/showdown, clocked from
## physics frames instead of fast-forwarding the production mixer.
var _complete:Dictionary={}
const Corridor:=preload("res://scripts/boss/corridor_builder.gd")
var _locations:Dictionary={}

func _foley(id:String,scope:String,bus:String,player:Variant)->void:
	super(id,scope,bus,player)
	if s.panel!="boss":return
	if player is AudioStreamPlayer3D:
		_locations[id]=player.global_position
	if id in ["hall_light","hall_dark"]:
		check(_locations.get(id,Vector3.INF) in Corridor.LAMPS,"relay follows affected bulb")
	if id=="ad_jam":check(_locations.get(id,Vector3.ZERO).z>4.,"Xiaoxue in hall")
	if id=="guard_board":check(_locations.get(id,Vector3.ZERO).x>5.,"board at east doorway")
	if id=="flash_relay":check(_locations.get(id,Vector3.ZERO).x< -6.,"403 keyboard")
	if id=="seal_release":check(_locations.get(id,Vector3.ZERO).z< -3.,"contract seal position")


func _ended(id:String)->void:
	_complete[id]=true
	super(id)

var _user:Dictionary={"pos":Vector3.ZERO,"forward":Vector3.FORWARD,"speed":0.,
	"grounded":true,"firing":false,"focus":""}
var battle:Node:
	get:return game.arena

func run_case()->void:
	folder=_output
	if case_id.begins_with("end"):
		await _ending(case_id.trim_prefix("end").to_int())
	elif case_id=="receipts":
		await _receipts()
	else:await super()

func _position(pos:Vector3)->void:
	_user.pos=pos
	_user.forward=Vector3.FORWARD
	game.player.position=pos+Vector3.UP*.02

func _arena_time(seconds:float)->void:
	for frame:int in roundi(seconds*60.):
		if not battle or s.panel!="boss":return
		await get_tree().physics_frame
		battle.advance(1./60.,_user)
		if not battle or s.panel!="boss":return
		s.boss=battle.snapshot()
		s.phase=s.boss.phase
		gs.advance(1./60.)

func _face(tag:String)->Dictionary:
	check(battle and tag in battle.targets, "available "+tag)
	if not battle or not tag in battle.targets:return {"fire":"","item":""}
	var player:Node=game.player
	var aim_dir:Vector3=(battle.targets[tag]-player.camera.global_position).normalized()
	player.yaw=atan2(-aim_dir.x,-aim_dir.z)
	player.pitch=asin(aim_dir.y)
	player.look(Vector2.ZERO,1.)
	_user.forward=aim_dir
	var points:Dictionary=game.room.targets.duplicate()
	points.merge(battle.targets,true)
	var hit:Dictionary=player.scan(points,DeviceAdapter.is_mobile)
	game.aim=hit
	check(hit.fire==tag,"target "+tag+" / "+str(hit.fire))
	return hit

func _strike(tag:String,times:int)->void:
	rec.mark("strike",{"tag":tag,"count":times})
	for i:int in times:
		await get_tree().physics_frame
		var hit:=_face(tag)
		if hit.fire!=tag:return
		gs.fire(hit.fire)
		await _arena_time(.22)

func _encounter(no:int)->void:
	game.set_physics_process(false)
	PowerGridManager.toggle("light")
	_user.circuits=PowerGridManager.circuits
	_user.mobile=DeviceAdapter.is_mobile
	_position(Vector3(0.,0.,2.54))
	await _arena_time(2.92)
	if no==5:
		gs.fire("boss_ally")
		return
	_position(Vector3(.15,0.,6.52) if no==2 else Vector3(0.,0.,2.73))
	await _strike("boss_meter",8)
	check(s.phase==2,"second phase")
	if s.phase!=2:return
	_position(Vector3(1.21,0.,1.34))
	await _arena_time(.44)
	await _strike("boss_abacus",8)
	check(s.phase==3,"last phase")
	if s.phase!=3:return
	if no==6:
		_user.grounded=false
		await _arena_time(34.)
		return
	_position(Vector3(7.8,0.,3.23))
	await _arena_time(2.15)
	await _strike("boss_shadow",2)
	await _arena_time(.67)
	await _strike("boss_mirror",2)
	await _arena_time(.58)
	check(battle and battle.snapshot().seals==3 and battle.snapshot().gold,"all three seals")
	if not battle or not battle.snapshot().gold:return
	check(_played.get("seal_release",0)==3,"one release per seal")
	check(_played.get("mirror_turn",0)==1,"reflection has its own hinge sound")
	check(_locations.get("walnut_roll",Vector3.ZERO).x>7.,"walnut at stair cross")
	if no==4:
		_position(Vector3(7.8,0.,-.38))
		await _arena_time(.09)
		var cash:=_face("boss_contract")
		check(cash.item=="boss_contract","in range of contract")
		gs.action("slot_"+str(Belt.index_of(s,"money")))
		gs.labor.use_item(cash.item)
		return
	if no==1 and case_id!="end1fast":
		_user.grounded=false
		await _arena_time(4.66)
		# A nearby relay drops after two quiet seconds. The distant one times out at five.
		check(_played.get("hall_dark",0)>=2,"both sound-controlled lights switch off")
		for cue:String in ["st_fee","st_tv","st_power","st_nut","now"]:
			check(cue in _complete,"uninterrupted "+cue)
	_user.focus=_face("boss_contract").fire
	_user.firing=true
	_user.grounded=false
	await _arena_time(2.57)
	check(s.panel=="escape","escape route")

func _ending(no:int)->void:
	await reset_to(1)
	gs.befriend("bed")
	if no!=2:
		for key:String in ["tv","altar","mirror","elder","liu","wang","guard"]:gs.befriend(key)
	if no==3:
		gs.begin_night(6)
		for key:String in ["T01","T08","T10"]:gs.learn(key)
		for job:String in s.jobs:gs.complete(job)
		gs.interact("phone")
		for key:String in "12345":gs.action("dial_"+key)
		gs.action("place_call")
		check(s.report,"report filed")
		await spoken_out(.55)
		gs.action("back")
	if no==6:
		for i:int in 5:gs.learn("T%02d"%(i+1))
	if no==4:gs.take("money")
	gs.begin_night(7)
	await frames()
	rec.mark("inspection",{"end":no,"clock":s.clock})
	await wait(1.87)
	gs.open_door()
	if no!=3:
		check(battle and s.panel=="boss","corridor")
		if not battle:return
		await _encounter(no)
		game.set_physics_process(true)
		if s.panel=="escape":await wait(2.67)
	if s.panel not in ["finale","betrayal"]:
		check(false,"expected ending "+str(no))
		return
	rec.mark("ending",{"no":s.end_no,"duration":s.end_duration})
	check(s.end_no==no,"resolved ending "+str(no))
	await wait(1.68)
	await snap("ending-"+str(no))
	await wait(14.42 if no==5 else s.end_duration-.42)
	check(s.panel==("fail" if no==5 else "win") and RuleNotebook.checkpoint.is_empty(),"checkout")
	await wait(1.24)
	gs.home()
	await wait(.73)

func _receipts()->void:
	var tags:=["stool","tv","tv","altar","altar","mirror","mirror","bed","bed","bed",
		"door","bed","door","strip","door","door","door","boss","breaker","door","door","door","door"]
	var guests:={10:7,12:4,15:1,16:6,19:2,20:3,21:5,22:8}
	for i:int in tags.size():
		await reset_to(4)
		var index:int=i if i<18 else [13,15,15,14,16][i-18]
		var code:=str(RuleNotebook.endings[index].id).get_slice("~",0).get_slice("/",0)
		if i in guests:
			check(RuleNotebook.visitors[guests[i]-1].failure==code,"door failure key")
			gs.knock({"id":guests[i],"fake":true,"variant":0})
			await wait(1.64)
			gs.open_door()
			await wait(.5)
		if tags[i]=="strip":s.accident=true
		rec.mark("violation",{"code":code,"tag":tags[i],"guest":guests.get(i,0)})
		gs.lose(code,tags[i])
		await wait(2.79)
		check(s.panel=="fail" and s.receipt==index,"receipt "+code)
	check(RuleNotebook.unlocked.size()==18,"18 breach classes")
