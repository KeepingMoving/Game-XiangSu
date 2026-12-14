extends "res://tests/lease.gd"
## Domain regression for all 20 honors. Build achievements by their game actions, not by setting ids.
var seals:Dictionary={}
var counts:Dictionary={}

func _ready()->void:
	game=GlobalState
	grid=PowerGridManager
	game.initialize()
	RuleNotebook.save_path=""
	RuleNotebook.roll.reset({})
	RuleNotebook.unlocked.clear()
	RuleNotebook.truth_ids.clear()
	RuleNotebook.checkpoint.clear()
	RuleNotebook.roll.earned.connect(func(a:Dictionary)->void:seals[a.id]=seals.get(a.id,0)+1)
	DeviceAdapter.select(false)
	game.director.rng.seed=620
	game.new_run()
	_mirror_clock()
	_population()
	_meter_testimony()
	_work()
	_door_play()
	_people()
	_albums()
	_roll()
	_migration()
	print("RECOGNITION CHECKS • ",checks," assertions • ",failures," failures • honors ",seals.size()," • variants ",counts.size())
	get_tree().quit(1 if failures else 0)

func seen(n:int,expected:bool=true)->void:
	var id:="ACH_%02d"%n
	check((id in RuleNotebook.roll.ids)==expected,"honor "+id+" expected "+str(expected))

func _mirror_clock()->void:
	for fake:bool in [false,true]:
		game.begin_night(3)
		game.director.mirror_fake=fake
		game.reveal("mirror")
		game._ghost_tick(1.25,"mirror")
		check(is_equal_approx(s.ghost_time.mirror,8.75),"identical first glance at the mirror")
		if fake:
			game._ghost_tick(8.76,"mirror")
			check(s.panel=="death","impostor timeout")
		else:
			game._ghost_tick(3.1,"window")
			check("mirror" in s.friends and not s.ghost_time.has("mirror"),"give Zhou privacy")
	game.new_run()
	game.begin_night(3)
	game.director.mirror_fake=false
	game.reveal("mirror")
	game._ghost_tick(10.01,"mirror")
	check(s.panel=="play" and not s.ghosts.has("mirror") and not "mirror" in s.friends,"missed real Zhou without earning trust")
	game.new_run()

func _population()->void:
	var misled:=0
	var possible:=0
	var weather:Dictionary={}
	var notices:Dictionary={}
	var drift:Dictionary={}
	var guests:Dictionary={}
	for i:int in 384:
		game.director.rng.seed=i
		for n:int in range(1,7):
			game.begin_night(n)
			weather[s.weather]=true
			if s.notice:notices[s.notice]=true
			if game.director.distortion:drift[game.director.distortion]=true
			if n==1:check(game.director.waves.size()==1 and grid.limit==3 and grid.insured,"first night")
			if n==6:check(game.director.waves.size() in [3,4],"last roster")
			for wave:Dictionary in game.director.waves:
				guests[str(wave.id)+str(wave.fake)]=true
				var key:=str(wave.id)+str(wave.fake)+str(wave.variant)
				counts[key]=true
				var v:Dictionary=game.Door.make(s,wave,RuleNotebook.visitors)
				check(v.questions.size()==3 and v.replies.size()==3 and not str(v.replies).contains("{"),"three complete answers")
				if v.id==7:check(v.fake!=s.repair,"repair must match calendar")
				if v.id==8:check(n>=5,"old tenant arrival")
				if n>=5 and v.id in [1,5] and not v.fake:
					possible+=1
					if v.misled:misled+=1
				else:check(not v.misled,"false tips limited to late and fallible guests")
	check(guests.size()==16 and counts.size()==48,"all real, fake and partial tell visitors")
	check(weather.size()==3 and notices.size()==4 and drift.size()==3,"weather, seals and bedtime mutations")
	check(misled>possible*.23 and misled<possible*.37,"misinformation "+str(misled)+"/"+str(possible))
	print("POPULATION • 384 six-night seeds, misleading tips ",misled," / ",possible)
	game.director.rng.seed=42

func _meter_testimony()->void:
	var state:Dictionary=s.duplicate()
	for digit:int in 10:
		state.meter=7490+digit
		for fake:bool in [false,true]:
			for variant:int in 3:
				var wave:={"id":3,"fake":fake,"variant":variant}
				var visitor:Dictionary=game.Door.make(state,wave,RuleNotebook.visitors)
				var answer:String=visitor.replies[0]
				var honest:=not fake or variant==1
				var reads_even:bool=(digit in [0,2,4,6,8])==honest
				check(answer.contains("双数") == reads_even and answer.contains("单数") != reads_even, "meter last digit %d, fake=%s, variant=%d: %s"%[digit,fake,variant,answer])

func _work()->void:
	game.new_run()
	game.interact("table")
	game.action("flip")
	game.action("back")
	game.advance(45.)
	check(s.visitor.is_empty() and s.labors.is_empty(),"reading calendar is not a first-night job")
	_night(1)
	seen(1)
	seen(4,false)
	_night(2)
	seen(4,false)
	_night(3)
	seen(4)
	game.interact("notice")
	check(s.notice.contains("FAKE") and not s.done,"covered notice")
	game.action("peel")
	seen(5)
	game.action("back")
	# Disarm the generated roster for fixed item fixtures.
	game.new_run()
	game.begin_night(3)
	circuit("light",false)
	for k:int in 3:
		game.action("slot_0")
		game.fire("brick"+str(k+1))
		seen(2,k==2)
	game.interact("radio")
	game.action("tune_right")
	game.advance(11.3)
	seen(3,false)
	game.action("radio_off")
	game.action("tune_right")
	game.advance(3.4)
	seen(3,false)
	game.advance(11.23)
	seen(3)
	game.action("back")
	game.new_run()
	game.begin_night(5)
	s.wet=true
	circuit("light",false)
	circuit("tv",true)
	set_hand("mop")
	game.labor.charge("stain",1.4)
	check(s.panel=="death" and s.accident,"conductive puddle")
	seen(15)
	game.advance(2.1)
	game.action("retry")
	check(s.night==1 and not s.friends and RuleNotebook.roll.counters.perfect_chore_streak==0,"no perfect streak after loss")

func dispatch(wave:Dictionary)->void:
	game.director.waves.insert(game.director.next,wave)
	game.director.next+=1
	game.knock(wave)
	game.open_door()

func give(item:String)->void:
	game.take(item)
	game.action("give")
	game.action("present_"+str(s.selected))

func _door_play()->void:
	# Previous full routes used bait, so isolate its persistent counter.
	seals.erase("ACH_06")
	RuleNotebook.roll.ids.erase("ACH_06")
	RuleNotebook.roll.counters.bait_success_total=0
	game.new_run()
	for i:int in 4:
		dispatch({"id":1,"fake":true,"variant":2 if i==0 else 0})
		game.action("ask_1")
		game.action("ask_1")
		game.action("reject")
		check(RuleNotebook.roll.counters.bait_success_total==i,"one count per caught lie")
		seen(6,i==3)
	dispatch({"id":3,"fake":true})
	give("money")
	check(s.visitor.is_empty() and s.items.money==0,"spirit cash on real fake bill")
	seen(7)
	dispatch({"id":2,"fake":true})
	give("driver")
	check(s.panel=="death","impostor tool")
	game.new_run()
	dispatch({"id":6,"fake":false})
	give("smoke")
	check(s.fines==50 and s.items.smoke==0 and not s.visitor,"non-smoking patrol")
	dispatch({"id":4,"fake":false})
	give("money")
	check(s.hostile and "wang" not in s.friends,"angry neighbor")
	game.new_run()
	dispatch({"id":2,"fake":true})
	give("tape")
	check(s.taped and s.tape_saved,"eye permanently taped")
	dispatch({"id":1,"fake":true})
	game.advance(.25)
	check(s.monitor and s.monitored,"taped security camera")
	game.action("reject")
	seen(9,false)
	_night(1)
	seen(9)
	check(not s.taped,"tape removed at dawn")
	game.new_run()
	game.begin_night(5)
	dispatch({"id":1,"fake":false,"misled":true})
	game.action("accept")
	check(s.bad_tip!="" and s.bad_tip!=Sleep.requirement(s),"blue seal overrides a bad tip")
	_night(5)
	seen(10)
	game.new_run()
	game.begin_night(4)
	game.knock({"id":5,"fake":true,"phone":true})
	game.interact("phone")
	check(s.at_phone and s.alibi and s.call_text.contains("公司"),"same person alibi")
	game.action("back")
	game.open_door()
	game.action("reject")
	circuit("light",false)
	game.advance(5.12)
	check(not s.visitor and not s.trash,"five quiet seconds")
	seen(11)

func _people()->void:
	game.new_run()
	game.reveal("tv")
	game.advance(8.5,"tv")
	game.advance(3.1)
	game.lose("00","wall")
	seen(12,false)
	game.new_run()
	game.reveal("tv")
	game.advance(3.3)
	game.lose("00","wall")
	seen(12,false)
	game.new_run()
	game.director.mirror_fake=false
	game.reveal("mirror")
	game.take("noodles")
	game.labor.use_item("mirror")
	check("mirror" in s.ghosts and s.items.noodles==1 and not "mirror" in s.friends,"dry refusal")
	seen(8)
	game.take("hot")
	game.labor.use_item("mirror")
	check("mirror" in s.friends and not s.ghosts and not s.items.hot,"hot bowl gift")
	s.meter=2202
	s.bed_fake=false
	game.reveal("bed")
	game.interact("bed")
	check(s.bed_gift and "bed" in s.friends and s.hand!="money","bed gift")
	# Spend the special cigarette somewhere else first. Another pack cannot take its place.
	dispatch({"id":2,"fake":false})
	game.action("accept")
	check(not s.bed_gift and "elder" in s.friends,"provenance")
	circuit("altar",true)
	game.take("smoke")
	game.labor.charge("altar",1.12)
	check("altar" in s.friends,"altar blessing")
	seen(13,false)
	game.reveal("bed")
	game.interact("bed")
	game.labor.charge("altar",1.12)
	seen(13)
	game.reveal("tv")
	game.advance(.21,"tv")
	game.advance(3.04)
	check(game.friendship()==5,"full crew")
	seen(14)
	game.lose("00","stool")
	seen(12)

func _albums()->void:
	# Watch-route covers each physical death. Here we exercise aggregation, order and deduplication.
	game.new_run()
	for i:int in range(1,11):game.learn("T%02d"%i)
	for receipt:Dictionary in RuleNotebook.endings:
		RuleNotebook.record(str(receipt.id).get_slice("~",0).get_slice("/",0))
	seen(19)
	check(RuleNotebook.truth_ids.size()==10 and RuleNotebook.unlocked.size()==18,"complete archive")
	for i:int in [2,1,3,4,5,6]:
		game.new_run()
		if i==3:
			game.begin_night(6)
			game.interact("phone")
			for digit:String in "12345":game.action("dial_"+digit)
			game.action("place_call")
			check(not s.report,"hotline before jobs")
			game.action("hang_up")
			for key:String in s.jobs:game.complete(key)
			for digit:String in "12345":game.action("dial_"+digit)
			game.action("place_call")
			check(s.report,"three discoveries from earlier tenancies")
			game.action("back")
		elif i!=5:
			game.befriend("altar")
			if i!=2:
				game.befriend("bed")
				game.befriend("elder")
		game.begin_night(7)
		game.open_door()
		if i in [1,2]:
			s.damage_taken=i==2
			game.shatter_contract()
			game.advance(2.51)
			seen(16,i==1)
		elif i in [4,6]: game.finale(i)
		check(s.end_no==i and "END_%02d"%i in RuleNotebook.roll.ending_ids,"recorded scene")
		seen(20,i==6)
	seen(17)
	seen(18)

func _roll()->void:
	for i:int in range(1,21):seen(i)
	check(seals.size()==20 and RuleNotebook.roll.ids.size()==20,"all achievements reachable")
	for k:String in seals:check(seals[k]==1,k+" was stamped only once")
	game.new_run()
	check(RuleNotebook.roll.ending_ids.size()==6 and RuleNotebook.roll.ids.size()==20,"preserved after restart")
	game._awards=["甲","乙"]
	game.tick_stamps(.01)
	check(is_equal_approx(s.stamp_time,2.2) and s.stamp_text=="甲","stamp in")
	game.tick_stamps(2.19)
	check(s.stamp_time>0. and s.stamp_text=="甲","stamp dwell")
	game.tick_stamps(.02)
	check(s.stamp_text=="乙","stamp queue")

func _migration()->void:
	var path:="user://migration_"+str(Time.get_ticks_usec())+".json"
	RuleNotebook.save_path=path
	var payload:={"version":4,"truths":["T01","T04"],"unlocked":[0,9],"options":{"sound":.43},"checkpoint":{"friends":["bed","tv","altar"],"items":{"smoke":1,"dumpling":1}}}
	var file:=FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify(payload))
	file.close()
	RuleNotebook.read_profile()
	check(RuleNotebook.truth_ids==["T01","T04"] and RuleNotebook.unlocked==[0,9],"migrated 4.0 facts")
	check(RuleNotebook._read(path).get("version",0)==5.0,"upgraded format")
	check(not RuleNotebook.checkpoint.is_empty() and "smoke" in RuleNotebook.checkpoint.slots,"migrated checkpoint")
	game.retry_boss()
	check(s.panel=="boss" and s.items.dumpling==1 and Belt.has(s,"smoke"),"old checkpoint playable")
	for ext:String in ["",".bak",".new"]:
		if FileAccess.file_exists(path+ext):DirAccess.remove_absolute(path+ext)
	RuleNotebook.save_path=""
