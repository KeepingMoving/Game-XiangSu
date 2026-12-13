extends "play_case.gd"
var slot := "user://p1_dog_"+str(Time.get_ticks_usec())
func exercise() -> void:
	await start_life(slot)
	var p=game.sites.pond
	var dog=p.dog
	if not dog.has_method("look_back"):
		check(false,"大爷还不能喊大黄回头")
		game.free()
		finished=true
		return
	await go(Vector3(5.12,0,6.05))
	await target("r01")
	check(game.ui.page=="talk" and game.ui.buttons.size()>=5,"能喊大爷帮忙")
	check(game.paths.walkable(Vector3(-30,0,47)) and not game.paths.walkable(Vector3(-28,0,47)),"栈桥中线与塘水分开")
	var before: Vector3=dog.data.at
	tap(KEY_4)
	await ticks(11)
	check(dog.data.owner=="dog" and dog.data.look>1 and dog.data.at==before,"只回头，不代交")
	for i in 100: dog.step(1.0/60.0,game.feet)
	check(dog.data.look<=0.0,"回头 1.5 秒结束")
	dog.data.wait=0.0
	dog.data.at=Vector3(-30,0,42)
	dog.data.path=PackedVector3Array()
	dog.data.next=5
	dog.data.scent=dog.BUCKET
	for j in 80: dog.step(1.0/60.0,game.feet)
	check(dog.data.owner=="dock" and dog.data.at.distance_to(dog.BUCKET)<1.6,"实际改道，桶边留蔗")
	game.diary.state.owned.T01=1
	game.diary.state.prefs.quick="T01"
	await go(Vector3(-29,0,43),PI,0.12)
	tap(KEY_G)
	await ticks(1)
	check(dog.data.follow and dog.data.whistle>31,"用口哨叫空闲大黄")
	await go(Vector3(23,0,-6.3))
	await target("tray")
	await go(Vector3(-30,0,44.45),PI,0.29)
	var pt:=point(Vector3(-23.2,1.42,45.55))
	mouse(pt,true)
	await ticks(18)
	mouse(pt,false)
	await ticks(89)
	check(dog.data.dive!="" and dog.data.splash_day==game.diary.state.day,"真实落水后大黄扑向水边")
	var at: Vector3=dog.data.at
	var wet:=false
	var fish:=false
	var maximum:=0.0
	for i in 900:
		p.tick(1.0/60)
		maximum=maxf(maximum,at.distance_to(dog.data.at))
		at=dog.data.at
		wet=wet or (at.y<0 and game.sites.delivery.is_water(at))
		fish=fish or p.dock.wet_fish.visible
		if dog.data.dive=="": break
	check(wet and fish and maximum<0.43,"先下水后顶鱼上岸，沿路追到而非瞬移")
	check(dog.data.owner=="dock" and dog.data.at.y==0 and dog.data.dive=="","不夺蔗、不滞留水中")
	check(game.diary.state.receipts.is_empty() and p.line.data.first=="","看大黄入水没有首钓")
	game.sites.home.sleep()
	await go(Vector3(5.17,0,6.05))
	await target("r01")
	check(game.ui._copy.contains("下水"),"次日村口有人接话")
	game.ui.dismiss()
	game.free()
	finished=true
