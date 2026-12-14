extends Node
const Belt:=preload("res://scripts/lease/inventory.gd")
const Sleep:=preload("res://scripts/bed_sleep_validator.gd")
var checks:=0
var game:Node
var grid:Node
var s:Dictionary:
	get:return game.s
var seed_test:=0
var failures:=0
func check(ok:bool,what:String)->void:
	checks+=1
	if ok:return
	failures+=1
	if failures<14: push_error("%s seed %d · night %s · %s"%[what,seed_test,s.night,s.panel])

func _ready()->void:
	game=GlobalState
	grid=PowerGridManager
	game.initialize()
	RuleNotebook.save_path=""
	RuleNotebook.checkpoint={}
	game.home()
	_regressions()
	_persistence()
	var count:int=128
	if OS.get_cmdline_user_args().size()>0: count=clampi(int(OS.get_cmdline_user_args()[0]),1,512)
	for mobile:bool in [false,true]:
		DeviceAdapter.select(mobile)
		for n:int in count:
			seed_test=n
			game.director.rng.seed=n
			game.new_run()
			for day:int in range(1,7):
				_night(day)
				if failures>=14: break
			check(s.night==7 and s.panel=="play" and not RuleNotebook.checkpoint.is_empty(),"checkpoint")
			check(game.friendship()>=3,"at least three room mates always attainable")
			game.open_door()
			check(s.panel=="boss" and not s.solo,"fight")
			if failures>=14: break
	print("LEASE TESTS · ",checks," checks · ",failures," failures · ",count*2," leases")
	get_tree().quit(1 if failures else 0)

func circuit(key:String,value:bool)->void:
	if grid.circuits[key]!=value:
		game.interact("breaker")
		game.action("switch_"+key)
		game.action("back")

func set_hand(item:String)->void:
	var idx:=Belt.index_of(s,item)
	if idx<1:
		if s.items[item]:
			game.interact("desk")
			game.action("pickup_"+item)
		elif item=="incense":
			game.interact("altar_drawer")
			game.action("pickup_incense")
		elif item=="driver":
			game.interact("cabinet")
			game.action("pickup_driver")
		else: game.interact(item)
	else: game.action("slot_"+str(idx))
	check(Belt.hand(s)==item,"equip "+item)

func _visitor()->void:
	var v:Dictionary=s.visitor
	if s.ringing>0:
		game.interact("phone")
		game.action("back")
	game.open_door()
	check(s.panel=="peek" and is_equal_approx(s.visit_time,DeviceAdapter.deadline()),"fresh decision clock")
	for i:int in 3:
		var before:float=s.visit_time
		game.action("ask_"+str(i))
		check(is_equal_approx(s.visit_time-before,5. if DeviceAdapter.is_mobile else 4.) and s.asked_ids.size()==i+1,"question time")
		check(not s.visitor.answer.contains("{") and s.visitor.answer!=s.visitor.opening,"evidence "+str(v.id))
		before=s.visit_time
		game.action("ask_"+str(i))
		check(is_equal_approx(s.visit_time,before),"single bonus")
	game.action("back")
	var time:float=s.visit_time
	game.open_door()
	check(s.asked_ids.size()==3 and s.visit_time==time,"cannot refresh with E")
	game.action("ask_1")
	check(s.last_ask==1 and s.visitor.answer==v.replies[1] and s.visit_time==time,"review a previous answer")
	if not v.fake:
		if v.id==2:
			game.action("back")
			set_hand("driver")
			game.open_door()
			game.action("give")
			game.action("present_"+str(s.selected))
		else:
			game.action("accept")
			if v.id==3: game.action("reading_"+str(s.meter%2))
			if v.id==4:
				check(s.offering,"dumplings on threshold")
				game.interact("offering")
	else:
		game.action("reject")
		match int(v.id):
			2,4,5:
				circuit("light",false)
				if v.id==4:game.interact("wardrobe")
				for j:int in 51:game.advance(.1)
				if s.hiding:game.interact("wardrobe")
			3,7:
				game.action("slot_0")
				game.fire("trash")
			6: _offer()
	check(s.panel=="play" and (s.visitor.is_empty() or s.visitor!=v),"visitor "+str(v.id)+" "+str(v.fake))

func _offer()->void:
	circuit("tv",false)
	circuit("altar",true)
	if s.items.incense<3:
		game.interact("altar_drawer")
		game.action("pickup_incense")
	set_hand("incense")
	for i:int in 3: game.labor.use_item("altar")

func settle()->void:
	for i:int in 70:
		game.advance(.12)
		if s.panel=="death" or s.panel=="fail":
			check(false,"unexpected death %s (%s)"%[s.receipt,s.death_tag])
			return
		if not s.visitor.is_empty(): _visitor()
		if "bed" in s.ghosts:
			if s.ghosts.bed=="real": game.interact("bed")
			else: game.fire("bed")
		if s.ghosts.get("mirror")=="fake":game.fire("mirror")
		if not s.builds.is_empty() or not s.ghosts.is_empty(): continue
		if s.ready and (game.director.next<game.director.waves.size() or s.handled!=game.director.waves.size()):continue
		if s.visitor.is_empty():return
	check(false,"stuck in settle "+str(s.defense))

func _night(day:int)->void:
	check(s.night==day and s.jobs.size()==(2 if day<3 else 3),"labor schedule")
	if day==1:
		for i:int in 32: game.advance(10.)
		check(not s.ready and s.visitor.is_empty(),"no idle progress")
		circuit("altar",true)
		check(grid.overload==0.,"no training trip")
	if day>=4: check(s.actual_notice.contains("REAL") and s.override_rule,"blue underneath")
	if day==6: check(game.director.waves.size() in [3,4] and game.director.waves[0].id==8 and game.director.waves[0].fake,"disguise")
	for job:String in s.jobs:
		match job:
			"supper":
				set_hand("thermos")
				settle()
				set_hand("thermos")
				check(not game.labor.charge("packet",.5),"pour requires hold")
				game.labor.cancel()
				check(not game.labor.charge("packet",.8),"release resets")
				check(game.labor.charge("packet",.4),"brewed")
				check(Belt.hand(s)=="hot","noodles in hand")
				game.labor.charge("mirror",.8)
			"floor":
				if s.wet:circuit("tv",false)
				set_hand("mop")
				game.labor.charge("stain",1.5)
			"radio":
				game.interact("radio")
				for step:int in 5:game.action("tune_right")
				game.action("back")
			"bin":
				game.interact("bin")
				game.action("bin_out")
			"altar": _offer()
			"calendar":
				game.interact("table")
				game.action("flip")
				game.action("back")
			"notice":
				game.interact("notice")
				game.action("peel")
				game.action("back")
		check(job in s.done,"completed "+job)
		settle()
	if s.anomaly=="white":game.interact("altar")
	elif s.anomaly=="wire":game.fire("table")
	elif s.anomaly=="stool":game.fire("stool")
	check(s.ready and s.locked and not s.anomaly and s.handled==game.director.waves.size(),"safe bed")
	if Sleep.requirement(s):
		circuit("light",false)
		circuit("tv",false)
		circuit("altar",Sleep.requirement(s)==Sleep.ONLY_ALTAR)
	game.interact("bed")
	check(s.panel=="sleep","lying down")
	game.advance(1.89)
	check(not s.sleep_checked,"verdict waits for heart beat")
	game.advance(.64)
	check(s.panel=="morning" and s.clock=="07:00","morning no spare wait")
	game.advance(3.01)

func _regressions()->void:
	DeviceAdapter.select(false)
	game.new_run()
	game.take("mop")
	game.take("driver")
	game.take("tape")
	game.take("hot")
	check(s.slots.size()==4 and s.slots[0]=="tool" and Belt.stowed(s)==["tape"],"full bag desk")
	set_hand("tape")
	game.knock({"id":2,"fake":true})
	game.open_door()
	game.action("give")
	game.action("present_"+str(s.selected))
	check(s.taped and not s.visitor and s.tape_saved,"tape")
	game.knock({"id":3,"fake":true})
	game.open_door()
	check(s.taped and s.monitor,"screen only")
	game.action("reject")
	game.take("money")
	game.labor.use_item("trash")
	check(not s.trash and not s.visitor and not Belt.has(s,"money"),"money at threshold")
	game.begin_night(4)
	circuit("altar",false)
	game.advance(25.)
	check(grid.level==2 and RuleNotebook.corrupted,"corruption")
	_offer()
	check(grid.level==0 and not RuleNotebook.corrupted,"three real sticks")
	game.interact("notice")
	game.action("peel")
	check(s.notice==s.actual_notice and s.notice_text==RuleNotebook.rules.notices[s.actual_notice].text,"seal")
	game.action("back")
	game.new_run()
	game.begin_night(3)
	circuit("light",false)
	for j:int in 3:game.fire("brick"+str(j+1))
	check(s.bricks.is_empty() and "ACH_02" in RuleNotebook.roll.ids,"three brick shots")
	game.interact("radio")
	game.action("tune_right")
	game.advance(14.7)
	check(s.tape_heard and "T10" in s.run_truths,"listen complete")
	game.action("back")
	game.new_run()
	game.begin_night(2)
	circuit("altar",true)
	check(grid.overload==4.,"four second trip")
	game.advance(4.)
	check(s.panel=="death" and s.receipt==13,"trip")
	game.advance(2.1)
	game.action("retry")
	check(s.night==1 and s.slots==Belt.START and not s.friends,"hard restart")
	for i:int in [1,2,3,4,5,6]:
		game.new_run()
		game.begin_night(6)
		if i==3:
			for k:String in ["T01","T08","T10"]:game.learn(k)
			for job:String in s.jobs:game.complete(job)
			game.interact("phone")
			for digit:String in "12345":game.action("dial_"+digit)
			game.action("place_call")
			check(s.report,"secret call")
			game.action("back")
		elif i!=5:
			game.befriend("tv")
			if i!=2:
				game.befriend("bed")
				game.befriend("altar")
		game.begin_night(7)
		game.open_door()
		if i in [1,2]:
			game.shatter_contract()
			game.advance(2.51)
		elif i in [4,6]:
			game.finale(i)
		check(s.end_no==i and s.panel==("betrayal" if i==5 else "finale"),"ending "+str(i))
	check(RuleNotebook.roll.ending_ids.size()==6 and "ACH_20" in RuleNotebook.roll.ids,"six endings")

func _persistence()->void:
	var path:="user://test_lease_"+str(Time.get_ticks_usec())+".json"
	RuleNotebook.save_path=path
	game.new_run()
	game.befriend("tv")
	game.take("money")
	game.begin_night(7)
	RuleNotebook.save()
	RuleNotebook.checkpoint={}
	RuleNotebook.read_profile()
	check(RuleNotebook.checkpoint.get("friends",[])==["tv"] and RuleNotebook.checkpoint.get("slots",[]).has("money"),"checkpoint reload")
	var bad:=FileAccess.open(path,FileAccess.WRITE)
	bad.store_string("{")
	bad.close()
	RuleNotebook.checkpoint={}
	RuleNotebook.read_profile()
	check(RuleNotebook.checkpoint.get("friends",[])==["tv"],"atomic backup")
	check("ACH_20" in RuleNotebook.roll.ids and RuleNotebook.roll.ending_ids.size()==6,"preserved board")
	for ext:String in ["",".bak",".new"]:
		if FileAccess.file_exists(path+ext):DirAccess.remove_absolute(path+ext)
	RuleNotebook.save_path=""
