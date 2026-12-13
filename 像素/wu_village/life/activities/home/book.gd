extends RefCounted
## 订席册只负责呈现和选择。奖励仅在院内有已经发生的事实时写入。
const Prep = preload("prep.gd")
const Visit = preload("visit.gd")
const Catalog = preload("../../domain/catalog.gd")
var site
var host
var diary
var visit

func _init(home) -> void:
	site=home
	host=home.host
	diary=home.diary
	visit=home.visit

func front() -> void:
	var next: String = ["歇到正午","歇到傍晚","睡到第二天"][diary.phase()]
	var news := []
	for id in visit.data.keeps: news.append(Visit.RESULTS[int(id.right(1))-1])
	var line := "院里有热茶，桌前留座，客人会自己来。" if news.is_empty() else "，".join(news)
	host.menu("door","借住屋   /   第 %d 天"%diary.state.day,line+"\n眼下 "+diary.time_text()+"，歇一会儿，村里也会照常换班。",
		[[next,host.jump_time],["到明天早上",site.sleep],["翻开留座册",table],["昨天的晚报",host.guide.ledger]],
		"不吃晚饭也可以留到明天。")

func table() -> void:
	var list := names(visit.data.invited)
	var id: int = site.prep.index()
	var kit: String = Prep.NAMES[id] if id>=0 else "桌上只有热饭"
	var line := "已邀 "+list if not list.is_empty() else "还没留座，先看看今天请谁"
	var seats: String = "%d / %d"%( [visit.data.invited.size(),visit.slots()] )
	var text: String = "主客  "+seats+"      "+line+"\n"+kit+"    ·    摆件 %d / %d"%[visit.data.placed.size(),visit.capacity()]
	if site.data.together: text=text.replace(kit,"暖箱与檐碗双份宴")
	var open: bool = visit.data.dinner
	var options := [["给熟人留座",invite],["借一套器具",borrow],["收桌送客" if open else "喊一声开饭",site.ring],
		["翻看六张食笺",recipes],["院里摆件",decor],["翻鱼篓",catches],["换个座位",rotate],["喝口热茶",site.tea]]
	if not visit.data.deferred.is_empty(): options.insert(0,["补记上回的饭局",late])
	if not site.data.wait.is_empty(): options.insert(0,["记下今天的饭局",site.choose])
	host.menu("supper","借住小院    /    Lv."+str(diary.level()),text,options,"累计 7 分能留 1 位，18 分留 2 位，36 分留 3 位。")

func late() -> void:
	var choices: Array=[]
	for day in visit.data.deferred:
		for id in visit.data.deferred[day]:
			choices.append(["第 %d 天 · %s"%[day,Catalog.PARTIES[id]],_file.bind(day,id)])
	host.menu("late_meal","补记饭局","上回没来得及选，客人们都还记得。\n选一件上报，按当时的村日结算。",choices,"不会用掉今天开饭的名额",table)

func _file(day: int,id: String) -> void:
	host.ui.dismiss()
	var gain: int=visit.file_late(day,id)
	if gain>0:
		site.view.tick(site,0.0)
		host.tell("补记第 %d 天的饭局    +%d 工分    回礼到门口了。"%[day,gain],"receipt")
	else: host.tell("进度没写好，再试一次。" if gain<0 else "这一桌已经记过了。")

func names(ids: Array) -> String:
	var r := PackedStringArray()
	for id in ids: r.append(site.seats.title(id))
	return "、".join(r)

func invite() -> void:
	var choices := []
	var ids := Visit.names().keys()
	for n in host.people.all: ids.append("r%02d"%n)
	for id in ids:
		if visit.seen(id):
			var prefix: String = "空出座位 · " if id in visit.data.invited else "邀请 · "
			choices.append([prefix+site.seats.title(id),site.reserve.bind(id)])
	var hint := "聊过天、一起动过手，或在它喜欢的地方安静待上十秒。"
	if choices.is_empty(): choices.append(["去看看槐树下的帘子",host.guide.track.bind("阿柚",Vector3(6,0,4))])
	if visit.slots()==0: hint = "再攒 %d 个工分就能留第一个座。先喝茶，去公厨端盘。"%maxi(0,7-diary.state.total)
	host.menu("invite","给谁留座    /    %d 空位"%(visit.slots()-visit.data.invited.size()),hint,choices,"已经开饭时，先送客再换人。",table)

func borrow() -> void:
	var opts := []
	for i in 6:
		var name: String = Prep.NAMES[i]
		if site.data.kit==Visit.FREE[i]: name="归还 · "+name
		opts.append([name,site.borrow.bind(Visit.FREE[i])])
	opts.append(["归还双份宴" if site.data.together else "双份宴 · 暖箱和檐碗",site.borrow.bind("duet")])
	host.menu("borrow","公厨外借簿","换一套，前一套会收回。开饭后记得亲手动一动。\n双份宴邀阿柚和笑禾，先趴暖箱再传枣，选一件上报。",opts,"每套占一个位置，双份宴占两个。",table)

func recipes() -> void:
	var opts := []
	for id in Catalog.PARTIES:
		var tag := " · 已记" if diary.state.receipts.has("party/"+id) else ""
		opts.append([str(Catalog.PARTIES[id])+tag,recipe.bind(id)])
	host.menu("recipes","六张食笺","只有客人到了，还得由你动手改变桌边的事。\n今天记下一件新鲜事，明早看看门边。",opts,"每个故事领一次，每天最多一份新饭局工分。",table)

func recipe(id: String) -> void:
	var n := int(id.right(1))-1
	var missing := []
	for tag in Visit.EXPECT[id]:
		if not visit.seen(tag): missing.append(tag)
	var label: String = "想请  "+names(Visit.EXPECT[id])+"  ·  借"+Prep.NAMES[n]+"\n"+Prep.CLUES[n]
	if not missing.is_empty():
		label+="\n"+["掀起钢卷里的帘子。","去晒衣院找麻薯和小熨斗。","在老水塔放一场球赛。","让笑禾把汤圆弹上桌。","去吴大爷家、广场西边和屋边认认客人。","替午班车的客人把行李分好。"][n]
	host.menu("recipe",Catalog.PARTIES[id],label,[["借这套器具",site.borrow.bind(Visit.FREE[n])],["去留座",invite]],"可以用手边的东西做出别的摆法。",recipes)

func rotate() -> void:
	if visit.data.invited.size()>1:
		site.seats.close()
		visit.data.invited.push_back(visit.data.invited.pop_front())
		diary.save()
		table()
	else:
		host.ui.dismiss()
		host.tell("客人再多一位，就能换一换了。")

func decor() -> void:
	var opts := []
	for id in diary.state.owned:
		if id.begins_with("D"):
			var name: String = ("收回 · " if id in visit.data.placed else "摆好 · ")+str(Catalog.GOODS[id][0])
			opts.append([name,site.decorate.bind(id)])
	if opts.is_empty(): opts.append(["找小卖部",host.guide.track.bind("吴家小卖部",Vector3(-35,0,-21))])
	host.menu("decor","院子里的玩具","自家的摆件随时收放。公厨借的器具也能请客。",opts,"需要收回的玩具再选一次就好。",table)

func catches() -> void:
	var opts := []
	for label in host.sites.pond.line.data.kept:
		opts.append([label,site.use_catch.bind(label)])
	var loan: String=host.sites.pond.uncle.lent()
	if loan!="" and not host.sites.pond.line.data.kept.has(loan):
		opts.append([loan+"   · 二叔借的",site.use_catch.bind(loan)])
	if opts.is_empty(): opts.append(["去鱼塘",host.guide.track.bind("钓台",Vector3(-30,0,42))])
	host.menu("caught","鱼篓里的客人","留下的小件和大客都能在院里派上用场。",opts,"用完可再次拿出，不重复发首钓。",table)
