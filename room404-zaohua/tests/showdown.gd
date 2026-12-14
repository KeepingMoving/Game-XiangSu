extends Node
## Check the combat->story boundary with real meshes, aim tags, economy, and the production arena.
## Freeze only the scene's automatic clock. The encounter below steps with real intervals between actions.
const Teardown:=preload("res://tests/scene_teardown.gd")
const Scene:=preload("res://scenes/MainMenu.tscn")
const Belt:=preload("res://scripts/lease/inventory.gd")
var host:Node
var failures:=0
var checks:=0
var gs:Node
var s:Dictionary:
	get:return gs.s
var battle:Node:
	get:return host.arena
var run:=1
var user:Dictionary={"pos":Vector3(0,0,2.54),"forward":Vector3.FORWARD,"speed":0.,"grounded":true,"firing":false,"focus":""}

func check(ok:bool,msg:String)->void:
	checks+=1
	if ok:return
	failures+=1
	if failures<20:push_error("Route %d mobile=%s panel=%s / %s"%[run,s.mobile,s.panel,msg])

func _ready()->void:
	gs=GlobalState
	gs.initialize()
	RuleNotebook.save_path=""
	RuleNotebook.checkpoint.clear()
	RuleNotebook.roll.reset({})
	gs.home()
	host=Scene.instantiate()
	add_child(host)
	host.set_physics_process(false)
	host.set_process(false)
	for mobile:bool in [false,true]:
		DeviceAdapter.select(mobile)
		RuleNotebook.options.mobile=mobile
		for no:int in [2,1,3,4,5,6,7,8,9,10,11,12]:
			run=no
			await route(no)
			gs.home()
			await get_tree().process_frame
			await get_tree().physics_frame
		check(RuleNotebook.roll.ending_ids.size()==6 and "ACH_20" in RuleNotebook.roll.ids,"all six exits")
	# Reproduce the two rapid exits even if this host is fast enough to miss the race.
	for key:String in ["deposit","relief"]:
		gs.voice(key)
		check(AudioManager.speech.stream!=null,"checkout voice started: "+key)
		gs.home()
		check(not AudioManager.speech.playing and AudioManager.speech.stream==null,"checkout voice stopped: "+key)
	await Teardown.release(host)
	check(not is_instance_valid(host),"checkout scene unloaded before exit")
	print("SHOWDOWN • ",checks," assertions • failures=",failures," • ends ",RuleNotebook.roll.ending_ids)
	get_tree().quit(1 if failures else 0)

func step(seconds:float)->void:
	for i:int in roundi(seconds*60.):
		if not battle or s.panel!="boss":break
		battle.advance(1./60.,user)
	if battle and s.panel=="boss":
		s.boss=battle.snapshot()
		s.phase=s.boss.phase
	gs.sync()

func update()->void:
	host.room.present(s,.05)
	await get_tree().physics_frame
	await get_tree().process_frame

func pos(where:Vector3)->void:
	user.pos=where
	host.player.position=where+Vector3.UP*.02
	user.forward=Vector3.FORWARD

func sight(key:String)->Dictionary:
	if not battle or key not in battle.targets:
		check(false,"missing "+key)
		return {"fire":"","item":""}
	var dir:Vector3=(battle.targets[key]-host.player.camera.global_position).normalized()
	host.player.yaw=atan2(-dir.x,-dir.z)
	host.player.pitch=asin(dir.y)
	host.player.look(Vector2.ZERO,1.)
	user.forward=dir
	var points:Dictionary=host.room.targets.duplicate()
	points.merge(battle.targets,true)
	var aim:Dictionary=host.player.scan(points,DeviceAdapter.is_mobile)
	check(aim.fire==key,"%s seen as %s from %s"%[key,aim.fire,user.pos])
	return aim

func strike(key:String,count:int)->void:
	for i:int in count:
		if not battle:return
		await update()
		var hit:Dictionary=sight(key)
		if hit.fire!=key:return
		gs.fire(hit.fire)
		step(.22)

func route(no:int)->void:
	gs.new_run()
	user.firing=false
	user.focus=""
	user.speed=0.
	user.grounded=true
	gs.befriend("bed")
	if no!=2:
		for who:String in ["tv","altar","mirror","elder","liu","wang","guard"]:gs.befriend(who)
	if no==3:
		gs.begin_night(6)
		for code:String in ["T01","T08","T10"]:gs.learn(code)
		for key:String in s.jobs:gs.complete(key)
		gs.interact("phone")
		for digit:String in "12345":gs.action("dial_"+digit)
		gs.action("place_call")
		gs.action("back")
	if no in [6,7]:
		for i:int in (5 if no==6 else 4):gs.learn("T%02d"%(i+1))
	if no==4:
		gs.take("money")
		gs.take("tape")
		gs.take("smoke")
		gs.action("slot_1")
		gs.take("dumpling")
	if no==8:gs.take("dumpling")
	gs.begin_night(7)
	await update()
	if no==4:
		check("desk" in host.room.targets,"desk accessible at checkpoint")
		check("money" in Belt.stowed(s),"stored currency")
		gs.interact("desk")
		gs.action("pickup_money")
		check(Belt.has(s,"money"),"retrieved from desk")
	gs.open_door()
	if no==3:
		check(not battle and s.end_no==3 and s.panel=="finale","investigation skips arena")
		gs.advance(12.1)
		check(s.panel=="win","banner")
		return
	check(battle and s.phase==1 and s.panel=="boss","entered corridor")
	if not battle:return
	if no>=9:
		var who:String=["tv","mirror","altar","bed"][no-9]
		gs.fire(who)
		check(s.panel=="betrayal" and s.end_no==5,"indoor friendly fire: "+who)
		if who=="tv":check(s.tv_shot,"TV fire counts in the arena too")
		return
	if no==5:
		check("liu" in battle._team,"ally present")
		gs.fire("boss_ally")
		check(s.panel=="betrayal" and s.end_no==5 and RuleNotebook.betrayed,"friendly fire")
		gs.advance(14.99)
		check(s.panel=="betrayal","15 second sequence")
		gs.advance(.02)
		check(s.panel=="fail" and RuleNotebook.checkpoint.is_empty(),"gold receipt")
		return
	if no==4:check("money" in RuleNotebook.checkpoint.slots,"repacked checkpoint")
	if no==2:
		gs.fire("bed")
		check(s.panel=="boss","unoccupied station in a solo run is not an ally")
		check(s.solo and battle._team.is_empty(),"no helpers during solo route")
		for ally:Node3D in battle._hall.friends:check(not ally.visible,"no ghost ally silhouette")
	PowerGridManager.toggle("light")
	user.circuits=PowerGridManager.circuits
	user.mobile=DeviceAdapter.is_mobile
	pos(Vector3(0,0,2.54))
	step(2.92)
	if no==8:
		battle.damage()
		check(s.damage_taken and battle.deposit==200,"damage")
		gs.action("slot_1")
		gs.labor.use_item("")
		check(battle.deposit==300 and s.items.dumpling==0 and s.damage_taken,"manual heal")
		gs.action("slot_0")
	if no==2:pos(Vector3(.15,0,6.52))
	else:pos(Vector3(0,0,2.73))
	await strike("boss_meter",8)
	check(s.phase==2,"meter cleared")
	if s.phase!=2:return
	pos(Vector3(1.21,0,1.34))
	step(.44)
	await strike("boss_abacus",8)
	check(s.phase==3,"abacus cleared")
	if s.phase!=3:return
	check(battle.timer>27. and battle.timer<=(33.6 if s.mobile else 28.),"third phase clock")
	if no in [6,7]:
		user.grounded=false
		step(34.)
		check((s.panel=="finale" and s.end_no==6) if no==6 else (s.panel=="death" and s.receipt==17),"five truths required for lease loop")
		if no==7:
			gs.advance(2.1)
			gs.action("retry")
			check(battle and s.panel=="boss" and battle.phase==1 and battle.deposit==300,"retry on ordinary timeout")
		return
	pos(Vector3(7.8,0,3.23))
	step(2.15)
	await strike("boss_shadow",2)
	step(.67)
	await strike("boss_mirror",2)
	step(.58)
	check(battle and battle.snapshot().seals==3,"ordered seals")
	if not battle or not battle.snapshot().gold:return
	if no==4:
		pos(Vector3(7.8,0,-.38))
		step(.09)
		await update()
		var cash:Dictionary=sight("boss_contract")
		check(cash.item=="boss_contract","contract in reach")
		gs.action("slot_"+str(Belt.index_of(s,"money")))
		gs.labor.use_item(cash.item)
		check(s.panel=="finale" and s.end_no==4 and not Belt.has(s,"money"),"paid while stunned")
		return
	await update()
	user.focus=sight("boss_contract").fire
	user.firing=true
	user.grounded=false
	step(2.57)
	check(s.panel=="escape","continuous contract destruction")
	gs.advance(2.52)
	check(s.panel=="finale" and s.end_no==(2 if no==2 else 1),"correct branch")
	gs.advance(10.03)
	check(s.panel=="win" and RuleNotebook.checkpoint.is_empty(),"checkout, no stale checkpoint")
	if no==8:check(s.damage_taken,"healed balance never clears hit history")
	if no==2:
		check(s.damage_taken==false,"solo without taking damage")
		check("ACH_16" in RuleNotebook.roll.ids,"awarded perfect solo")
