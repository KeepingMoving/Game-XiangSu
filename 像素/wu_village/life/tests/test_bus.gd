extends "play_case.gd"
var dir: String="user://folded_lane_"+str(Time.get_ticks_usec())

func choose_trip(i: int) -> void:
	tap(KEY_M)
	if i>=8: tap(KEY_BRACKETRIGHT)
	tap(KEY_1+i%8)
	tap(KEY_3)

func exercise() -> void:
	await start_life(dir)
	var stops: Array=game.guide.STOPS
	await go(stops[13][1])
	await ticks(31)
	check(game.sites.has("stops"),"真实站牌和班车")
	await target("station")
	tap(KEY_1)
	check(game.ui.buttons.size()==2,"路过目的地不算摸过站牌")
	game.ui.dismiss()
	if not game.sites.has("stops"):
		game.free()
		finished=true
		return
	for i in stops.size():
		var pole: Vector3=game.sites.stops.point(i)
		var aim_yaw:=atan2(stops[i][1].x-pole.x,stops[i][1].z-pole.z)
		await go(stops[i][1],aim_yaw,0.16)
		await target("station" if i==13 else "stop_%d"%i)
		check(game.ui.page=="map" and game.sites.stops.lit(i),"桌面上有亮过的路牌 "+str(i))
		game.ui.dismiss()
	await go(stops[13][1])
	var d=game.diary
	var from: Vector3=game.feet
	var time: float=d.state.elapsed
	choose_trip(1)
	check(game.ui.page=="fold" and game.feet.distance_to(from)<0.1,"车在站头等着开")
	await ticks(67)
	game.change_focus(false)
	await ticks(180)
	tap(KEY_SPACE)
	check(game.ui.page=="fold" and game.feet.distance_to(from)<0.1,"失焦不驶走")
	game.free()
	await start_life(dir)
	check(not game.ui.opened() and game.feet.distance_to(from)<0.2,"过渡中退出回到原站")
	d=game.diary
	time=d.state.elapsed
	choose_trip(1)
	await ticks(178)
	check(game.ui.page=="fold" and d.state.elapsed==time,"未满三秒，村日停住")
	await ticks(5)
	check(not game.ui.opened() and game.feet.distance_to(stops[1][1])<2.91 and game.focus.nearby.has("tray"),"三秒到公厨")
	game.free()
	await start_life(dir)
	check(game.feet.distance_to(stops[1][1])<2.91,"到站立即保存")
	await go(Vector3(4.3,0,-5.2))
	choose_trip(2)
	check(game.ui.page=="route" and game.ui.buttons.size()==2,"路边没有通票")
	game.ui.dismiss()
	d=game.diary
	d.state.owned["T09"]=true
	await target_with_pass(2)
	var p: Vector3=game.feet
	check(game.take("market","parcel","夹子","parcel:45"),"拿原物")
	choose_trip(3)
	await ticks(8)
	check(game.feet.distance_to(p)<0.18 and game.item().uid=="parcel:45" and not game.ui.opened(),"未交接物不发车")
	check(not game.focus.spots.has("handoff"),"不完整的货单不允许交货")
	game.sites.market.recall()
	var counter: Vector3=game.sites.market.FAVORS.cooler[1]
	await go(Vector3(counter.x,0,counter.z+1.28))
	await target("favor_cooler")
	check(game.item().get("task","")=="cooler","现场拿到凉水")
	p=game.feet
	choose_trip(2)
	await ticks(7)
	check(game.item().get("uid","")=="parcel:cooler" and not game.ui.opened() and game.feet.distance_to(p)<0.18,"通票也不截走凉水")
	game.sites.market.recall()
	var walker: Node3D=game.sites.home.seats.guest["G03"]
	walker.global_position=stops[10][1]
	choose_trip(10)
	tap(KEY_ENTER)
	check(game.feet.distance_to(stops[10][1])>0.81 and game.feet.distance_to(stops[10][1])<=3.0,"下车避开散客")
	check(d.state.balance==0 and not d.state.receipts,"坐车不改收入")
	game.free()
	finished=true

func target_with_pass(i: int) -> void:
	choose_trip(i)
	await ticks(15)
	check(game.ui.page=="fold","随叫随到")
	tap(KEY_SPACE)
	await ticks(2)
	check(game.feet.distance_to(game.guide.STOPS[i][1])<3.0 and not game.ui.opened(),"跳过车程")
