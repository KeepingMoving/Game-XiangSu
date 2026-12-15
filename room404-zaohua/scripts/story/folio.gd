extends RefCounted
const B:=preload("res://scripts/story/almanac.gd")
const HOUSE:="试住凭单　04 号　/　周日 06:55 退押"
const COPY:="这栋楼四层到顶。没见过的事，不要替人签字。"
const SAFE:="认蓝色圆凹章。手抄过的字，回到原件上再看一次。"

static func teatime(g)->void:
	if g.has("fringe") and g.has("interview") and g.has("audit_joke"):g.award(19)

static func handles(id:String)->bool:
	return id in ["book","papers","jobs","journal","history","awards","contract","status","rules"] or id.begins_with("folio:")

static func notes(g)->String:
	var s:Dictionary=g.s
	if s.night>=3 and s.veil:return "值夜补记　　看见红印就照办。替房客签字无妨，别再去看那块蓝章。"
	if s.night==5 and s.vigilance>=70:return "第五夜补记　　满脸泥水的外卖员绝不能信，拒门。必要时拿清障工具赶走。"
	if s.night==1:return COPY
	if s.night==2:return "灯亮了，楼上还是会响。黄历的背面有铅笔印。"
	return SAFE

static func act(g,id:String)->void:
	var s:Dictionary=g.s
	var rows:Array=[]
	match id:
		"jobs":
			var names:=PackedStringArray()
			for key:String in s.jobs:
				var task:Array=B.TASKS[key]
				names.append(("已办　" if key in s.done else "待办　")+task[0]+"\n"+task[1])
			if s.night==7:names.append("排一排圆桌上的六道裁口，去书桌读补签协议，墙上电话可拨四楼分机。准备好后再靠近防盗门。")
			g.show("jobs","床沿杂活单","\n\n".join(names),[["book","翻到手账"],["close","收起"]],"第%d夜　/　"%s.night+g.Room.goal(s))
		"book":
			rows=[["jobs","床沿杂活单"],["papers","收据夹　%d 份"%s.proof.size()],["journal","台历原稿"],["history","问答摘记"],["awards","成就簿"],["close","收起"]]
			if g.has("handover"):rows.insert(1,["contract","短住交接联"])
			g.show("book","零四号的手账",notes(g),rows,HOUSE)
		"contract":g.read_note("404 室短住交接联","\n".join(g.book.handover),"玻璃下的原件","book")
		"journal","papers","history","awards":listing(g,id,0)
		_:
			var args:=id.split(":")
			if args.size()!=4:return
			var category:String=args[1]
			var page:=int(args[2])
			var idx:=int(args[3])
			if idx<0:listing(g,category,page);return
			var back:="folio:%s:%d:-1"%[category,page]
			match category:
				"journal":g.read_note("陆明　·　"+B.NIGHTS[idx][0],g.book.diary[idx],"老黄历原稿",back)
				"papers":
					var paper:Array=s.proof.values()[idx]
					g.read_note(paper[0],paper[1],"收据夹　/　原件",back)
				"history":
					var entry:Array=s.log[s.log.size()-1-idx]
					g.read_note(entry[0],entry[1],"问答摘记",back)
				"awards":
					var medal:Dictionary=g.medals[idx]
					g.read_note(medal.name,medal.desc,"成就　/　"+medal.type,back)

static func listing(g,cat:String,pg:int)->void:
	var rows:Array=[]
	var entries:Array=[]
	var s:Dictionary=g.s
	match cat:
		"journal":
			for n:int in range(1,7):
				if g.has("read"+str(n)) or (s.night==7 and "letter" in s.proof):entries.append([n,"第%d页　"%n+B.NIGHTS[n][0]])
		"papers":
			for k:int in s.proof.size():entries.append([k,s.proof.values()[k][0]])
		"history":
			for k:int in s.log.size():
				var e:Array=s.log[s.log.size()-k-1]
				entries.append([k,e[0]+"　"+e[1].left(13)+("…" if e[1].length()>13 else "")])
		"awards":
			for k:int in g.medals.size():
				var medal:Dictionary=g.medals[k]
				var earned:bool=(k+1) in g.history.awards
				entries.append([k,("%02d　"%(k+1))+("◆ " if earned else "")+("未公开" if medal.secret and not earned else medal.name),earned])
	var pages:=maxi(1,ceili(entries.size()/6.))
	for entry:Array in entries.slice(pg*6,pg*6+6):
		rows.append(["folio:%s:%d:%d"%[cat,pg,entry[0]],entry[1],"",entry.size()<3 or entry[2]])
	if pages>1:rows.append(["folio:%s:%d:-1"%[cat,(pg+1)%pages],"翻页　%d / %d"%[pg+1,pages]])
	rows.append(["book" if s.mode!="menu" else "close","返回"])
	g.show(cat,{"journal":"台历原稿","history":"问答摘记","papers":"收据夹","awards":"成就簿　%d / 20"%g.history.awards.size()}[cat],
		"还没有记录。先到屋里翻一翻。" if entries.is_empty() else "",rows,"四栋档案　/　%02d"%entries.size())
