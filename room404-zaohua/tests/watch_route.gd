extends "res://tests/lease.gd"
## Exercise the earned six-night checkpoint plus the 18 distinct receipt branches.
func _ready()->void:
	game=GlobalState
	grid=PowerGridManager
	game.initialize()
	RuleNotebook.save_path=""
	RuleNotebook.unlocked.clear()
	RuleNotebook.truth_ids.clear()
	RuleNotebook.checkpoint.clear()
	DeviceAdapter.select(false)
	game.director.rng.seed=125
	game.new_run()
	for day:int in range(1,7):
		_night(day)
	check(s.night==7 and game.friendship()>=3,"earned seventh night")
	for n:int in range(1,11): game.learn("T%02d"%n)
	game.open_door()
	check(s.panel=="boss","seventh-night checkpoint not reachable")
	_edge_cases()
	print("WATCH CHECKS | assertions=",checks," failures=",failures)
	get_tree().quit(1 if failures else 0)

func _fail(code:String, at_sleep:bool=false) -> void:
	var old_s:Dictionary=GlobalState.s
	check(old_s.panel=="death","expected "+code+" loss")
	var actual:=str(RuleNotebook.endings[old_s.receipt].id).get_slice("~",0).get_slice("/",0)
	check(actual==code, "receipt %s expected, got %s"%[code,actual])
	if at_sleep: check(old_s.fail_clock=="03:33","sleep failure time")
	GlobalState.advance(1.99)
	check(old_s.panel=="death","death sequence cut short")
	GlobalState.advance(.02)
	check(old_s.panel=="fail" and old_s.receipt in RuleNotebook.unlocked,"receipt not recorded")
	var retry_boss:bool=old_s.night==7
	GlobalState.action("retry")
	var after:Dictionary=GlobalState.s
	check(after.night==(7 if retry_boss else 1),"wrong retry checkpoint")
	check(after.panel==("boss" if retry_boss else "play"),"wrong retry panel")
	check(after.truth_ids.size()==10 and old_s.receipt in after.unlocked,"lost notebook or receipts")

func _edge_cases() -> void:
	# Start from the real earned checkpoint of the last complete route.
	var before:Dictionary=GlobalState.s.items.duplicate()
	_check_profile()
	GlobalState.lose("16","boss")
	_fail("16")
	check(GlobalState.s.items==before,"checkpoint inventory mismatch")
	GlobalState.action("home")
	GlobalState.action("start")
	check(GlobalState.s.panel=="boss","cannot continue saved boss")
	GlobalState.action("restart")
	GlobalState.begin_night(7)
	GlobalState.interact("door")
	GlobalState.advance(14.99)
	check(GlobalState.s.panel=="betrayal","low affinity ending too short")
	GlobalState.advance(.02)
	check(GlobalState.s.panel=="fail" and RuleNotebook.betrayed and RuleNotebook.checkpoint.is_empty(),"betrayal missing")
	GlobalState.action("retry")
	check(GlobalState.s.night==1,"betrayal retry must restart")
	for mobile:bool in [false,true]:
		DeviceAdapter.select(mobile)
		GlobalState.new_run()
		var total:=12. if mobile else 10.
		GlobalState.knock({"id":1,"fake":true})
		GlobalState.action("pause")
		GlobalState.advance(20.)
		check(GlobalState.s.visit_time==total,"pause timer not frozen")
		GlobalState.action("resume")
		GlobalState.action("book")
		GlobalState.advance(1.)
		check(GlobalState.s.visit_time==(11.75 if mobile else 9.),"book timer rate")
		GlobalState.action("back")
		GlobalState.advance(float(GlobalState.s.visit_time)-.001)
		check(GlobalState.s.panel=="play","premature unanswered failure")
		GlobalState.advance(.002)
		_fail("V01")
		GlobalState.begin_night(2)
		GlobalState.interact("breaker")
		GlobalState.action("switch_altar")
		GlobalState.advance(DeviceAdapter.deadline(4.)-.01)
		check(GlobalState.s.panel=="play","premature overload")
		GlobalState.advance(.02)
		_fail("12")
		GlobalState.begin_night(3)
		PowerGridManager.toggle("altar")
		PowerGridManager.tick(DeviceAdapter.deadline(12.)-.01)
		check(PowerGridManager.level==0,"premature low resolution")
		PowerGridManager.tick(.02)
		check(PowerGridManager.level==1,"missing low resolution")
		PowerGridManager.tick(DeviceAdapter.deadline(13.)-.02)
		check(not RuleNotebook.corrupted,"premature corruption")
		PowerGridManager.tick(.02)
		check(RuleNotebook.corrupted and PowerGridManager.level==2,"missing corruption")
		GlobalState.knock({"id":6,"fake":true})
		GlobalState.advance(1.)
		check(is_equal_approx(float(GlobalState.s.visit_time),total-1.5),"corruption pressure")
		PowerGridManager.toggle("altar")
		GlobalState.take("incense",3)
		for j:int in 3: GlobalState.interact("altar")
		check(not RuleNotebook.corrupted and PowerGridManager.incense==0,"three offerings did not cleanse")
		GlobalState.interact("door")
		GlobalState.advance(3.)
		check(is_equal_approx(float(GlobalState.s.frost),.85),"lens frost")
		GlobalState.action("accept")
		_fail("V06")
	DeviceAdapter.select(false)
	GlobalState.new_run()
	GlobalState.fire("stool")
	_fail("00")
	GlobalState.fire("altar")
	_fail("03")
	GlobalState.reveal("tv")
	GlobalState.fire("tv")
	_fail("02")
	GlobalState.reveal("tv")
	GlobalState.advance(9.99,"tv")
	check(GlobalState.s.panel=="play","TV timeout early")
	GlobalState.advance(.02,"tv")
	_fail("G01")
	for tag:String in ["mirror","bed"]:
		for fake:bool in [false,true]:
			for i:int in 64:
				GlobalState.new_run()
				GlobalState.reveal(tag)
				if (GlobalState.s.ghosts[tag]=="fake")==fake: break
			check((GlobalState.s.ghosts[tag]=="fake")==fake,"cannot produce "+tag)
			if not fake:
				GlobalState.fire(tag)
				_fail("04" if tag=="mirror" else "05")
			elif tag=="bed":
				GlobalState.interact("bed")
				_fail("07")
			else:
				GlobalState.advance(10.01)
				_fail("08")
	GlobalState.reveal("bed")
	GlobalState.advance(10.01)
	_fail("G03")
	for id:int in [4,5,7]:
		GlobalState.knock({"id":id,"fake":true})
		GlobalState.interact("door")
		GlobalState.action("reject")
		if id==5: GlobalState.fire("trash")
		else: GlobalState.advance(10.01)
		_fail({4:"11",5:"13",7:"09"}[id])
	# Bedtime ordering is tested with a deliberately unsafe room fixture.
	GlobalState.begin_night(3)
	s.ready=true
	game.director.next=game.director.waves.size()
	s.anomaly="stool"
	s.locked=false
	PowerGridManager.toggle("altar")
	PowerGridManager.tick(25.)
	check(Sleep.check(s,PowerGridManager)=="09","door must precede altar")
	s.locked=true
	GlobalState.interact("bed")
	GlobalState.advance(1.89)
	check(s.panel=="sleep" and s.eyelids>0,"bad sleep timing")
	GlobalState.advance(.02)
	_fail("G04",true)
	s.ready=true
	game.director.next=game.director.waves.size()
	s.anomaly="white"
	GlobalState.interact("bed")
	GlobalState.advance(1.91)
	_fail("10",true)
	s.spoken_rule=Sleep.ONLY_ALTAR
	s.override_rule=Sleep.NONE
	check(Sleep.requirement(s)==Sleep.NONE,"seal must override spoken rule")
	game.take("dumpling")
	game.labor.use_item("")
	check(Sleep.check(s,PowerGridManager)=="" and s.forgiven and not s.ate,"dumpling not applied")
	check(Sleep.check(s,PowerGridManager)=="12","dumpling consumed twice")
	check(RuleNotebook.unlocked.size()==18,"expected 18 distinct receipts")
	print("WATCH EDGES | receipts=",RuleNotebook.unlocked.size()," retry, betrayal, overload, corruption, visitor, sleep, clock boundaries")

func _check_profile() -> void:
	# Never touch save.json. The isolated test folder retains the bad fixture and
	# backup for inspection when the profile loader changes.
	var name := "user://watch-test-%d-%d.json" % [OS.get_process_id(),Time.get_ticks_usec()]
	var checkpoint := RuleNotebook.checkpoint.duplicate(true)
	RuleNotebook.save_path=name
	RuleNotebook.save()
	RuleNotebook.save()
	check(FileAccess.file_exists(name+".bak"),"checkpoint backup missing")
	var file:=FileAccess.open(name,FileAccess.WRITE)
	if not file:
		check(false,"unable to create test profile")
		RuleNotebook.save_path=""
		return
	file.store_string("{}")
	file.close()
	RuleNotebook.checkpoint={}
	RuleNotebook.truth_ids=[]
	RuleNotebook.read_profile()
	check(RuleNotebook.truth_ids.size()==10,"broken primary lost clues")
	check(RuleNotebook.checkpoint==checkpoint,"backup did not restore boss checkpoint")
	RuleNotebook.save_path=""
