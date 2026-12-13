extends SceneTree
## P1 的 diary 验收，用非零退出码和运行时错误双重检查。
var failures := 0
var finished := false
var Diary

func _initialize() -> void:
	run.call_deferred()

func check(valid: bool, reason: String) -> void:
	if not valid:
		push_error(reason)
		failures += 1

func run() -> void:
	if not ResourceLoader.exists("res://wu_village/life/domain/diary.gd"):
		push_error("Missing domain/diary.gd")
		quit(1)
		return
	Diary = load("res://wu_village/life/domain/diary.gd")
	if not Diary or not Diary.can_instantiate():
		quit(1)
		return
	await exercise()
	check(finished, "Incomplete exercise")
	print("P1 diary failures ",failures)
	quit(int(failures != 0))

func exercise() -> void:
	var path := "user://v7_test_%s" % Time.get_ticks_usec()
	var logbook = Diary.new(path)
	check(logbook.load_slot(0)==OK and logbook.state.day==1 and logbook.time_text()=="06:00","Morning begins")
	var d: Dictionary = logbook.state
	for i in 45:
		var sample = Diary.new("")
		check(sample.state.signs[1]<=3,"Free trial excludes shop signs")
	var starter: int = d.signs[0]
	check(starter in [1,2,3] and d.signs[1]!=starter,"Two trial signs")
	logbook.advance(719.999)
	check(logbook.phase()==0 and logbook.time_text()=="11:59","Morning edge")
	logbook.advance(0.001)
	check(logbook.phase()==1 and logbook.time_text()=="12:00","Noon starts after 720 s")
	logbook.jump()
	logbook.advance(360)
	check(logbook.phase()==2 and logbook.time_text()=="19:30","Evening clock")
	d.position = Vector3(70,0,13)
	logbook.advance(360)
	check(d.day==2 and d.elapsed==0 and d.position==Vector3(70,0,13),"Archive in place")
	check(logbook.settle("tea","welcome")==1 and logbook.settle("tea","welcome")==0,"Both tea points share one cup")
	check(logbook.settle("event","E01",[],false)==0,"Bystander cannot get paid")
	check(logbook.settle("event","E01")==6 and logbook.level()==1,"First dinner requires seven")
	check(logbook.buy("T01") and logbook.buy("T02") and logbook.buy("C01"),"Shopping")
	check(not logbook.buy("C01") and d.balance==0 and d.total==7 and logbook.level()==1,"Balance cannot demote home")
	var all_stamps := ["花样翻新","反悔大师","土法炼金","心里有数","牵线搭桥"]
	check(logbook.settle("event","E13",all_stamps)==10,"Capped stamp value")
	check(logbook.settle("event","E13",all_stamps)==0 and d.receipts["event/E13"].stamps.size()==5,"All stamps, one receipt")
	check(not logbook.buy("D03") and not logbook.buy("T01"),"Level and duplication")
	check(logbook.settle("party","H01",all_stamps)==8 and logbook.settle("party","H03")==0,"One new dinner a day")
	check(logbook.settle("fish","task_whale")==0 and logbook.settle("fish","金鱼")==2,"Wild fish only")
	for i in 4:
		check(logbook.settle("favor","box"+str(i))==(3 if i<3 else 0),"Daily favour cap")
	check(logbook.settle("favor","box0")==0,"Repeat")
	logbook.meet("r03","看见翻旧箱",-15)
	logbook.news("g","一起乘凉","杯子空了",0)
	logbook.news("f","喝水","吨吨喝了",3)
	logbook.news("e","报纸","翻了",1)
	logbook.news("d","猫","接住",9)
	logbook.news("d","猫","重演",7)
	check(d.news.size()==3 and d.news[0].id=="d" and d.news[2].id=="e","News dedup and priority")
	d.world["tray"] = {"uid":"pot1:8","served":[true,false,true]}
	var tick: int = logbook.draw(172)
	check(logbook.save()==OK,"Saved")
	var before: Dictionary = d.duplicate(true)
	var resume_copy = Diary.new(path)
	check(resume_copy.load_slot(0)==OK and resume_copy.draw(172)==logbook.draw(172),"Persist first next draw")
	logbook.jump()
	logbook.jump()
	logbook.jump()
	check(d.day==3 and d.yesterday.size()==3 and logbook.settle("party","H03")==5,"Archive carries story")
	var roll: int = logbook.draw(172)
	var next = Diary.new(path)
	check(next.load_slot(0)==OK and next.state.day==3 and next.state.signs[0]==starter and next.state.world.tray.uid=="pot1:8","Restored")
	check(next.settle("event","E13")==0 and next.state.people.r03.bond==15,"No replay payout")
	check(next.draw(172)==roll and tick>=0,"Seed preserved")
	var file := FileAccess.open(path+"/day0.sav",FileAccess.WRITE)
	file.store_line("truncated")
	file.close()
	var rescue = Diary.new(path)
	check(rescue.load_slot(0)==OK and rescue.from_backup and rescue.state.world.tray.served==before.world.tray.served,"Recover previous snapshot")
	check(rescue.save()==OK,"Repair without replacing good backup")
	file = FileAccess.open(path+"/day0.sav",FileAccess.WRITE)
	file.store_line("WJ_LIFE/99")
	file.close()
	check(rescue.load_slot(0)==ERR_FILE_UNRECOGNIZED and rescue.save()!=OK,"Never clobber newer data")
	var isolated = Diary.new(path)
	check(isolated.load_slot(1)==OK and isolated.state.total==0,"Isolated slot")
	var blocked := path+"/day1.sav.new"
	check(DirAccess.make_dir_absolute(ProjectSettings.globalize_path(blocked))==OK,"Block temporary write")
	check(not isolated.advance(2160.0) and isolated.state.day==1 and isolated.state.history.is_empty(),"No half archive")
	check(isolated.settle("tea","welcome")==0 and isolated.state.balance==0 and isolated.last_error!=OK,"Disk error after startup")
	isolated.state.world["dish"] = {"owner":"hand"}
	var holder: Dictionary = isolated.state.world.dish
	var mutate := func():
		holder.owner = "bowl"
		isolated.news("dish","想进碗","未存盘",10)
	check(isolated.confirm("event","E13",[],mutate)==-1 and holder.owner=="hand" and isolated.state.news.is_empty(),"Rollback owner and news on failure")
	var denied = Diary.new(path+"/day0.sav/impossible")
	check(denied.settle("tea","welcome")==0 and denied.state.total==0 and not denied.state.receipts.has("tea/welcome"),"Unwritable cannot award")
	finished = true
