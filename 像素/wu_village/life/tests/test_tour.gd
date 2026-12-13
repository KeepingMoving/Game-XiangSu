extends "play_case.gd"
## 十位来客说话、入席、送客都使用原场的唯一节点。伴随本人动作与群像不得另记身份。
const IDS:=["G07","G08","G09","G33","N01","N03","N04","N08","N09","N10"]
const WHO:=["卷卷","连轴","周末","团子","蒸蒸","兜风","摊摊","溜圆","桃雾","两勺"]
var dir:="user://ten_visitors_"+str(Time.get_ticks_usec())
var seats
var home

func exercise()->void:
	await start_life(dir)
	home=game.sites.home
	seats=home.seats
	var book=game.diary
	var missing:=false
	for id in IDS:
		if not seats.guest.has(id):
			check(false,"本人在场 "+id)
			missing=true
	if missing:
		game.free()
		finished=true
		return
	var tour=game.sites.tour
	var seen: Array=[]
	for i in IDS.size():
		var id:String=IDS[i]
		var actor: Node3D=seats.guest[id]
		check(actor.get_meta("visitor_id","")==id and actor==tour.actors[id],"正式节点 "+id)
		check(seats.title(id)==WHO[i] and not home.visit.seen(id),"认识前 "+id)
		for other: Node3D in seen: check(actor.global_position.distance_to(other.global_position)>1.45,"一人一个落脚点")
		seen.append(actor)
		await go(tour.approach(id),tour.yaw(id),0.19)
		await target("chat_"+id)
		check(game.ui.page=="stopover" and not home.visit.seen(id),"初见 "+id)
		if game.ui.page!="stopover": game.ui.dismiss(); continue
		check(game.ui.buttons.size()==4 and game.ui._head==WHO[i],"三句回话和告别 "+id)
		tap(KEY_ESCAPE)
		check(not home.visit.seen(id),"告别不记熟客 "+id)
		await target("chat_"+id)
		tap(KEY_3)
		check(game.ui.page=="reply" and home.visit.seen(id) and game.ui._copy==seats.lines_for(id)[5],"听到第三句 "+id)
		tap(KEY_2)
		await ticks(6)
		check(not game.ui.opened(),"告辞 "+id)
	check(book.state.receipts.is_empty() and not book.state.world.stories,"不会因为搭话就过关")
	tap(KEY_TAB)
	tap(KEY_8)
	check(game.ui.page=="strollers" and game.ui._choices.size()>=15,"散客卡包含全团")
	tap(KEY_6)
	await ticks(7)
	check(game.guide.guest_id=="G07" and game.hud.guide_point.distance_to(seen[0].global_position)<0.2,"跟着卷卷")
	game.ui.dismiss()
	book.settle("tea","welcome")
	book.settle("event","E01")
	await go(Vector3(-14.38,0,12.37))
	await target("supper")
	tap(KEY_1)
	check(game.ui.page=="invite" and game.ui.buttons[0].text.contains("卷卷"),"留座册")
	tap(KEY_1)
	tap(KEY_3)
	await ticks(149)
	check("G07" in home.present() and seats.guest.G07==seen[0] and absf(seen[0].global_position.y)<0.06 and seen[0].global_position.distance_to(home.TABLE)<1.8,"今晚卷卷双脚落地")
	await target("table_G07")
	check(game.ui.page=="dinner_talk" and game.ui._copy.contains("影子"),"在桌边仍有自己的话")
	tap(KEY_1)
	game.change_focus(false)
	game.free()
	await ticks(4)
	await start_life(dir)
	home=game.sites.home
	seats=home.seats
	await ticks(150)
	check(home.present()==["G07"] and seats.guest.G07.global_position.distance_to(home.TABLE)<1.8,"重开仍就座")
	await target("supper")
	tap(KEY_3)
	await ticks(12)
	check(not home.visit.data.dinner and seats.guest.G07.global_position.distance_to(game.sites.school.START)<5,"送客回去")
	for id in IDS: check(home.visit.seen(id),"记住 "+id)
	check(game.diary.state.total==7 and game.diary.state.receipts.size()==2,"不加饭局分")
	game.free()
	finished=true
