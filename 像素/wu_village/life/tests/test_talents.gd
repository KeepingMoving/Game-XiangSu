extends SceneTree
## P1 的 talents 验收，用非零退出码和运行时错误双重检查。
var failures := 0
var finished := false
var Diary
var Talents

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
	if not ResourceLoader.exists("res://wu_village/life/domain/talents.gd"):
		push_error("Missing domain/talents.gd")
		quit(1)
		return
	Talents = load("res://wu_village/life/domain/talents.gd")
	if not Talents or not Talents.can_instantiate():
		quit(1)
		return
	await exercise()
	check(finished, "Incomplete exercise")
	print("P1 talents failures ",failures)
	quit(int(failures != 0))

func exercise() -> void:
	var d = Diary.new("")
	var ability = Talents.new(d)
	check(ability.ready(1) and not ability.ready(4),"Three free; locked shop")
	check(not ability.try_use(1,false) and ability.left(1)==0.0,"Illegal blink doesn't consume")
	check(ability.try_use(1,true) and ability.left(1)==12,"Starts on first use")
	check(ability.try_use(1,true) and not ability.try_use(1,true),"Two blinks only")
	ability.update(12.0)
	check(ability.try_use(1,true),"Cooldown over")
	ability.update(5.0)
	check(not ability.try_use(1,true),"Expired second charge")
	check(ability.try_use(3,true) and ability.try_use(3,true) and not ability.try_use(3,true),"Recall chickens early")
	d.state.owned.A04 = 1
	check(ability.try_use(4,true) and ability.try_use(4,true) and not ability.try_use(4,true),"Move shade twice")
	check(ability.equip(3) and not ability.equip(8),"Tree only equips learnt skills")
	d.state.owned.A08 = 1
	ability.data.bundle = {"uid":"stool"}
	check(not ability.equip(2),"Cannot change sign while full")
	var resurrect = Talents.new(d)
	check(resurrect.left(1)==7 and resurrect.data.bundle.uid=="stool","No reload bypass")
	finished = true
