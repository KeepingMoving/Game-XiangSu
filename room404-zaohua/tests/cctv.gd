extends Node
## The six incident files are independent of the original six film IDs.
const IDS := ["ending_door_open","ending_taboo_504","ending_tv_channel4","ending_chore_neglect","ending_landlady_assimilate","ending_true_checkout"]
const AWARDS := ["ach_open_door","ach_loose_lips","ach_midnight_viewer","ach_lazy_tenant","ach_300_rmb_worth","ach_nail_house"]
var game:Node
var s:Dictionary:
	get: return game.s
var checks:=0
var errors:=0
var events:Array=[]
var captures:=0

func check(ok:bool, why:String)->void:
	checks+=1
	if not ok:
		errors+=1
		if errors<12: push_error(why)

func _ready()->void:
	game=GlobalState
	game.initialize()
	RuleNotebook.save_path=""
	RuleNotebook.roll.reset({})
	game.effect.connect(func(kind:String,value:Variant)->void:
		if kind=="freeze_frame":captures+=1
		events.append([kind,value]))
	game.new_run()
	game.knock({"id":2,"fake":true})
	game.open_door()
	game.action("respond")
	check(s.get("responding",false),"The three neutral responses cannot be reached")
	check(has_node("/root/EndingDatabase"),"The six incident records are unavailable")
	if errors==0:
		_test_registration()
		_test_door()
		_test_tv()
		_test_chores()
		_test_seventh()
		_test_resume()
		_test_save()
	print("CCTV RULES • ",checks," checks • failures=",errors)
	get_tree().quit(int(errors>0))

func _test_registration()->void:
	game.home()
	check(not game.trigger_ending("missing","04:01") and not s.ending_id,"Unknown case must not write a result")
	for i:int in 6:
		game.new_run()
		check(game.trigger_ending(IDS[i],"03:14"),"Direct trigger rejected "+IDS[i])
		check(s.ending_time==("06:00" if i==5 else "03:14"),"Snapshot time changed")
		check(s.ending_first and s.case_achievements.has(AWARDS[i]),"Wrong unlock "+IDS[i])
		check(not game.trigger_ending(IDS[0],"00:22"),"Second ending replaced the first")
		check(captures==i+1,"Expected exactly one capture")
		game.action("home")
		check(s.panel=="ending","Early input before stamp")
		game.advance(1.24)
		game.action("home")
		check(s.panel=="menu","Exit did not release ending")
	check(s.case_achievements.size()==6 and s.final_ids.is_empty() and s.ach_ids.is_empty(),"Film or honor progress was forged")
	game.new_run()
	game.trigger_ending(IDS[1],"27:90")
	check(s.ending_time=="03:14" and not s.ending_first,"Invalid clock fallback or duplicate reward")

func _door(id:int,fake:bool,night:int)->void:
	game.new_run()
	if night!=1:game.begin_night(night)
	game.knock({"id":id,"fake":fake})
	game.open_door()
	game.action("respond")

func _test_door()->void:
	for mobile:bool in [false,true]:
		DeviceAdapter.select(mobile)
		_door(2,false,4)
		var total:float=s.visit_time
		game.advance(1.8)
		var observed:int=s.vigilance
		check(observed>0 and observed<100,"No real-time interview pressure")
		_door(2,true,4)
		game.advance(1.8)
		check(observed==s.vigilance,"The meter exposed a hidden identity")
		game.action("questioning")
		game.action("ask_0")
		game.action("respond")
		check(s.visit_time>total and s.vigilance<observed,"Asking a new question should ease clock pressure")
		s.visit_time=.024
		s.clock="03:14"
		var start:int=captures
		var book:int=s.unlocked.size()
		events.clear()
		game.action("response_2")
		check(s.taboo_index==2 and s.vigilance==100 and s.ending_id==IDS[1],"No instantaneous verdict")
		for id:String in ["response_0","response_2","listen","ask_1","accept","reject","home","retry","pause","archive","back","monitor","give"]:
			game.action(id)
		game.answer("accept")
		game.advance(.399)
		check(s.panel=="peek" and s.asked_ids==[0] and not s.overlay and is_equal_approx(s.visit_time,.024) and s.clock=="03:14","Taboo fallthrough, clock or input leak")
		check(not events.any(func(e:Array)->bool:return e[0] in ["interview","breach","voice"]),"Normal dialogue after reveal")
		game.advance(.01)
		check(events.count(["sfx","signal_drop"])==1,"Missing power cut at 0.4")
		game.advance(.76)
		check(s.panel=="ending" and s.ending_time=="03:14" and s.unlocked.size()==book and captures==start+1,"Must cut directly to the correct file")
		game.advance(.75)
		game.action("retry")
		check(s.panel=="play" and s.night==1 and not s.ending_id and s.taboo_index<0,"New lease did not reset")
	DeviceAdapter.select(false)
	_door(1,true,1)
	game.action("response_2")
	check(s.ending_id==IDS[0],"Unverified door opening")
	_door(1,false,1)
	game.action("questioning")
	game.action("ask_0")
	game.action("respond")
	game.action("response_2")
	check(not s.ending_id and s.panel=="play","A verified door can open")
	_door(2,false,4)
	game.action("response_1")
	check(not s.ending_id and s.panel=="play" and s.locked,"Polite refusal did not end the visit")
	_door(2,true,4)
	game.action("response_0")
	check(s.defense=="dark" and s.panel=="play" and not s.ending_id,"Original defense was bypassed")

func _test_tv()->void:
	game.new_run()
	game.begin_night(3)
	if not PowerGridManager.circuits.tv: PowerGridManager.toggle("tv")
	if PowerGridManager.overload>0: PowerGridManager.toggle("light")
	game.interact("tv")
	game.action("channel_4")
	game.advance(3.5)
	check(not s.ending_id,"TV before 02:00")
	game.director.elapsed=1080.
	game.sync()
	s.ghosts.tv="real"
	s.ghost_time.tv=20.
	game.advance(3.1)
	check(not s.ending_id and s.snow_exposure==0.,"The membership card is not a snow screen")
	s.ghosts.clear()
	s.ghost_time.clear()
	s.broken.append("tv")
	game.advance(.8)
	check(s.snow_exposure==0.,"A broken screen cannot emit snow")
	s.broken.clear()
	game.advance(1.5)
	PowerGridManager.toggle("tv")
	PowerGridManager.toggle("tv")
	check(s.snow_exposure==0.,"Brief power cycle should reset eye contact")
	game.advance(1.6)
	game.action("channel_2")
	game.action("channel_4")
	game.advance(1.6)
	check(not s.ending_id,"Two short glances counted as one")
	game.action("back")
	check(s.snow_exposure==0.,"The TV panel retained exposure after closing")
	game.advance(.1,"")
	game.advance(1.5,"tv")
	check(not s.ending_id,"Looking away must reset exposure")
	game.advance(1.6,"tv")
	check(s.ending_id==IDS[2],"No fourth-channel interruption at 02:00")

func _test_chores()->void:
	game.new_run()
	game.begin_night(5)
	game.action("skip_cleaning")
	check(not s.ending_id,"Cannot abandon chores from movement")
	game.interact("bed")
	game.action("skip_cleaning")
	check(s.ending_id==IDS[3],"Refusing to clean at bedtime")
	game.new_run()
	game.action("jobs")
	game.action("skip_cleaning")
	check(not s.ending_id,"Opening the list alone must not cost a lease")

func _call(number:int)->void:
	for digit:String in str(number):game.action("dial_"+digit)
	game.action("place_call")

func _test_seventh()->void:
	game.new_run()
	game.begin_night(7)
	game.action("sign_extension")
	check(not s.ending_id,"Cannot sign through the closed desk")
	game.interact("desk")
	game.action("supplement")
	game.action("sign_extension")
	check(s.ending_id==IDS[4] and RuleNotebook.checkpoint.is_empty(),"Signed unlimited lease")
	game.new_run()
	game.begin_night(7)
	check(game.prompt("phone")!="","Phone inaccessible at checkout")
	game.interact("phone")
	_call(401)
	game.advance(.15)
	game.action("hang_up")
	game.advance(6.)
	check(s.verified_calls.is_empty(),"Interrupted call counted")
	for number:int in [401,401,403,402,408,404,405,406,407]:
		check(not s.ending_id,"Premature checkout, duplicate number counted")
		events.clear()
		_call(number)
		game.advance(8.)
		if number!=407:game.action("hang_up")
	check(events.count(["sfx","hang"])==1,"Last callback had multiple hang-ups")
	check(s.panel=="checkout" and s.clock=="06:00" and not s.overlay,"No landing before checkout")
	game.action("back")
	game.action("jobs")
	check(s.panel=="checkout" and not s.overlay,"Input bypassed the final camera")
	game.advance(2.4)
	check(s.verified_calls.size()==8 and s.ending_id==IDS[5] and s.ending_time=="06:00","Complete verification must close the lease")
	check(RuleNotebook.checkpoint.is_empty(),"Stale boss checkpoint")

func _test_resume()->void:
	RuleNotebook.save_path="user://test-landing-"+str(Time.get_ticks_usec())+".json"
	game.new_run()
	game.begin_night(7)
	game.home()
	game.action("start")
	check(s.night==7 and s.panel=="play" and s.clock=="05:59","Continue forced a door before inspection")
	game.new_run()
	game.befriend("bed")
	game.begin_night(7)
	game.interact("phone")
	_call(401)
	game.advance(6.)
	game.action("hang_up")
	_call(402)
	game.advance(.18)
	game.home()
	RuleNotebook.checkpoint={}
	RuleNotebook.read_profile()
	game.action("start")
	check(s.panel=="play" and s.verified_calls==[1] and not s.off_hook,"Completed call lost or interrupted call credited on disk resume")
	game.open_door()
	game.home()
	RuleNotebook.checkpoint={}
	RuleNotebook.read_profile()
	game.action("start")
	check(s.panel=="boss" and s.night==7,"A corridor save no longer retries the corridor")
	RuleNotebook.save_path=""

func _test_save()->void:
	RuleNotebook.save_path="user://test-cctv-"+str(Time.get_ticks_usec())+".json"
	RuleNotebook.finish(6)
	RuleNotebook.case_ids.clear()
	RuleNotebook.read_profile()
	check(RuleNotebook.case_ids.size()==6 and RuleNotebook.roll.ending_ids==["END_06"],"Records must round-trip independently")
	var old:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(RuleNotebook.save_path))
	old.erase("case_ids")
	var file:=FileAccess.open(RuleNotebook.save_path,FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	RuleNotebook.read_profile()
	check(RuleNotebook.case_ids.is_empty() and RuleNotebook.roll.ending_ids==["END_06"],"A prior permanent lease unlocked the new good ending")
	RuleNotebook.save_path=""
