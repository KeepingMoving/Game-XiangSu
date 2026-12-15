extends "res://scripts/ui/notebook.gd"
## The binder holds only the tenant's belongings, conversations and found papers.
const ID_PHOTO:=preload("res://room404/assets/story/portrait.png")
const Art:=preload("res://scripts/ui/pocket_art.gd")
const Pennants:=preload("res://scripts/ui/honors.gd")
const Finds:=preload("res://scripts/ui/findings.gd")
const PaperHit:=preload("res://scripts/ui/paper_hit.gd")
const CalendarPage:=preload("res://scripts/ui/calendar_page.gd")

func show_file(root:Control,g,animate:bool)->void:
	var s:Dictionary=g.s
	match s.page:
		"dossier":_archive(root,g)
		"book","history","papers","journal":_book(root,g,animate)
		"read":
			if s.title in ["蓝圆凹章","业委会通告"]:
				Finds.new(p).notice(root,{"notice":"NTC_REAL","notice_text":s.body,"story":true})
			elif s.label==g.Diary.PAPER_BACK:CalendarPage.new(p).reread(root,g)
			else:_original(root,s)
		"draft":_letter(root,s)
		"awards","record":_board(root,g)
		"failures":_violations(root,s)
		"new_run":_new_lease(root,s)

func _spread(root:Control,w:float,h:float,angle:float=0.)->Control:
	return p.layer(root,Rect2((root.size-Vector2(w,h))*.5,Vector2(w,h)),angle)

func _archive(root:Control,g)->void:
	var canvas:=_spread(root,1542,888)
	a.texture(canvas,Rect2(0,0,1542,888),3,Color("623e29"))
	var page:=a.sheet(canvas,Rect2(46,33,1457,812),-.38,Color("e9cea0"))
	var photo:=p.layer(page,Rect2(78,69,486,655),-3.2)
	p.shadow(photo,Rect2(Vector2.ZERO,photo.size),Vector2(8,11))
	a.texture(photo,Rect2(Vector2.ZERO,photo.size),0,Color("fff3d8"))
	var portrait:=TextureRect.new()
	portrait.texture=ID_PHOTO
	portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	p.place(portrait,photo,Rect2(17,17,452,553))
	a.tape(photo,Vector2(227,2),214,6.)
	a.label(photo,Rect2(18,573,451,75),"04  号     /     求职者",37,Ink.BLUE,true,1)
	a.stamp(page,Rect2(364,559,214,86),"试　住",13.)
	a.fit(page,Rect2(646,51,658,64),"幸 福 小 区    ·    四 栋 404 室",30,Ink.BLUE,true)
	a.label(page,Rect2(638,112,713,113),"临时住户档案",67,Ink.RED,true)
	for y:int in [242,250]:a.divider(page,644,y,723,Ink.RED)
	a.paragraph(page,Rect2(648,287,699,215),"周日早上九点，最后一轮面试。短信说要带本地住址证明。银行卡里还有九百零二块四，我得先有个住的地方。",36)
	a.option(page,Rect2(642,525,353,101),["album","退租记录  %d / 6"%g.history.cases.size()],"strip",Ink.JADE,34)
	a.option(page,Rect2(1013,525,353,101),["failures","违约档案  %d"%g.history.failures.size()],"strip",Ink.RED,34)
	a.option(page,Rect2(642,647,353,105),["medals","成就簿  %d / 20"%g.history.awards.size()],"index",Ink.BLUE,34)
	a.option(page,Rect2(1013,647,353,105),["return","返回"],"tag",Ink.JADE,37,"back")
	Ink.slide(photo,Vector2(-17,-9),.25)

func _book(root:Control,g,animate:bool)->void:
	var s:Dictionary=g.s
	var pages:=binding(root)
	var l:=pages[1]
	var r:=pages[2]
	var primary:bool=s.page=="book"
	a.fit(l,Rect2(65,29,650,112),"零四号的手账",57,Ink.RED,true)
	a.stamp(l,Rect2(613,60,168,76),"04 号",6.)
	for y:int in [151,158]:a.divider(l,58,y,723,Ink.RED)
	a.fit(l,Rect2(63,177,707,76),g.Diary.HOUSE,32,Ink.PEN)
	var insert:=a.sheet(l,Rect2(71,288,684,277),-1.34,Color("fae9b8"),false)
	for y:int in [104,150,196,242]:a.divider(insert,41,y,601,Color("4568694f"))
	a.tape(insert,Vector2(331,2),171,3.,43.)
	var copy:=g.Diary.notes(g) as String
	if copy:a.paragraph(insert,Rect2(40,52,601,198),copy,37,Ink.PEN,true)
	a.divider(l,61,601,711,Color("6d493883"),true)
	a.fit(l,Rect2(72,615,697,61),"押金  ¥%.2f　　　余额  ¥%.2f"%[s.deposit*.01,s.balance*.01],34,Ink.BLUE)
	for j:int in 4:
		var item:String=s.slots[j]
		var icon:=p.layer(l,Rect2(69+170*j,694,158,110))
		var mid:=Vector2(73,35)
		icon.draw.connect(func()->void:
			if item:Art.new(icon).draw(item,mid,69.,-.09)
			else:icon.draw_line(mid+Vector2(-14,0),mid+Vector2(14,0),Color("71432e7c"),4.))
		var name:String=s.item_names.get(item,"空")
		if item=="tool":name+=" %d次"%s.f.get("tool_uses",0)
		elif s.items.get(item,0)>1:name+=" ×"+str(s.items[item])
		a.fit(icon,Rect2(-9,66,168,45),name,30,Ink.JADE if s.selected==j else Ink.INK,false,1)
	a.fit(r,Rect2(75,24,463,95),"随身记录" if primary else s.title,50,Ink.BLUE,true)
	if primary:a.fit(r,Rect2(525,34,254,81),"第%s夜   %s"%["一二三四五六七"[s.night-1],s.clock],30,Ink.RED,true,2)
	a.divider(r,72,128,709,Ink.BLUE)
	var row_idx:=0
	for row:Array in s.list:
		match row[0]:
			"close","book":
				a.option(r,Rect2(438,688,343,104),row,"tag",Ink.JADE,36,"back")
			_:
				if row[0].ends_with(":-1"):
					a.option(r,Rect2(72,688,348,104),row,"index",Ink.BLUE,34)
				else:
					var step:=123. if primary else 89.
					var rect:=Rect2(70,160.+row_idx*step if primary else 140.+row_idx*step,711,step-6.)
					var tab:=PaperHit.new()
					tab.px=43 if primary else 36
					tab.mount(r,rect,row,"tab",Ink.JADE if row[0]=="journal" else Ink.BLUE)
					row_idx+=1
	if not primary and not row_idx:
		for y:int in range(225,620,81):a.divider(r,76,y,693,Color("44686c43"))
		a.paragraph(r,Rect2(84,335,673,177),s.body,38,Ink.PEN,true,1)
	if not primary:a.button(r,Rect2(568,32,216,84),"dismiss","合上手账","index",Ink.BLUE,30)
	if animate:Ink.slide(r,Vector2(25,0),.145)

func _letter(root:Control,s:Dictionary)->void:
	var desk:=_spread(root,1416,855,-.83)
	var envelope:=a.sheet(desk,Rect2(8,12,1398,814),3.8,Color("ae7950"),false)
	a.divider(envelope,24,28,1350,Color("693919a8"),true)
	var sheet:=a.sheet(desk,Rect2(24,11,1368,819),.36,Color("f4e4c1"),false)
	a.tape(sheet,Vector2(133,31),228,-24.,58.)
	a.tape(sheet,Vector2(1283,52),164,33.,48.)
	for y:int in [216,507]:
		p.wash(sheet,Rect2(8,y-17,1352,42),[Color("66381300"),Color("79492534"),Color("ffffef75"),Color("fff3db00")],[.0,.38,.45,1.],true)
	a.fit(sheet,Rect2(104,49,943,64),s.label,34,Ink.PEN,true)
	a.fit(sheet,Rect2(97,104,901,95),s.title,56,Ink.RED,true)
	a.stamp(sheet,Rect2(1024,90,209,78),"404 室",7.,Color("a645379e"))
	a.paragraph(sheet,Rect2(100,242,1163,250),s.body,44,Ink.INK,true)
	var choices:Array=[]
	for row:Array in s.list:
		if row[0]=="close":a.option(sheet,Rect2(443,668,483,108),row,"tag",Ink.JADE,39,"back")
		else:choices.append(row)
	var step:=1206./maxi(1,choices.size())
	for i:int in choices.size():
		a.option(sheet,Rect2(91+i*step,536,step-22,115),choices[i],"strip",Ink.BLUE,40)
	Ink.slide(desk,Vector2(-16,34),.2)

func _board(root:Control,g)->void:
	var s:Dictionary=g.s
	var honors:bool=s.page=="awards"
	var stage:=_spread(root,1824,958)
	var panel:=Rect2(Vector2.ZERO,stage.size)
	p.shadow(stage,panel,Vector2(11,21))
	a.texture(stage,panel,3,Color("6e4123"))
	a.texture(stage,panel.grow(-19),1,Color("344c3f"))
	a.label(stage,Rect2(71,40,904,113),"幸福小区租客红黑榜" if honors else "四栋 404 室退租记录",61,Ink.CREAM,true)
	a.fit(stage,Rect2(989,48,413,93),"成就  %02d / 20    结局  %d / 6"%[g.history.awards.size(),g.history.cases.size()],34,Ink.BRASS,false,2)
	a.option(stage,Rect2(1473,45,286,101),s.list.back(),"metal",Ink.JADE,38,"back")
	var list:=a.sheet(stage,Rect2(79,189,854,678),-.58)
	a.tape(list,Vector2(369,5),216,-4.,42.)
	var selected:=""
	var known:=false
	var detail:=""
	for i:int in s.list.size()-1:
		var row:Array=s.list[i]
		if row[0].ends_with(":-1"):
			a.option(stage,Rect2(1118,764,521,108),row,"tag",Ink.JADE,37)
			continue
		var label:String=row[1].substr(3).trim_prefix("◆ ")
		var btn:=a.option(list,Rect2(45,30+103*i,765,101),[row[0],label,"",row[3]],"list",Ink.JADE if row[3] else Color("745d43"),38,row[1].left(2))
		btn.marked=row[3]
		if row[3] and not known:
			known=true
			selected=label
			detail=g.medals[int(row[0].get_slice(":",3))].desc if honors else "选择左侧记录，重看这份租约的结局。"
	var flag:=p.layer(stage,Rect2(982,164,759,606))
	Pennants.new(p)._fabric(flag,known)
	a.fit(flag,Rect2(62,49,636,110),selected if known else ("待盖章" if honors else "尚未退租"),48,Ink.CREAM,true,1)
	a.paragraph(flag,Rect2(91,207,574,192),detail if known else ("入住七夜，留下你的记录。" if honors else "收好押金联。等到周日早上七点，再来看看。"),35,Ink.CREAM,false,1)
	a.stamp(flag,Rect2(269,404,226,76),"已登记" if known else "未归档",-4.,Color("f0c16c") if known else Color("a8ae94"))
	Ink.slide(flag,Vector2(0,-18),.18)

func _violations(root:Control,s:Dictionary)->void:
	var paper:=a.card(root,Rect2((root.size-Vector2(1396,850))*.5,Vector2(1396,850)),-.8)
	a.label(paper,Rect2(89,53,827,115),s.title,63,Ink.RED,true)
	a.stamp(paper,Rect2(961,70,300,93),"押金扣除",4.)
	a.divider(paper,84,182,1175,Ink.RED)
	if not s.body:a.paragraph(paper,Rect2(115,319,1122,145),"暂无违约记录。",47,Ink.PEN,true,1)
	else:
		var entries:PackedStringArray=s.body.split("\n")
		for i:int in entries.size():
			var x:=88.+602.*(i%2)
			var y:=209.+72.*floorf(i/2.)
			a.fit(paper,Rect2(x,y,553,69),entries[i],33,Ink.INK)
			a.divider(paper,x,y+69.,558.,Color("7350397b"),true)
	a.label(paper,Rect2(97,670,291,91),s.label,34,Ink.PEN,true)
	for i:int in s.list.size():
		a.option(paper,Rect2(856-423*(s.list.size()-i-1),668,403,104),s.list[i],"tag",Ink.JADE,36)

func _original(root:Control,s:Dictionary)->void:
	var journal:bool=s.label.contains("黄历") or s.label.contains("铅笔")
	var long_form:bool=s.body.length()>107
	var wide:=1646. if long_form else 1275.
	var page:=_spread(root,wide,868,-.47 if journal else .42)
	var paper:=a.card(page,Rect2(Vector2.ZERO,page.size),.0)
	var width:=wide-190.
	a.fit(paper,Rect2(77,46,width-338,70),s.label,31,Ink.PEN,true)
	var accent:=Ink.BLUE if journal else Ink.RED
	a.fit(paper,Rect2(74,112,width-302,101),s.title,54,accent,true)
	var tag:="铅笔原稿" if journal else ("交接原件" if s.title.contains("交接联") else "租客自留")
	a.stamp(paper,Rect2(width-222.,94.,289.,89.),tag,6.,accent)
	for y:int in [222,230]:a.divider(paper,75,y,width,accent)
	var text:=a.paragraph(paper,Rect2(79,261,width-7.,415.),s.body,39 if long_form else 45,Ink.PEN if journal else Ink.INK,journal)
	text.name="OriginalText"
	a.divider(paper,74,676,width,Color("6e422c70"),true)
	var top_row:Array=s.list[0]
	if top_row[0]!="close":
		a.option(paper,Rect2(80,697,416,103),top_row,"index",Ink.BLUE,35,"back")
		a.button(paper,Rect2(width-348,697,417,103),"return" if s.mode=="menu" else "dismiss","收好","tag",Ink.JADE,37)
	else:
		a.fit(paper,Rect2(81,701,width-501,96),"幸福小区   /   四栋 404",32,Ink.PEN,true)
		a.option(paper,Rect2(width-348,697,417,103),top_row,"tag",Ink.JADE,38,"back")
	Ink.slide(page,Vector2(0,27),.17)

func _new_lease(root:Control,s:Dictionary)->void:
	var leaf:=a.sheet(root,Rect2((root.size-Vector2(956,567))*.5,Vector2(956,567)),-1.21)
	a.tape(leaf,Vector2(455,5),252,5.)
	a.label(leaf,Rect2(76,56,817,124),s.title,63,Ink.RED,true)
	a.divider(leaf,79,189,798,Ink.RED)
	a.paragraph(leaf,Rect2(76,221,789,143),s.body,38)
	for i:int in s.list.size():a.option(leaf,Rect2(71+i*420,395,396,110),s.list[i],"tag",Ink.RED if not i else Ink.JADE,36)
