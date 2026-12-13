extends "play_case.gd"
## 从项目主场景进入同一份新存档。只缩短地点之间的步行，所有结果都从真实按键和现场交接取得。
var directory := "user://p1_five_days_"+str(Time.get_ticks_usec())

func enter() -> void:
	var arrival = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	arrival.life_dir=directory
	arrival.transition_seconds=0
	root.add_child(arrival)
	await ticks(3)
	check(arrival.buttons[0].text=="老槐庄","老槐庄是第一张车票")
	tap(KEY_ENTER)
	# 固定帧率只控制村钟。等待资源读入须使用同一台机器的实际时间。
	var deadline:=Time.get_ticks_msec()+45000
	while not root.has_node("Life") and is_instance_valid(arrival) and arrival.loading and Time.get_ticks_msec()<deadline:
		OS.delay_msec(2)
		await process_frame
	if not root.has_node("Life"):
		check(false,"主入口未在 45 秒内交出村庄")
		quit(1)
		return
	game=root.get_node("Life")
	await ticks(9)
	check(game.ready_for_play and game.people.all.size()==21 and game.street.get_node("Houses").get_child_count()==56,"正式地图和全体乡亲")

func morning() -> void:
	await target("paper")
	await target("nest")
	await go(Vector3(24.22,0,-6.6))
	await target("kitchen_tea")
	check(game.diary.state.total==1 and game.diary.state.people.has("G01"),"喝茶与掀帘")
	await phase(1)
	var k=game.sites.delivery
	var start:=Vector3(23,0,-6.3)
	await go(start)
	await target("tray")
	var at:=point(k.data.leaf)
	mouse(at,true)
	await ticks(18)
	check(k.forecast.get("hit",-20)==1 and k.forecast.bounce,"笑禾垫起屋檐这一碗")
	mouse(at,false)
	await ticks(169)
	check(k.data.dishes[1]!="" and "G02" in game.diary.state.people,"先中高碗，日后能请笑禾做客")
	await target("tray")
	await go(Vector3(23,0,-10.95))
	await target("low")
	await go(start)
	await target("tray")
	await go(Vector3(27,0,-8))
	await target("rope")
	await ticks(188)
	check(k.flight.complete(k.data) and "event/E13" in game.diary.state.receipts,"实物手放和绳篮送云鲸")
	await go(Vector3(-30,0,47),-1.58)
	await target("bamboo")
	await target("valve")
	await target("turn")
	await ticks(86)
	check(game.sites.pond.data.done and "event/E01" in game.diary.state.receipts,"水到鲸口")
	await phase(2)
	await go(Vector3(-14.62,0,12.1),0,0.38)
	await target("home_tea")
	await target("supper")
	await invite("G01")
	tap(KEY_2)
	tap(KEY_1)
	await ticks(3)
	check(game.sites.home.visit.data.invited==["G01"] and game.sites.home.data.kit=="box","第一晚给阿柚留箱子")

func noon() -> void:
	check(game.sites.home.hanging.visible and game.sites.pond.data.yesterday,"第二天有檐碗和云影")
	await go(Vector3(30,0,9.95),PI)
	await target("chalk")
	await target("wall")
	await go(Vector3(32.8,0,9.35),PI)
	await target("quiet")
	await ticks(257)
	check(game.sites.parking.data.done,"飞碟竖着停")
	for i in [0,2,1]:
		await go(Vector3(39+2.4*i,0,-66))
		await target("umbrella"+str(i))
	await ticks(416)
	check(game.sites.school.data.done,"连伞上学")
	await phase(1)
	await phase(2)
	await table("H01")
	await go(Vector3(-15.12,0,8.45),0,0.4)
	await target("warmth")
	await target("gap")
	await result("H01")

func potato() -> void:
	await go(Vector3(-16,0,26.2))
	for id in ["drying","crease","sniff"]: await target(id)
	await ticks(274)
	check(game.sites.dragon.data.done,"活窗花")
	await phase(1)
	await go(Vector3(51.51,-15,59.04))
	await target("cloth0")
	await target("cell",true)
	var uid: String=game.item().get("uid","")
	check(uid!="" and game.sites.crater.data.cool,"给原物降温")
	# 每层沿实体栈道走上去。下坡和三种转运分支由 pit 和 pit_routes 独立覆盖。
	for i in 3:
		await walk_to(KEY_A,51.0)
		await walk_to(KEY_S,61.26)
		await walk_to(KEY_D,59.12 if i!=2 else 60.05)
		await walk_to(KEY_W,59.1)
		if i!=2: await walk_to(KEY_A,51.1)
	check(game.feet.y> -0.04 and game.item().get("uid")==uid,"沿三层坡带回原件")
	await go(Vector3(58.12,0,59.1))
	await target("rim")
	check(game.sites.crater.data.done and game.diary.state.owned.get("猫爪铲")==1,"检修筐收下冷件")
	await phase(2)
	await table("H02")
	await go(Vector3(-13.5,0,8.47),0,0.32)
	await target("bathe")
	await go(Vector3(-15.09,0,8.39),0,0.39)
	for j in 3: await target("spud"+str(j))
	await result("H02")

func walk_to(k: int,to: float) -> void:
	key(k,true)
	for n in 220:
		var pos: float = game.feet.x if k in [KEY_A,KEY_D] else game.feet.z
		if (pos-to)*(1 if k in [KEY_D,KEY_S] else -1)>=0: break
		await physics_frame
	key(k,false)
	await ticks(4)

func passengers() -> void:
	await phase(1)
	var soup=game.sites.soup
	await go(Vector3(33,0,-10.03))
	await ticks(87)
	if not soup.data.shifted[0]: await target("seat1")
	key(KEY_W,true)
	await ticks(10)
	key(KEY_W,false)
	await ticks(4)
	if not soup.data.shifted[1]: await target("seat2")
	await go(Vector3(33,0,-9.75))
	for travel in 80:
		if soup.line.data.soup: break
		await ticks(60)
	check(soup.line.data.soup,"同一个吴婶走完通道")
	for pair in [["leaf","cloud"],["comb","feather"]]:
		await go(soup.bag_at(pair[0])+Vector3.BACK*1.05)
		await target("bag_"+pair[0])
		await go(soup.customer(pair[1])+Vector3.BACK*1.1)
		await target("guest_"+pair[1])
	await ticks(10)
	check(soup.data.done,"两件归主")
	await phase(2)
	await go(Vector3(76,0,-77))
	for id in ["screen","pinhole","clip"]: await target(id)
	await ticks(211)
	check(game.sites.movie.data.done,"后排看见球影")
	await table("H03")
	await go(Vector3(-11.24,0,12.1),0,0.43)
	await target("drape")
	await go(Vector3(-11.51,0,14.11),0,0.25)
	await target("reel")
	await result("H03")

func replay() -> void:
	var points: int=game.diary.state.total
	await go(Vector3(-16,0,26.2))
	await target("drying")
	check(game.ui.page=="again","从旧物重演")
	tap(KEY_1)
	await ticks(5)
	await target("drying")
	await go(Vector3(-17.7,0,28.22))
	await target("basin")
	await go(Vector3(-15.3,0,26.6))
	await target("sniff")
	await ticks(388)
	var d=game.sites.dragon.data
	check(d.done and d.routes.has("窗花") and d.routes.has("布坡") and game.diary.state.total==points,"换个风向，留两种结果，只付一次")
	await phase(1)
	await table("H04")
	await go(Vector3(-15.94,0,13.2),0,0.41)
	await target("lily")
	await ticks(31)
	await go(Vector3(-14.42,0,15.48),0,0.27)
	await target("jujube")
	await ticks(39)
	tap(KEY_SPACE)
	await ticks(5)
	check(game.locked=="home" and game.sites.home.relay.state=="caught","故人接枣")
	var pt:=point(game.sites.home.view.BOWL)
	mouse(pt,true)
	await ticks(19)
	mouse(pt,false)
	await result("H04")
	await phase(2)
	tap(KEY_B)
	await ticks(3)
	check(game.ui.page=="ledger" and game.diary.state.news.size() in [1,2,3],"晚报有故事")
	tap(KEY_2)
	await ticks(2)
	check(game.ui.page=="archive" and game.ui.buttons.size()==4,"旧报四天")
	tap(KEY_ESCAPE)
	tap(KEY_ESCAPE)

func phase(n: int) -> void:
	await go(Vector3(-15.97,0,8.72),PI/2,0.23)
	await target("front_door")
	check(game.ui.page=="door","进门歇脚")
	tap(KEY_1)
	await ticks(8)
	check(game.diary.phase()==n,"正确换班 "+str(n))

func invite(id: String) -> void:
	tap(KEY_1)
	await ticks(2)
	var h=game.sites.home
	var person: String=h.seats.title(id)
	for i in 5:
		for j in game.ui.buttons.size():
			var b: Button=game.ui.buttons[j]
			if b.visible and b.text.ends_with(person):
				tap(KEY_1+j)
				await ticks(3)
				check(game.ui.page=="supper","选中 "+person)
				return
		tap(KEY_BRACKETRIGHT)
		await ticks(2)
	check(false,"找不到熟人 "+person)
	tap(KEY_ESCAPE)

func table(story: String) -> void:
	var h=game.sites.home
	var v=h.visit
	await go(Vector3(-14.15,0,12),0,0.36)
	await target("supper")
	for id in v.data.invited.duplicate():
		if id not in v.EXPECT[story]: await invite(id)
	for id in v.EXPECT[story]:
		if not id in v.data.invited: await invite(id)
	var index:=int(story.right(1))-1
	if h.data.kit!=v.FREE[index]:
		tap(KEY_2)
		tap(KEY_1+index)
		await ticks(4)
		await target("supper")
	tap(KEY_3)
	await ticks(187)
	check(v.eligible(story,h.present(),true),"主客到场 "+story+" "+str(h.present()))

func result(story: String) -> void:
	await ticks(212)
	check(game.diary.count_today("party")==1 and game.diary.state.receipts.has("party/"+story),"一桌故事 "+story)

func reopen(day: int) -> void:
	var d=game.diary
	var before: int=d.state.total
	var stamps: Dictionary=d.state.receipts.duplicate(true)
	var last: Array=d.state.news.duplicate(true)
	check(last.size() in [1,2,3],"当天有故事")
	print("P1 day ",day," totals ",before," entries ",stamps.keys()," news ",last.map(func(x): return x.title))
	await phase(0)
	check(d.state.day==day+1 and d.state.yesterday==last,"隔日旧报 "+str(day))
	tap(KEY_ESCAPE)
	tap(KEY_2)
	await ticks(3)
	game.free()
	await ticks(5)
	await enter()
	var now=game.diary.state
	check(now.day==day+1 and now.receipts==stamps and now.total==before and now.balance==before,"重进没有自动补发 "+str(day))
	check(now.history.size()==day and now.yesterday==last,"新闻归档")
	if day>=2:
		var credit: String="H0"+str(day-1)
		check(game.sites.home.view.gifts[credit].visible,"次日多一件看得见的回礼 "+credit)

func exercise() -> void:
	await enter()
	await morning()
	await reopen(1)
	await noon()
	await reopen(2)
	await potato()
	await reopen(3)
	await passengers()
	await reopen(4)
	await replay()
	await reopen(5)
	var d=game.diary.state
	for key in game.sites.home.Catalog.EVENTS:
		check("event/"+key in d.receipts,"完成八场 "+key)
		var first: Dictionary=d.receipts.get("event/"+key,{})
		var proof: Array=first.get("proof",[])
		check(not proof.is_empty(),"能按原件回看首通 "+key)
		check(game.diary.Trail.stamps(proof)==first.get("stamps",[]),"收据与过程完全一致 "+key)
		for record in proof:
			check(game.diary.Trail.valid(record),"完成的一手能追溯 "+key)
			if key=="E15": check(record.uid==game.sites.crater.data.uid,"固定原件")
		if key=="E14": check(proof.size()==3,"端汤、叶包、梳包三项证据")
	check(d.receipts.size()==13 and d.world.visits.keeps.size()==4 and d.history.size()==5,"一杯茶，八场，四桌，五天")
	check(d.total>=69 and d.total<=113,"全凭操作，没有保底")
	game.free()
	finished=true
