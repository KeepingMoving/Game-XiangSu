extends "play_case.gd"
var directory := "user://p1_visits_"+str(Time.get_ticks_usec())

func exercise() -> void:
	await start_life(directory)
	var doors = game.sites.doors
	check(doors.rooms.size()==56 and doors.Stories.NOTES.size()==56,"56 张手写条")
	for i in range(1,57):
		var room: Dictionary = doors.rooms[i]
		var toward: Vector3 = Vector3.BACK.rotated(Vector3.UP,room.yaw)
		await go(room.note*Vector3(1,0,1)+toward*1.43,atan2(toward.x,toward.z),0.25)
		check(doors.occupied==i and doors.data.arrived.has(room.id),room.id+" 站在屋里")
		check(game.eye.in_wall or game.eye.position.distance_to(game.feet+Vector3.UP*1.54)>=1.95,room.id+" 近墙主角不挡住便条")
		await target("entry_note")
		check(game.ui.page=="threshold" and doors.data.read.has(room.id),room.id+" 可读")
		if i==2:
			tap(KEY_1)
			check(game.ui.page=="shop","小卖部共用价签")
		if i==8:
			tap(KEY_1)
			check(game.ui.page=="door","床边过夜")
		game.ui.dismiss()
		if i==1:
			tap(KEY_C)
			await ticks(2)
			check(doors._sliced==i and game.sites.people.visitor.visible,"C 看屋内")
			tap(KEY_C)
			await ticks(2)
			check(doors._sliced==0 and game.eye.mode=="third","出俯视恢复外墙")
	check(game.diary.state.total==0 and game.diary.state.receipts.is_empty(),"串门不发工分")
	game.change_focus(false)
	var previous: Vector3=game.feet
	game.free()
	await start_life(directory)
	check(game.feet.distance_to(previous)<0.14 and game.sites.doors.occupied==56 and game.sites.doors.data.read.size()==56,"读档保持屋内与便条")
	tap(KEY_TAB)
	tap(KEY_7)
	check(game.ui.page=="houses" and game.ui._choices.size()==56,"旅行本 56 个门牌")
	if game.ui.page=="houses":
		tap(KEY_BRACKETRIGHT)
		tap(KEY_4)
		check(game.ui.page=="house" and game.ui._copy.contains("靠河"),"第十二张便条可回读")
		tap(KEY_1)
		check(game.hud.guide_point.distance_to(game.sites.doors.rooms[12].entry)<1.9,"路标指向门前")
	game.ui.dismiss()
	var room: Dictionary = game.sites.doors.rooms[8]
	await go(room.entry+room.face*2.01,PI/2)
	game.controls.driving=true
	key(KEY_W,true)
	await ticks(34)
	key(KEY_W,false)
	check(game.sites.doors.occupied==0 and game.feet.x>-17.1,"三轮停在屋外")
	game.controls.driving=false
	await go(room.entry-room.face*2.01,-PI/2)
	game.change_focus(false)
	game.free()
	await start_life(directory)
	key(KEY_W,true)
	await ticks(44)
	key(KEY_W,false)
	check(game.feet.x>-17.2 and game.sites.doors.occupied==0,"屋内重进后仍可迈出大门")
	game.free()
	finished=true
