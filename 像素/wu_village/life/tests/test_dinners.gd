extends SceneTree
## P1 的 dinners 验收，用非零退出码和运行时错误双重检查。
var failures := 0
var finished := false
var Prep

func _initialize() -> void:
	run.call_deferred()

func check(valid: bool, reason: String) -> void:
	if not valid:
		push_error(reason)
		failures += 1

func run() -> void:
	if not ResourceLoader.exists("res://wu_village/life/activities/home/prep.gd"):
		push_error("Missing activities/home/prep.gd")
		quit(1)
		return
	Prep = load("res://wu_village/life/activities/home/prep.gd")
	if not Prep or not Prep.can_instantiate():
		quit(1)
		return
	await exercise()
	check(finished, "Incomplete exercise")
	print("P1 dinners failures ",failures)
	quit(int(failures != 0))

func exercise() -> void:
	var d := {}
	var meal = Prep.new(d)
	check(meal.index()<0,"Nothing placed")
	d.kit = "box"
	check(meal.step(20,true,true,true,true,false)=="","No passive meal")
	meal.turn("gap")
	meal.turn("warmth")
	check(meal.step(1.99,true,true,true,true,false)=="","119 frames not enough")
	meal.step(0.1,false,true,true,true,false)
	check(meal.step(0.1,true,true,true,true,false)=="","Leaving clears the timer")
	check(meal.step(1.9,true,true,true,true,false)=="H01","Curls up")
	meal.reset()
	d.kit = "potato"
	meal.turn("spud1")
	meal.step(9.1,true,true,false,true,false)
	check(d.burnt,"Forgot the stove")
	meal.turn("new_batch")
	meal.turn("bathe")
	for i in 3:
		meal.turn("spud"+str(i))
		check((meal.step(3,true,true,false,true,false)=="H02")==(i==2),"Turn each once")
	meal.reset()
	d.kit = "cloth"
	meal.turn("reel")
	check(meal.step(3,true,true,false,true,false)=="","No seat shade")
	meal.turn("drape")
	check(meal.step(3,true,true,false,false,false)=="","Blocked beam")
	check(meal.step(2,true,true,false,true,false)=="H03","Seat shaded")
	meal.reset()
	d.kit = "leaf"
	meal.turn("lily")
	check(meal.step(2,true,true,false,true,false)=="","Move alone is not enough")
	meal.reset()
	d.kit = "door"
	meal.turn("wall_space")
	for i in [0,2,1,2,0]: meal.turn("ding%d"%i)
	check(meal.step(1,true,true,false,false,false)=="","Visitors en route")
	check(meal.step(1,true,true,false,true,false)=="H05","All three arrived")
	meal.reset()
	d.kit = "bell"
	meal.turn("push_board")
	meal.turn("ring_bags")
	check(not d.bell,"Step blocked")
	meal.turn("side_path")
	meal.turn("ring_bags")
	check(meal.step(1,true,true,false,false,false)=="","Wait for the real basket")
	check(meal.step(1,true,true,false,true,false)=="H06","Everyone seated")
	finished = true
