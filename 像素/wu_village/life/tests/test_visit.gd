extends SceneTree
## P1 的 visit 验收，用非零退出码和运行时错误双重检查。
var failures := 0
var finished := false
var Diary
var Visit
var Salvage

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
	if not ResourceLoader.exists("res://wu_village/life/activities/home/visit.gd"):
		push_error("Missing activities/home/visit.gd")
		quit(1)
		return
	Visit = load("res://wu_village/life/activities/home/visit.gd")
	if not Visit or not Visit.can_instantiate():
		quit(1)
		return
	if not ResourceLoader.exists("res://wu_village/life/activities/home/salvage.gd"):
		push_error("Missing activities/home/salvage.gd")
		quit(1)
		return
	Salvage = load("res://wu_village/life/activities/home/salvage.gd")
	if not Salvage or not Salvage.can_instantiate():
		quit(1)
		return
	await exercise()
	check(finished, "Incomplete exercise")
	print("P1 visit failures ",failures)
	quit(int(failures != 0))

func exercise() -> void:
	var book = Diary.new("")
	var home = Visit.new(book)
	check(not home.invite("G01") and home.slots()==0,"Need seat and conversation")
	book.settle("tea","welcome")
	book.settle("event","E01")
	check(home.slots()==1 and not home.invite("G01"),"No first sight invitations")
	book.meet("G01","掀帘")
	book.meet("G02","弹起来")
	check(home.invite("G01") and not home.invite("G02") and not home.invite("G01"),"One seat")
	check(not home.place("D04") and home.place("box"),"Borrowed box, no unknown purchases")
	check(not home.eligible("H01",["G01"],true),"Must open dinner")
	home.open()
	check(not home.eligible("H01",[],true) and not home.eligible("H01",["G01"],false),"Need presence and contribution")
	check(home.eligible("H01",["G01"],true),"H01")
	check(home.record("H01",["G01"],["心里有数"])==7,"Meal payout")
	check(home.record("H01",["G01"],["心里有数"])==0 and book.state.total==14,"Replays")
	book.settle("event","E02")
	check(home.invite("N02") and not home.invite("G02"),"Only one Xiaohe")
	check(home.data.invited==["G01","G02"],"Canonical guests")
	check(home.record("H04",["G01","G02"],[])==0 and not book.state.receipts.has("party/H04"),"Daily max")
	book.advance(2160.0)
	home.dawn()
	check(home.data.keeps.has("H01") and not home.data.keeps.has("H04"),"At door only after true dinner")
	home.open()
	check(home.record("H04",["G01","G02"],[])==5 and book.state.total==25,"Another day")
	check(Visit.EXPECT.size()==6 and home.seen("N02"),"Six setups")
	for id in ["E03","E04","E08","E13","E14","E15"]: book.settle("event",id)
	check(home.slots()==3 and home.capacity()==10 and book.level()==4,"Full house")
	var bins = Salvage.new(book)
	var first: String = bins.finding(2)
	check(first in ["薄荷","顶针"] and Salvage.new(book).finding(2)==first,"Reload no reroll")
	check(not bins.search(2,1.19,0.0,true,"r03",false).ok and not bins.search(2,1.3,0.401,true,"r03",false).ok,"Real hold and movement")
	var found: Dictionary = bins.search(2,1.20,0.4,true,"r03",false)
	check(found.ok and found.id==first and book.state.people.r03.bond==15,"Witness penalty")
	check(not bins.search(2,2,0,true,"",false).ok,"One per day")
	var second: Dictionary = bins.search(29,1.4,0,true,"r03",false)
	check(second.ok and book.state.people.r03.bond==15,"One witness penalty a day")
	# 大黄只给普通废品加一份。同一个箱子随机也能掉带署名的粉笔头。
	bins.data.drops[10]="橡皮"
	var third: Dictionary = bins.search(10,1.4,0,true,"r04",true)
	check(third.ok and third.count==2 and not book.state.people.has("r04"), "Dog ward")
	for pick in [[7,"村长金牙"],[17,"旧票根"],[52,"收音机旋钮"]]:
		bins.data.drops[pick[0]]=pick[1]
		var guarded: Dictionary=bins.search(pick[0],1.4,0,true,"r04",true)
		check(guarded.ok and guarded.count==1 and book.state.bag[pick[1]]==1 and not book.state.people.has("r04"),"Named object never doubled "+pick[1])
	book.advance(2160.0)
	bins.dawn()
	check(bins.search(2,1.3,0.0,true,"r03",false).ok and book.state.people.r03.bond==0,"Another day")
	var who := [{"id":"r01","p":Vector3(0,0,5),"dir":Vector3.FORWARD},{"id":"r02","p":Vector3(0,0,-4),"dir":Vector3.FORWARD},{"id":"r03","p":Vector3(0,0,-7),"dir":Vector3.BACK}]
	check(bins.spotted(who,Vector3.ZERO,func(_a,_b): return true)=="r01","Closest facing")
	check(bins.spotted(who,Vector3.ZERO,func(a,_b): return a.z<0)=="r03","Actual LOS")
	var book2=Diary.new("")
	var v2=Visit.new(book2)
	v2.data.history.H01=1
	book2.advance(2160.0)
	v2.defer({"H01":["心里有数"]})
	v2.dawn()
	v2.data.history={"H01":2,"H04":2}
	book2.advance(2160.0)
	v2.defer({"H01":["心里有数"],"H04":["牵线搭桥","反悔大师"]})
	v2.dawn()
	check(v2.data.deferred.size()==2 and v2.file_late(1,"H01")==7,"先保留第一天的单桌")
	check(v2.data.deferred.has(2) and not v2.data.deferred[2].has("H01") and v2.file_late(2,"H04")==8,"领取后才剪掉重复待选")
	check(book2.state.total==15 and v2.data.deferred.is_empty() and book2.count_today("party")==0,"三天分别计账")
	finished = true
