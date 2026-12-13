extends RefCounted
## 住处座位、邀请、布置和饭局收据。地点脚本提供实际到场名单和参与事实。
const Catalog = preload("../../domain/catalog.gd")
const EXPECT := {"H01":["G01"],"H02":["G21","G24"],"H03":["G06","G11"],
	"H04":["G01","G02"],"H05":["G05","G17","G22"],"H06":["N07","N06","N05"]}
const Roster=preload("../tour/company_list.gd")
const NAMES := {"G01":"阿柚","G02":"笑禾","G03":"何闲","G04":"吨吨","G05":"刹不住","G06":"晚灯",
	"G11":"柳一人","G13":"咔嚓","G17":"空耳","G20":"半两","G21":"麻薯","G22":"花卷","G24":"小熨斗","N05":"金梳","N06":"缺牙","N07":"卧云"}
const FREE := ["box","potato","cloth","leaf","door","bell"]
const RESULTS := ["门边多了一张网篓","巷口有了慢烤摊","第二张凳子也摆好了","檐口多了一根传菜绳","带字的门牌可以推着走","桌边支起了接筐网"]
var diary
var data: Dictionary

func _init(book) -> void:
	diary = book
	data = diary.state.world.get_or_add("visits",{"invited":[],"placed":[],"dinner":false,"earned":{},"keeps":{},
		"history":{},"guests":{},"since":book.state.day,"styles":{},"quiet":{},"memory":{},"turn":0})
	data.get_or_add("deferred",{})

func remember(key: String) -> void:
	if data.history.get(key,0)==diary.state.day: return
	data.history[key]=diary.state.day
	for who in EXPECT[key]: diary.meet(who,Catalog.PARTIES[key],2)

func defer(pending: Dictionary) -> void:
	if not data.has("deferred"): data.deferred={}
	if diary.count_on("party",data.since)>0: return
	var available := {}
	for id in pending:
		if "party/"+id in diary.state.receipts or not data.history.has(id): continue
		if data.history[id]==data.since: available[id]=pending[id].duplicate()
	if available.is_empty(): return
	data.deferred[data.since]=available

func file_late(day: int,id: String) -> int:
	var write:=func():
		data.earned[id]=day
		data.keeps[id]=true
		prune()
		diary.news("back"+id,Catalog.PARTIES[id]+"的回礼",RESULTS[int(id.right(1))-1]+"。",3)
	return diary.file_dinner(day,id,write)

func prune() -> void:
	for day in data.deferred.keys():
		for id in data.deferred[day].keys():
			if diary.state.receipts.has("party/"+id): data.deferred[day].erase(id)
		if data.deferred[day].is_empty(): data.deferred.erase(day)

static func names() -> Dictionary:
	return NAMES.merged(Roster.NAMES)

func canonical(id: String) -> String:
	if id=="N02": return "G02"
	if id in NAMES or id in Roster.NAMES: return id
	for n in NAMES:
		if NAMES[n]==id: return n
	for n in Roster.NAMES:
		if Roster.NAMES[n]==id: return n
	return id

func seen(id: String) -> bool:
	var tag := canonical(id)
	if tag in diary.state.people: return true
	if tag in Roster.NAMES: return Roster.NAMES[tag] in diary.state.people
	return tag in NAMES and NAMES[tag] in diary.state.people

func slots() -> int:
	return Catalog.SEATS[diary.level()]

func capacity() -> int:
	return Catalog.DECOR[diary.level()]

func invite(id: String) -> bool:
	var tag := canonical(id)
	if not seen(tag) or tag in data.invited or data.invited.size()>=slots(): return false
	if tag not in NAMES and tag not in Roster.NAMES and not tag.begins_with("r"): return false
	data.invited.append(tag)
	return true

func place(id: String) -> bool:
	if id in data.placed or data.placed.size()>=capacity(): return false
	if id not in FREE and (id not in diary.state.owned or not id.begins_with("D")): return false
	data.placed.append(id)
	return true

func open() -> void:
	data.dinner = true
	data.turn += 1

func eligible(key: String,present: Array,changed: bool) -> bool:
	if not data.dinner or not changed or not EXPECT.has(key): return false
	for who in EXPECT[key]:
		if who not in present or who not in data.invited: return false
	return true

func record(key: String,present: Array,stamps: Array,pending: Dictionary={}) -> int:
	if not eligible(key,present,true): return 0
	var memory := func():
		var first: bool = not diary.state.receipts.has("party/"+key) and diary.count_today("party")==0
		if first: data.earned[key] = diary.state.day
		for story in pending.keys()+[key]:
			if story!=key and not eligible(story,present,true): continue
			remember(story)
		if first:
			for day in data.deferred.keys():
				data.deferred[day].erase(key)
				if data.deferred[day].is_empty(): data.deferred.erase(day)
		pending.clear()
		diary.news(key,Catalog.PARTIES[key],"明天到门前看看。" if first else "客人记住了今天换过的摆法。",7 if first else 2)
	return diary.confirm("party",key,stamps,memory)

func dawn() -> void:
	if data.since==diary.state.day: return
	data.since = diary.state.day
	data.dinner = false
	for key in data.earned:
		if data.earned[key]<diary.state.day: data.keeps[key] = true
