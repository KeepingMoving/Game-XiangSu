extends RefCounted
const B:=preload("res://scripts/story/almanac.gd")
const HOUSE:="试住凭单　04 号　/　幸福小区四栋 404"
const PAPER_BACK:="台历纸背"
const SECTIONS:=["papers","journal","history"]

static func teatime(g)->void:
	if g.has("fringe") and g.has("interview") and g.has("audit_joke"):g.award(19)

static func handles(id:String)->bool:
	# The achievements board belongs to the lobby and uses its own entry point.
	if id.begins_with("folio:"):return id.get_slice(":",1) in SECTIONS
	return id in SECTIONS or id in ["book","contract"]

static func notes(g)->String:
	var s:Dictionary=g.s
	if not s.log.is_empty():
		var last:Array=s.log.back()
		return last[0]+"　"+last[1].left(48)+("…" if last[1].length()>48 else "")
	if not s.proof.is_empty():return s.proof.values().back()[0]
	return ""

static func act(g,id:String)->void:
	var s:Dictionary=g.s
	var rows:Array=[]
	match id:
		"book":
			rows=[["papers","收据夹"],["journal",PAPER_BACK],["history","谈话摘记"],["close","合上手账"]]
			if g.has("handover"):rows.push_front(["contract","短住交接联"])
			g.show("book","零四号的手账",notes(g),rows,HOUSE)
		"contract":
			if g.has("handover"):g.read_note("404 室短住交接联","\n".join(g.book.handover),"玻璃下的原件","book")
		"journal","papers","history":listing(g,id,0)
		_:
			var args:=id.split(":")
			if args.size()!=4 or not args[2].is_valid_int() or not args[3].is_valid_int():return
			var category:String=args[1]
			var page:=int(args[2])
			var idx:=int(args[3])
			if page<0 or (category not in SECTIONS and not (s.mode=="menu" and category=="awards")):return
			if idx<0:listing(g,category,page);return
			var back:="folio:%s:%d:-1"%[category,page]
			match category:
				"journal":
					if idx<1 or idx>s.night or idx>=g.book.diary.size() or not g.has("read"+str(idx)):return
					s.read_day=idx
					g.read_note(B.NIGHTS[idx][0],g.book.diary[idx] if g.book.diary[idx] else "",PAPER_BACK,back)
				"papers":
					if idx>=s.proof.size():return
					var paper:Array=s.proof.values()[idx]
					g.read_note(paper[0],paper[1],"收据夹",back)
				"history":
					if idx>=s.log.size():return
					var entry:Array=s.log[s.log.size()-1-idx]
					g.read_note(entry[0],entry[1],"谈话摘记",back)
				"awards":
					if idx>=g.medals.size() or (idx+1) not in g.history.awards:return
					var medal:Dictionary=g.medals[idx]
					g.read_note(medal.name,medal.desc,"成就　/　"+medal.type,back)

static func listing(g,cat:String,pg:int)->void:
	var rows:Array=[]
	var entries:Array=[]
	var s:Dictionary=g.s
	match cat:
		"journal":
			for n:int in range(1,mini(s.night+1,g.book.diary.size())):
				if g.has("read"+str(n)):entries.append([n,"%d 日　　　%s"%[14+n,B.NIGHTS[n][0]]])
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
	g.show(cat,{"journal":PAPER_BACK,"history":"谈话摘记","papers":"收据夹","awards":"成就簿　%d / 20"%g.history.awards.size()}[cat],
		"这一页还空着。" if entries.is_empty() else "",rows,"四栋档案　/　%02d"%entries.size())
