extends SceneTree
## P1 的 fishing 验收，用非零退出码和运行时错误双重检查。
var failures := 0
var finished := false
var Diary
var Fishing
var Water
var Dog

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
	if not ResourceLoader.exists("res://wu_village/life/activities/pond/fishing.gd"):
		push_error("Missing activities/pond/fishing.gd")
		quit(1)
		return
	Fishing = load("res://wu_village/life/activities/pond/fishing.gd")
	if not Fishing or not Fishing.can_instantiate():
		quit(1)
		return
	if not ResourceLoader.exists("res://wu_village/life/activities/pond/water.gd"):
		push_error("Missing activities/pond/water.gd")
		quit(1)
		return
	Water = load("res://wu_village/life/activities/pond/water.gd")
	if not Water or not Water.can_instantiate():
		quit(1)
		return
	if not ResourceLoader.exists("res://wu_village/life/activities/pond/dog.gd"):
		push_error("Missing activities/pond/dog.gd")
		quit(1)
		return
	Dog = load("res://wu_village/life/activities/pond/dog.gd")
	if not Dog or not Dog.can_instantiate():
		quit(1)
		return
	await exercise()
	check(finished, "Incomplete exercise")
	print("P1 fishing failures ",failures)
	quit(int(failures != 0))

func exercise() -> void:
	var book = Diary.new("")
	var line = Fishing.new(book)
	var pond: Dictionary = line.data
	check(pond.shadows.size()==3 and line.range_m(0.2)==3 and line.range_m(1.2)==12,"3 separate shadows + charge")
	pond.last = [0,0]
	check(line.weights(true,true)==[0,18,15,13,10,18,14,8],"Apply bait then exclude")
	pond.last = [0,1]
	check(line.weights(true,false)==[48,18,15,13,10,9,7,4],"Sweet doubles only gold")
	pond.shadows = [0,1,3]
	check(line.find(Vector2(100,120))==-1,"Weeds")
	check(line.find(line.PLACES[3])==3,"Task shadow")
	var hook: int = line.find(line.PLACES[0])
	check(hook==0,"Ordinary")
	check(line.start(hook,7) and line.tension==0.4,"Hook on")
	line.pull(0.5,true,false)
	check(absf(line.tension-0.56)<0.001,"Pull rate")
	line.pull(0.5,false,false)
	check(absf(line.tension-0.35)<0.001,"Release rate")
	for i in 28:
		check(line.danger<1.0 and line.index==0,"No early detachment")
		if line.pull(0.1,true,false)=="slip":
			check(i==27,"Slip at 2.72 seconds")
			break
	check(line.index==-1 and pond.slips==1 and pond.shadows[0]==0,"Slip does not change shadow")
	check(line.start(0,8),"Again")
	for j in 500:
		if line.pull(1.0/60,j%2==0,true)=="land": break
	check(line.landed==0 and line.sprints==1,"Retained after warning sprint")
	var pool: Dictionary = {"sweet":true}
	pond.light = true
	check(line.bring_home(pool,true)==2 and not pool.sweet and not pond.light,"New batch consumes both once")
	check(pond.kept.has("金鱼") and book.state.total==2,"Inventory first species")
	var again = Fishing.new(book)
	check(again.data.shadows==pond.shadows,"Persist shadows")
	var before: Array = pond.shadows.duplicate()
	pool.sweet = true
	check(again.start(3,3.1),"Task whale")
	for j in 180: again.pull(1.0/60,false,true)
	check(again.bring_home(pool,false)==0 and pool.sweet and book.state.total==2 and before==pond.shadows,"Free task does not change weights")
	var drink = Water.new()
	for j in 120: drink.contact(0.31,0,14.9,true)
	check(not drink.sipped and drink.wet==0,"Port too far")
	for j in 119: drink.contact(0.30,0.30,15.0,true)
	check(not drink.sipped,"Not 120")
	drink.contact(0,0,15.001,true)
	check(drink.wet==0,"Interrupted at edge")
	for j in 120: drink.contact(0.30,0.30,15.0,true)
	check(drink.sipped,"Both ports and angle")
	var dog = Dog.new(book)
	check(not dog.grab(Vector3(88,0,0)),"Cannot reach")
	for j in 7200: dog.step(1.0/60,Vector3.ZERO)
	print("dog ",dog.data.laps," ",dog.data.owner," ",book.state.total)
	check(dog.data.laps==2 and dog.data.owner=="dock" and book.state.total==2,"Two laps dock without points")
	dog.restart()
	var loc: Vector3 = dog.data.at
	check(dog.grab(loc) and not dog.grab(loc),"Single cane")
	var sniffer = Dog.new(Diary.new(""))
	sniffer.data.at=Dog.BUCKET+Vector3.RIGHT*1.2
	sniffer.data.wait=0
	sniffer.data.scent=Dog.BUCKET
	sniffer.step(1.0/60,Dog.BUCKET)
	check(sniffer.grab(Dog.BUCKET),"Catch scented cane")
	for j in 110: sniffer.step(1.0/60,Dog.BUCKET)
	check(sniffer.data.owner=="hand","Previous scent cannot duplicate hand")
	dog.guard()
	check(dog.data.guard==60 and dog.data.owner=="hand","No second cane")
	finished = true
