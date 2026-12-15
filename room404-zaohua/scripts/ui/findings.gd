extends RefCounted
## Paper, wooden drawer and loose objects. These panels report what the player has actually handled.
const Ink:=preload("res://scripts/ui/ink.gd")
const Print:=preload("res://room404/ui/print_shop.gd")
const Pocket:=preload("res://scripts/ui/pocket_art.gd")
const Belt:=preload("res://scripts/lease/inventory.gd")
const NAMES:={"bin":"塑料垃圾桶","desk":"书桌寄存处","cabinet":"电视柜","altar_drawer":"供桌抽屉","coat":"风衣口袋","pillow":"枕头底下"}
const TABS:={"bin":"废纸卷在袋底，上面还有两个烟头。","desk":"手上拿不下的东西，都在这儿。","cabinet":"上层抽屉有干面和修电器的工具。","altar_drawer":"红香捆成一束。旁边还压着一根白的。","coat":"衣兜里缝了个夹层，线头开了。","pillow":"一张画在信封背面的楼层草图。"}
var a:Ink
var p:Print

func _init(printer:Print)->void:
	p=printer
	a=Ink.new(p)

func _wood(root:Control,caption:String)->Control:
	var stage:=p.layer(root,Rect2((root.size-Vector2(1570,876))*.5,Vector2(1570,876)))
	var r:=Rect2(0,0,1570,874)
	p.shadow(stage,r)
	a.texture(stage,r,3,Color("5b3425"))
	a.texture(stage,r.grow(-6),3,Color("b17b51"))
	a.texture(stage,r.grow(-31),3,Color("532f21"))
	a.texture(stage,r.grow(-51),3,Color("754b32"))
	for i:int in range(1,5):
		p.flat(stage,Rect2(56+i*288,52,4,763),Color("3c241847"))
	var title:=a.sheet(stage,Rect2(123,31,617,126),-1.7)
	a.tape(title,Vector2(330,0),161,-3.,41.)
	a.fit(title,Rect2(29,4,556,112),caption,56,Ink.INK,true,1)
	return stage

func drawer(root:Control,s:Dictionary)->void:
	var stage:=_wood(root,NAMES[s.drawer])
	var summary:String=TABS[s.drawer]
	var list:Array=Belt.contents(s)
	if not list and s.drawer=="coat":summary="只摸到几块洗衣粉结成的小疙瘩。"
	if not list and s.drawer=="bin" and "bin" in s.jobs:summary="袋底的纸都翻过了。"
	if s.plate_time>0 and s.drawer=="bin":summary="催缴存根上画了五根手指和一个双数。"
	if s.plate_time>0 and s.drawer=="altar_drawer":summary="关老爷的工资条上写着，断香二十五秒，红字不可信。"
	a.fit(stage,Rect2(126,165,1283,81),summary,35,Ink.CREAM,false,1)
	if s.drawer=="pillow":
		var paper:=a.sheet(stage,Rect2(296,263,974,361),-2.)
		a.fit(paper,Rect2(76,36,814,101),"四栋屋顶平面图    增建 504",49,Ink.BLUE,true,1)
		a.divider(paper,79,143,811,Ink.BLUE,true)
		a.label(paper,Rect2(78,165,815,133),"水箱旁的房间住着陈大爷。\n奇怪，租赁合同里怎么没这一层？",37,Ink.PEN,true,1,true)
	elif s.drawer=="desk":
		if s.night==7:
			a.button(stage,Rect2(929,44,504,109),"supplement","查房补签单","tag",Ink.BLUE,37,"proof")
		if list.is_empty():
			a.label(stage,Rect2(88,292,1390,128),"托盘是空的。",40,Ink.CREAM,true,1)
		for i:int in list.size():
			var item:String=list[i]
			_card(stage,Rect2(103+230*(i%6),251+165*floori(i/6.),208,148),item,"pickup_"+item,Belt.NAMES[item]+" ×"+str(s.items[item]),true)
		for j:int in 3:
			var item:String=s.slots[j+1]
			var b:=a.button(stage,Rect2(104+451*j,602,426,97),"store_"+str(j+1),("放下  "+Belt.NAMES[item]) if item else "空","index",Ink.BLUE,32)
			b.disabled=not item
	else:
		var unit:=363.
		var start:float=785.-.5*unit*list.size()
		for j:int in list.size():
			var item:String=list[j]
			_card(stage,Rect2(start+j*unit+19,249,331,322),item,"pickup_"+item,"拿起"+Belt.NAMES[item])
		if list.is_empty():a.label(stage,Rect2(93,296,1389,130),"没有别的东西了。",39,Ink.CREAM,true,1)
		if s.drawer in ["bin","altar_drawer"]:
			a.button(stage,Rect2(565,597,440,97),"old_bill","读旧缴费单","plain",Ink.CREAM,34,"proof")
	if s.drawer=="bin" and s.bagged:
		a.button(stage,Rect2(247,715,512,107),"bin_out","拎出去倒掉","tag",Ink.JADE,38,"take")
		a.button(stage,Rect2(812,715,512,107),"back","先放回去","tag",Color("5c3626"),37,"back")
	else:
		a.button(stage,Rect2(521,715,526,107),"back","合上","tag",Ink.JADE,37,"back")
	Ink.slide(stage,Vector2(0,-31),.18)

func supplement(root:Control)->void:
	var sheet:=a.sheet(root,Rect2((root.size-Vector2(1120,819))*.5,Vector2(1120,819)),-.6)
	a.punch(sheet,Vector2(12,50),711,52)
	a.label(sheet,Rect2(91,48,810,68),"幸福小区四栋  /  404 室    第七次查房",33,Ink.PEN)
	a.label(sheet,Rect2(88,139,985,109),"无期限续租补充协议",63,Ink.RED,true)
	a.divider(sheet,92,268,929,Ink.RED)
	a.label(sheet,Rect2(94,299,913,209),"本人自愿保留床位。自明日起，按月代收房租、夜间查房、迎接新租客。押金转作履约保证金。",40,Ink.INK,true,0,true)
	a.label(sheet,Rect2(94,499,914,87),"本页经签字生效。终止日期　　年　月　日",33,Ink.PEN)
	a.stamp(sheet,Rect2(754,454,251,94),"房东代章",-12.)
	a.divider(sheet,94,603,922,Color("623f3382"),true)
	a.button(sheet,Rect2(100,643,433,105),"back","放回抽屉","plain",Ink.BLUE,37,"back")
	a.button(sheet,Rect2(567,643,441,105),"sign_extension","签下名字","plain",Ink.BLUE,37,"proof")
	Ink.slide(sheet,Vector2(0,-20))

func _card(parent:Control,r:Rect2,item:String,id:String,tip:String,tiny:bool=false)->void:
	var paper:=a.sheet(parent,r,-1.25 if int(r.position.x)%3 else 1.66,Color("efdeb6"),false)
	var icon:=p.layer(paper,Rect2(Vector2.ZERO,r.size))
	icon.draw.connect(func()->void:
		Pocket.new(icon).draw(item,Vector2(r.size.x*.5,47 if tiny else 113),76. if tiny else 183.,.19))
	var h:=71. if tiny else 99.
	var b:=a.button(paper,Rect2(6,r.size.y-h,r.size.x-12,h),id,tip,"index",Ink.JADE,26 if tiny else 37)
	# The whole card is a touch target. The caption remains a keyboard focus target.
	var top:=a.button(paper,Rect2(0,0,r.size.x,r.size.y-h),id+"_art","","plain")
	if p.chosen.is_valid():
		top.pressed.disconnect(p.chosen.bind(id+"_art"))
		top.pressed.connect(p.chosen.bind(id))
	top.accessibility_name=tip
	top.set_meta("story_id",id)
	top.focus_mode=Control.FOCUS_NONE
	top.mouse_entered.connect(b._enter)
	top.mouse_exited.connect(b._refresh)

func notice(root:Control,s:Dictionary)->void:
	var fake:bool=s.notice.contains("FAKE")
	var board:=p.layer(root,Rect2((root.size-Vector2(1160,865))*.5,Vector2(1160,865)),-.73)
	var under:=a.sheet(board,Rect2(7,9,1131,686),0.,Color("f2edce"))
	var page:Control=under
	if fake: page=a.sheet(board,Rect2(2,16,1126,651),-2.8,Color("a32c1e"),false)
	var col:=Color("ffe49b") if fake else Ink.BLUE
	a.tape(page,Vector2(573,0),257,2.8)
	a.label(page,Rect2(65,56,995,117),"紧 急 更 正" if fake else "幸福小区检修通告",66,col,true,1)
	for y:int in [184,196]: p.flat(page,Rect2(73,y,981,5 if y==184 else 2),col)
	if s.get("story",false):a.paragraph(page,Rect2(86,216,962,232),s.notice_text,41,col,true)
	else:a.label(page,Rect2(86,229,962,225),s.notice_text,47,col,true,0,true)
	a.label(page,Rect2(86,514,605,93),"幸福小区    四栋全体住户",35,col)
	if fake:
		a.stamp(page,Rect2(755,462,304,116),"房东代章",12.,Color("e5905e") if s.circuits.light else Color("fbd58e"))
		if not s.circuits.light and not s.get("story",false):
			var scribble:=a.label(page,Rect2(221,388,522,148),"嘿嘿，又多收一笔。",49,Color("a3ffc8"),true,1)
			scribble.rotation_degrees=-11.
		if s.get("story",false):
			a.button(board,Rect2(37,740,366,106),"peel","沿翘边揭开","tag",Ink.BLUE,37)
			a.button(board,Rect2(412,740,366,106),"keep_notice","抄下这张","tag",Ink.BLUE,37)
			a.button(board,Rect2(788,740,335,106),"close","放回去","tag",Ink.JADE,38,"back")
		else:
			a.button(board,Rect2(47,740,519,106),"peel","撕下这张纸","tag",Ink.RED,39)
			a.button(board,Rect2(600,740,518,106),"back","松手","tag",Ink.JADE,38,"back")
	else:
		var seal:=p.layer(page,Rect2(796,411,221,219))
		seal.draw.connect(func()->void:
			for r:int in [102,94]:seal.draw_arc(Vector2(110,107),r,0.,TAU,79,Ink.BLUE,5. if r==102 else 2.,true)
			var star:=PackedVector2Array()
			for i:int in 10:star.append(Vector2(110,76)+Vector2.UP.rotated(PI*i/5.)*(48. if i%2==0 else 21.))
			seal.draw_colored_polygon(star,Ink.BLUE))
		a.label(seal,Rect2(17,110,186,76),"业委会",37,Ink.BLUE,true,1)
		a.button(board,Rect2(299,740,534,106),"close" if s.get("story",false) else "back","记下通知","tag",Ink.JADE,38,"back")
	Ink.slide(page,Vector2(-42,0),.222)

func calendar(root:Control,s:Dictionary)->void:
	var outer:=p.layer(root,Rect2((root.size-Vector2(1290,881))*.5,Vector2(1290,881)))
	var back:=a.sheet(outer,Rect2(6,54,1274,638),-.68)
	var top:=Color("245567") if s.flipped else Ink.RED
	p.flat(back,Rect2(0,0,1274,135),top)
	var title:="玻璃底下的收据" if s.cal_under else ("室友留言簿" if s.flipped else "幸福小区    老黄历")
	a.label(back,Rect2(56,17,1166,97),title,54,Ink.CREAM,true,1)
	for i:int in 7:
		p.flat(back,Rect2(170+154*i,-26,24,66),Color("36241a"))
		p.flat(back,Rect2(174+154*i,-34,17,72),Color("d5bc86"))
	var left:=a.label(back,Rect2(37,185,414,271),str(s.night+14),203,top,true,1)
	left.add_theme_constant_override("outline_size",5)
	left.add_theme_color_override("font_outline_color",top)
	a.label(back,Rect2(37,479,414,96),["","周 一","周 二","周 三","周 四","周 五","周 六","周 日"][s.night] if s.get("story",false) else "乙 酉 年   七 月",39,top,true,1)
	p.flat(back,Rect2(467,184,2,381),Color("7e483a7e"))
	var msg:String=s.calendar
	if s.cal_under:msg="旧收据上是一枚指印。下面拿铅笔写着，表尾双数，五根指头，红白烟。"
	var text:=a.label(back,Rect2(515,153,697,421),msg,39 if s.flipped else 45,Ink.PEN if s.flipped or s.cal_under else Ink.INK,true,0,true)
	text.add_theme_constant_override("line_spacing",8)
	if s.get("story",false):
		a.option(outer,Rect2(169,747,456,111),s.list[0],"tag",Ink.BLUE,38,"back")
		a.button(outer,Rect2(661,747,456,111),"dismiss","放回桌上","tag",Ink.JADE,38)
		Ink.slide(back,Vector2(0,27),.181)
		return
	a.button(outer,Rect2(26,749,397,111),"flip","看正面" if s.flipped else "翻看背面","tag",Ink.JADE,36)
	a.button(outer,Rect2(447,749,397,111),"glass","放好玻璃" if s.cal_under else "掀玻璃板","tag",Ink.BLUE,36)
	a.button(outer,Rect2(866,749,397,111),"back","放回桌上","tag",Color("593425"),36,"back")
	Ink.slide(back,Vector2(0,27),.181)
