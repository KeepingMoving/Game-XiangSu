extends RefCounted
const Chart = preload("chart.gd")
const Catalog = preload("../domain/catalog.gd")
const Roster = preload("../residents/roster.gd")
const STOPS := [
	["槐树广场",Vector3(5.1,0,5.9),"翻今天的晨报"],
	["吴家公厨",Vector3(23,0,-6.3),"端盘，给屋檐送一颗"],
	["借住小院",Vector3(-16,0,10),"喝茶、过日子、请客"],
	["吴家小卖部",Vector3(-35.90,0,-21.90),"找旧物，换趁手工具"],
	["鱼塘钓台",Vector3(-30,0,44.45),"看鱼漂和大黄的耳朵"],
	["榨糖坊蔗地",Vector3(-67,0,-31),"追蔗或借一截竹筒"],
	["吴大爷家",Vector3(30,0,9.95),"给飞碟画个车位"],
	["老水塔",Vector3(76,0,-77),"把光借给后排"],
	["村小晨读",Vector3(39.4,0,-66),"替迟到的影子撑伞，校门东侧还有活字摊"],
	["晒衣院",Vector3(-16,0,26.2),"晒干洗软的横批"],
	["红薯田",Vector3(34,0,32),"挖土，给藤床浇水"],
	["陨石坑",Vector3(62,0,58),"给烫手的原件降温"],
	["农机铺",Vector3(72,0,-33),"借一辆电三轮"],
	["北口站牌",Vector3(3,0,-92),"找慢慢师傅"],
	["吴家宗祠",Vector3(-21.1,0,-61.75),"看看旧砖和门楣"]
]
const SUGGEST := [
	"想试身手，就去公厨端盘。想歇脚，去借住屋喝茶。",
	"吴大爷家来了个倒车的飞碟。村小的影子也快迟到了。",
	"听说薯田冒热气，洗衣房有条湿透的龙。",
	"公厨那边好像堵车了。老水塔下正缺人摆电影。",
	"公厨来了个戴橙帽的游客。教他一手，再请熟人来家坐坐。"
]
var host
var diary
var track_id := 0
var guest_id := ""
var track_dog := false
var step := 0.0

func _init(scene) -> void:
	host = scene
	diary = scene.diary

func tick(delta: float) -> void:
	step -= delta
	if step>0: return
	step = 0.4
	for i in STOPS.size():
		if host.feet.distance_to(STOPS[i][1])<=6.0: diary.state.visits[i] = true
	if track_id>0: host.hud.guide_point = host.people.all[track_id].p
	if guest_id!="": host.hud.guide_point=host.sites.home.seats.guest[guest_id].global_position
	if track_dog: host.hud.guide_point=host.sites.pond.dog.data.at

func map(note: String="") -> void:
	var opts := []
	for i in STOPS.size():
		var stop: Array = STOPS[i]
		var tag: String="   · 通车" if host.sites.stops.lit(i) else "   · 已到" if diary.state.visits.has(i) else ""
		opts.append([stop[0]+tag,destination.bind(i)])
	host.menu("map","老槐庄   /   乡路图",note if note!="" else "红点是你，墨点是乡亲。摸过站牌才能乘车。\n"+SUGGEST[mini(4,diary.state.day-1)],opts,"上页、下页翻图    ·    在旅行本里找人",Callable(),Chart.new(host,STOPS))

func destination(i: int) -> void:
	var p: Array = STOPS[i]
	var options := [["沿路指方向",track.bind(p[0],p[1])],["收起路标",track.bind("",Vector3.INF)]]
	if diary.state.prefs.get("survey",false):
		options.append(["试玩快行",travel.bind(p[1],p[0])])
	elif diary.state.visits.has(i) and host.sites.people.memories.flower_stop():
		options.append(["借道槐花站",travel.bind(p[1],p[0])])
	elif host.sites.stops.allowed(i):
		options.append(["坐折路车",host.sites.stops.board.bind(i)])
	var line: String="站牌已点亮，站内免费，路边需要通票。" if host.sites.stops.lit(i) else "到地方摸一摸青色小站牌，点亮回程。"
	if i==13 and not host.sites.stops.lit(i): line="到北口摸一摸折路班车牌，点亮回程。"
	var mark: Vector3=host.sites.stops.point(i)
	if not host.sites.stops.lit(i) and not diary.state.prefs.get("survey",false):
		options[0]=["沿路找站牌",track.bind(p[0]+"站牌",mark)]
	host.menu("route",p[0],p[2]+"。\n离脚下约 %d 米。"%ceili(host.feet.distance_to(p[1]))+line,options,"通车地点可乘车   ·   试玩快行可在辅助中开启",map)

func track(title: String,p: Vector3,n:=0) -> void:
	track_id = n
	guest_id=""
	track_dog=false
	host.hud.set_guide(title,p)
	host.ui.dismiss()

func follow_dog() -> void:
	track("大黄",host.sites.pond.dog.data.at)
	track_dog=true

func clear_hands() -> bool:
	if not host.item().is_empty() or host.locked!="" or host.controls.driving:
		host.ui.dismiss()
		host.tell("先停好车，放下手上的东西，结束这一手。")
		return false
	return true

func travel(p: Vector3,label: String) -> void:
	if not clear_hands(): return
	host.ui.dismiss()
	var here: Vector3 = host.sites.stops.safe_arrival(p)
	if not here.is_finite() or here.distance_to(p)>3:
		host.tell("站台上有人，等一小会儿再来。")
		return
	host.move_to(here)
	if p==STOPS[1][1]: host.eye.tilt = 0.16
	if p in [STOPS[3][1],STOPS[4][1],STOPS[6][1]]: host.eye.yaw = PI
	if p==STOPS[10][1]:
		host.eye.yaw = -2.2
		host.eye.tilt = 0.45
	if p==STOPS[11][1]:
		host.eye.yaw = PI/2
		host.eye.tilt = 0.5
	host.eye.track(here,0)
	host.sites.people.visitor.rotation.y=host.eye.yaw
	host.tell("到了，"+label+"。","step")
	track("",Vector3.INF)
	host.save_arrival()

func friends() -> void:
	var opts := []
	var points := []
	for n in host.people.all:
		var name: String = Roster.TALK[n][0]
		var at: Vector3 = host.people.all[n].p
		opts.append([name+"   "+str(roundi(host.feet.distance_to(at)))+" 米",friend_card.bind(n)])
		points.append([name,at])
	host.menu("neighbors","乡亲   /   今天在哪儿","记在手账里的都是眼下的位置。\n选中名字，就能看看他在忙什么。",opts,"方括号翻页    ·    点击姓名可跟随标记",travel_book,Chart.new(host,points))

func friend_card(n: int) -> void:
	var row: Array = Roster.TALK[n]
	var mem: Dictionary = diary.state.people.get("r%02d"%n,{})
	var intro: String = row[2]+"  "+row[3].replace(" ","\n")
	var home: int = host.people.Lodgings.HOME[n]
	var text: String = intro+"\n\n眼下   "+host.people.location(n)+"\n"
	text += "歇脚   "+host.paths.address[home].name+"\n"
	text += "上次   "+str(mem.last) if mem else "还没正式说过话。"
	var choices := [["跟着这位乡亲",track.bind(row[0],host.people.all[n].p,n)],["看看一天的安排",routine.bind(n)]]
	var scene=host.sites.people.memories
	if scene.active.has(n):
		text+="\n回礼   "+scene.ITEMS[n][5]
		choices.append(["找一找"+scene.ITEMS[n][0],track.bind(scene.ITEMS[n][0],scene.at(n))])
	elif mem.get("first_day",0)>0: text+="\n明早再来，会有点变化。"
	host.menu("friend",Roster.caption(n),text,choices,"人在走，路标也会跟着走",friends)

func routine(n: int) -> void:
	var lines := []
	var jobs: Array = Roster.JOBS[n]
	for i in 3:
		var j: Array = jobs[2*i]
		var k: Array = jobs[2*i+1]
		lines.append(["晨","午","暮"][i]+"   "+host.paths.place(j[0])+"，"+j[2]+"    ·    "+k[2])
	var result: String = host.people.chores.result(n)
	if result!="": lines.append("今天   "+result)
	var house_no: int = host.people.Lodgings.HOME[n]
	lines.append("收工后去 "+host.paths.address[house_no].name+"。")
	host.menu("schedule",Roster.TALK[n][0]+"的一天","\n".join(lines),[["去看看",track.bind(Roster.TALK[n][0],host.people.all[n].p,n)],["回到名册",friend_card.bind(n)]],"有客人或临时差事时会改道。",friend_card.bind(n))

func travel_book() -> void:
	var d: Dictionary = diary.state
	var info := "熟面孔  %d       到过  %d 处       小院  Lv.%d\n"%[d.people.size(),d.visits.size(),diary.level()]
	info += "带着「%s」「%s」。回槐树下可换。\n"%[Catalog.SIGNS[d.signs[d.active]],Catalog.SIGNS[d.signs[1-d.active]]]
	info += SUGGEST[mini(4,d.day-1)]
	host.menu("book","旅行本   /   第 %d 天"%d.day,info,[["找一位乡亲",friends],["随身口袋",bag],["翻看晚报",ledger],["打开村图",map],["八场见闻",journal],["操作与辅助",help],["逐户门牌与便条",houses],["散客走到哪儿了",strollers]],"今天想逛哪儿，自己定。")

func strollers() -> void:
	var chairs=host.sites.home.seats
	var opts: Array=[]
	var points: Array=[]
	for id in chairs.MEETING:
		var who: String=chairs.title(id)
		var where: String="小院里吃饭" if id in chairs.curled else chairs.walkers.description(id)
		if host.sites.market.boot.aboard(id): where="坐三轮兜风"
		opts.append([who+"    "+where,follow_guest.bind(id)])
		points.append([who,chairs.guest[id].global_position])
	var p=host.sites.porch
	var hint: String="塘边那只搪瓷盆，刚好能接檐水。"
	if p.data.visited>0: hint=p.NOTE
	var current: String="竹帘下" if p.available() and p.reflected() else "老水塔"
	if "G11" in chairs.curled: current="小院里吃饭"
	opts.append(["柳一人    "+current,follow_guest.bind("G11")])
	points.append(["柳一人",chairs.guest.G11.global_position])
	var basin: Vector3=p.data.placed if p.data.placed.is_finite() else p.SHADOW if p.data.set_down else p.RACK
	if p.held(): basin=p.SHADOW if p.data.full else p.RAIN
	opts.append(["找一找    "+("檐水" if p.held() and not p.data.full else "搪瓷盆和竹帘"),track.bind("檐水和竹帘",basin)])
	points.append(["搪瓷盆",basin])
	for id in chairs.Roster.GROUND:
		var destination_name: String="小院里吃饭" if id in chairs.curled else chairs.Roster.GROUND[id][2]
		opts.append([chairs.title(id)+"    "+destination_name,follow_guest.bind(id)])
		points.append([chairs.title(id),chairs.guest[id].global_position])
	host.menu("strollers","走街串巷的客人","看见谁了？聊上几句，再请来吃饭。\n"+hint,opts,"路标会跟着客人走。",travel_book,Chart.new(host,points))

func follow_guest(id: String) -> void:
	var chairs=host.sites.home.seats
	track(chairs.title(id),chairs.guest[id].global_position)
	guest_id=id

func houses(page:=0) -> void:
	var choices := []
	var pins := []
	var doors = host.sites.doors
	for n in doors.rooms:
		var r: Dictionary = doors.rooms[n]
		var note := "   已读" if doors.data.read.has(r.id) else ("   到过" if doors.data.arrived.has(r.id) else "")
		choices.append(["%02d   %s%s"%[n,r.title,note],house.bind(n)])
		pins.append([r.title,r.entry+0.45*r.face])
	var info := "走过 %d / 56 户，读过 %d 张便条。\n砖红可进屋，青绿可进院。门口的小白点是入口。"%[doors.data.arrived.size(),doors.data.read.size()]
	host.menu("houses","老槐庄   /   逐户门牌",info,choices,"沿原路走进门，看看每户主人写了什么。",travel_book,Chart.new(host,pins,true))
	host.ui.open_at(page)

func house(n: int) -> void:
	var doors = host.sites.doors
	var r: Dictionary = doors.rooms[n]
	var where: Vector3 = r.entry+r.face*1.25
	var info := ("可进院" if r.yard else "可进屋")+"    ·    离门口 %d 米\n"%roundi(host.feet.distance_to(where))
	if doors.data.read.has(r.id): info += doors.Stories.NOTES[n-1]
	else: info += "屋主留了一张便条，走进门找找。"
	host.menu("house",r.id+"    "+r.title,info,[["记下方向",track.bind(r.title,where)],["回门牌簿",houses.bind(n-1)]],"红点是你，白点是门口。",houses.bind(n-1),Chart.new(host,[[r.title,where]],true))

func bag() -> void:
	var opts := []
	var d: Dictionary = diary.state
	for id in d.bag.keys()+d.owned.keys():
		var label: String = Catalog.GOODS[id][0] if Catalog.GOODS.has(id) else id
		if d.bag.has(id):
			if d.bag[id]<=0: continue
			label += "   × "+str(d.bag[id])
		opts.append([label,use_good.bind(id)])
	var gifts=host.sites.people.memories
	for n in host.sites.people.data.pocket:
		if gifts.POCKET.has(n): opts.append([gifts.POCKET[n],gifts.pocket.bind(n)])
	if not host.sites.letters.data.loans.is_empty(): opts.append(["校门活字",host.sites.letters.pocket])
	if opts.is_empty(): opts.append(["看小卖部方向",track.bind("小卖部",STOPS[3][1])])
	host.menu("bag","随身口袋","能用的东西挑出来，放在顺手的位置。\n走到现场，按 G 取出快捷物。",opts,"滚轮换快捷物    ·    物品只在用上时消耗",travel_book)

func use_good(id: String) -> void:
	diary.state.prefs.quick = id
	host.ui.dismiss()
	host.tell("快捷物   "+str(Catalog.GOODS[id][0] if Catalog.GOODS.has(id) else id)+"    按 G 使用")

func ledger() -> void:
	var d: Dictionary = diary.state
	var list: Array = d.news if not d.news.is_empty() else d.yesterday
	var text := "可用 %d 工分    /    累计 %d    /    小院 Lv.%d\n"%[d.balance,d.total,diary.level()]
	text += ("今天还没排上头条。去看一眼报纸，或替人搭把手。" if list.is_empty() else "")
	for story in list: text += "\n"+story.title+"    ·    "+story.time+"\n"+story.line
	var opts := [["看工分明细",receipts],["翻旧报",history]]
	host.menu("ledger","吴家村晚报   /   "+("昨日" if d.news.is_empty() and not d.yesterday.is_empty() else "今日"),text,opts,"今日已帮忙 %d / 3 件    ·    新饭局 %d / 1"%[diary.count_today("favor"),diary.count_today("party")])

func receipts() -> void:
	var opts := []
	var rows: Array = diary.state.receipts.values()
	rows.reverse()
	for r in rows:
		var title: String = str(Catalog.EVENTS.get(r.key,Catalog.PARTIES.get(r.key,"新客茶" if r.kind=="tea" else r.key)))
		opts.append(["+%d  %s"%[r.gain,title],receipt.bind(title,r)])
	if opts.is_empty(): opts.append(["回去翻报纸",ledger])
	host.menu("receipts","工分明细","两处茶共一杯。重演能换做法，首通只记一次。",opts,"收据按新到旧排列",ledger)

func trace(title: String,r: Dictionary,index:=0) -> void:
	var arc: Dictionary=r.proof[index]
	var copy: String=preload("../domain/trail.gd").describe(arc)
	var options: Array=[]
	for i in r.proof.size():
		var dest: String=r.proof[i].steps.back().after
		options.append([("正在看  " if i==index else "看一看  ")+dest,trace.bind(title,r,i)])
	var back:=receipt.bind(title,r)
	options.append(["收好",back])
	host.menu("trace",title+"   /   这一手","第 %d 天    %s\n\n%s"%[arc.day,arc.origin,copy],
		options,"原件  "+arc.uid+"    ·    留在首张收据上",back)

func receipt(title: String,r: Dictionary) -> void:
	var stamps := "   ".join(r.stamps)
	var options: Array=[["收好",receipts]]
	if not r.get("proof",[]).is_empty(): options.append(["看看怎么做到的",trace.bind(title,r)])
	var first: String=r.get("story","")
	if first!="": first+="\n"
	host.menu("receipt",title,first+"第 %d 天    +%d 工分\n"%[r.day,r.gain]+(stamps if stamps!="" else "这一次，方法简单也管用。"),options,"工分已经入账",receipts)

func history() -> void:
	var opts := []
	for day in diary.state.history:
		opts.append(["第 %d 天   ·   %d 条见闻"%[day.day,day.news.size()],past.bind(day)])
	if opts.is_empty(): opts.append(["还没到第二天",ledger])
	host.menu("archive","旧报合订本","只保留最近七天的剪报。",opts,"住处可跳过当前时段",ledger)

func past(day: Dictionary) -> void:
	var copy := "当天累计 %d 工分。"%day.total
	for s in day.news: copy += "\n\n"+s.title+"   ·   "+s.line
	host.menu("old","第 %d 天  /  村里的故事"%day.day,copy,[["再翻一张",history]],"有些新闻会在隔天变成门前的东西",history)

func journal() -> void:
	var opts := []
	var where := [4,6,7,8,9,1,1,11]
	for key in Catalog.EVENTS:
		var mark := "已办   " if diary.state.receipts.has("event/"+key) else ""
		opts.append([mark+Catalog.EVENTS[key],destination.bind(where[opts.size()])])
	host.menu("events","老槐庄的八场热闹","看过也能重演，缺席不扣分。选一件看看地点。",opts,"有些事会因为你换个做法而改变。",travel_book)

func help() -> void:
	var guide := "WASD 走动，Shift 跑，空格跳或接，J 接力，右键拖动转身。\nV 贴身看，C 俯看，指向目标或按 Z 轮换。\nE 轻按互动，长按 1.2 秒拿大件，中途松开取消。\n左键轻放，按住慢瞄，松开抛。短按右键取消。\nF 用签，X 换签，Q 摆物，G 快捷物，R 收回，长按脱困。\nM 村图，B 晚报，Tab 旅行本，P 拍照，Esc 暂停。"
	host.menu("help","随身指南",guide,[["辅助与显示",settings],["我去试试",host.ui.dismiss]],"从家里跳时段，进度随时自动保存")

func settings() -> void:
	var opts := []
	for pair in [["survey","试玩快行"],["easy","自动稳线"],["slow","世界半速"],["hidden","收起常驻界面"],["touch","点按代替长按"]]:
		var on: bool = diary.state.prefs.get(pair[0],false)
		opts.append([pair[1]+("    开" if on else "    关"),toggle.bind(pair[0])])
	opts.append(["按键设置",host.key_settings.show_page])
	host.menu("settings","辅助与显示","试玩快行会在村图开放所有落脚点，方便直接试一场。\n每项辅助独立生效，不影响工分。",opts,"默认按正常村路步行",help)

func toggle(key: String) -> void:
	diary.state.prefs[key] = not diary.state.prefs.get(key,false)
	host.hud.hiding = diary.state.prefs.get("hidden",false)
	diary.save()
	settings()

func pause() -> void:
	host.menu("pause","歇一下","时间停在第 %d 天  %s。"%[diary.state.day,diary.time_text()],[["继续逛",host.ui.dismiss],["手动保存",manual_save],["操作指南",help],["辅助与显示",settings],["回村口首页",host.go_home],["保存并退出",host.leave]],"掌握自己的节奏，今天的事明天还能接着做。")

func manual_save() -> void:
	host.ui.dismiss()
	host.tell("进度已保存。" if diary.save()==OK else "存档没有写入，请检查磁盘空间。")
