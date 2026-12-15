extends RefCounted
## Street rental notice and enamel key tag. The room remains live behind the placard.
const Ink=preload("res://scripts/ui/ink.gd")
const Print=preload("res://room404/ui/print_shop.gd")
const RUST=Color("a32115")
const BLACK=Color("271f1a")
const PAPER=Color("f5e3bb")
var a:Ink
var p:Print

func _init(printer:Print)->void:
	p=printer
	a=Ink.new(printer)

func cover(root:Control,s:Dictionary,animate:bool)->void:
	var w:=root.size.x
	var h:=root.size.y
	var carbon:bool=s.get("story",false)
	var area:=Rect2(Vector2.ZERO,root.size)
	a.texture(root,area,4,Color("080907b3"))
	p.wash(root,area,[Color("0b1716d4"),Color("111c1b52"),Color("17161703")],[0.,.37,.72])
	var rack:=p.layer(root,Rect2(0,0,790,h))
	a.texture(rack,Rect2(-88,-42,837,h+84),1,Color("33453a"))
	p.wash(rack,Rect2(678,0,124,h),[Color("070f0b00"),Color("120e0b95"),Color("07090700")],[0.,.56,1.])
	for x:int in [29,718]:
		p.flat(rack,Rect2(x,-40,9,h+80),Color("18211d"))
		p.flat(rack,Rect2(x-4,-40,4,h+80),Color("536157"))
	# Two clipped pieces of type form the title. The asking price belongs to the listing below.
	var game_title:String=ProjectSettings.get_setting("application/config/name")
	var group:=p.layer(root,Rect2(0,(h-1080.)*.5,802,1080))
	var page:=a.sheet(group,Rect2(81,79,630,562),-2.1,PAPER)
	a.tape(page,Vector2(306,4),264,5.,64.)
	a.tape(page,Vector2(604,515),191,-49.,53.)
	a.pins(page,53.,39.)
	a.pins(page,581.,40.,Color("456051"))
	a.label(page,Rect2(64,32,504,73),"幸 福 小 区   ·   四 栋 404 室",33,BLACK,true,1)
	for j:int in [99,107]:p.flat(page,Rect2(40,j,550,3 if j==107 else 6),RUST)
	var torn:=p.layer(page,Rect2(42,151,260,158),-4.2)
	p.shadow(torn,Rect2(0,0,260,158),Vector2(1,5))
	a.texture(torn,Rect2(0,0,260,158),5,RUST)
	a.fit(torn,Rect2(9,-22,242,191),game_title.left(2),115,Color("ffe9bc"),true,1)
	var title:=a.fit(page,Rect2(318,120,278,205),game_title.substr(2),130,BLACK,true,1)
	title.add_theme_constant_override("outline_size",3)
	title.add_theme_color_override("font_outline_color",BLACK)
	p.flat(page,Rect2(41,347,548,3),RUST)
	a.fit(page,Rect2(59,356,147,100),"租 金",43,BLACK,true,1)
	var price:=a.fit(page,Rect2(204,339,213,126),"300",91,RUST,true,1)
	price.add_theme_constant_override("outline_size",2)
	price.add_theme_color_override("font_outline_color",RUST)
	a.fit(page,Rect2(417,356,141,100),"元 / 月",39,BLACK,true,1)
	a.divider(page,43,469,540,Color("8c5b4280"),true)
	var terms:="押三个月   ·   试住七晚   ·   周日退押" if carbon else "免首月房租   ·   倒贴 1,000 元看房补贴"
	a.fit(page,Rect2(33,473,560,78),terms,32,BLACK,false,1)
	var key:=p.layer(group,Rect2(111,672,612,137),-1.2)
	var primary:="start"
	var offer:="继续第七晚" if s.checkpoint else "签约入住"
	if carbon:
		primary="continue_run" if s.checkpoint else "new"
		if s.checkpoint:offer="继续第%s夜"%"一二三四五六七"[s.checkpoint.night-1]
	var start:=a.button(key,Rect2(43,1,525,132),primary,offer,"tag",Color("21634b"),54)
	_keyring(key)
	var file:=a.button(group,Rect2(75,842,315,105),"gallery" if carbon else "album","违约档案","strip",Ink.RED,36,"file")
	a.button(group,Rect2(407,842,319,105),"medals" if carbon else "honors","租客红黑榜","strip",Ink.BLUE,34,"badge")
	if carbon and s.checkpoint:
		a.button(group,Rect2(77,959,314,94),"new","重新签约","plain",Color("e3cd9d"),31)
		a.button(group,Rect2(409,959,315,94),"controls","入住前须知","plain",Color("e3cd9d"),31)
	else:
		a.button(group,Rect2(108,959,512,94),"restart" if s.checkpoint else "controls","重新签一份合同" if s.checkpoint else "入住前须知","plain",Color("e3cd9d"),31)
	var row:=p.layer(root,Rect2(w-593,45,552,104))
	a.button(row,Rect2(0,0,312,98),"prologue" if carbon else "replay","交房录像","metal",Color("293c35"),33,"film")
	a.button(row,Rect2(327,0,221,98),"options" if carbon else "settings","设置","metal",Color("293831"),33,"gear")
	var plate:=p.layer(root,Rect2(w-515,h-121,458,78),-1.)
	a.texture(plate,Rect2(0,0,458,78),1,Color("574231"))
	p.flat(plate,Rect2(9,10,442,2),Color("b79b68"))
	p.flat(plate,Rect2(9,66,442,2),Color("b79b68"))
	if carbon:
		a.button(plate,Rect2(12,-7,433,91),"classic","翻阅旧版租约","plain",Color("e0c186"),30)
		if not OS.has_feature("web"):
			a.button(root,Rect2(w-750,h-121,201,82),"quit","离开","plain",Color("d2bc95"),30)
	else:
		a.button(plate,Rect2(12,-7,433,91),"story_menu","返回　·　蓝色复写纸","plain",Color("e0c186"),30)
		file.accessibility_name="违约档案    %d / 18"%s.unlocked.size()
	file.focus_neighbor_top=file.get_path_to(start)
	if not s.mobile and not carbon:start.grab_focus()
	if animate:
		Ink.slide(group,Vector2(-38,6),.4)
		key.create_tween().tween_property(key,"rotation_degrees",-1.2,.66).from(7.).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Ink.slide(row,Vector2(0,-15),.36)

func _keyring(n:Control)->void:
	var shape:=p.layer(n,Rect2(-61,28,149,160))
	shape.draw.connect(func()->void:
		for i:int in 3:
			var col:Color=[Color("0d0e09ad"),Color("5f4c34"),Color("e4bd7b")][i]
			var q:=Vector2(82,71-3*i)
			var d:=Vector2(-.71,.71)
			var k:=q+d*81.
			shape.draw_line(q,k,col,27.-5*i,true)
			for j:int in [1,2,4]:
				var u:=k-d*j*11.
				shape.draw_line(u,u+d.orthogonal()*18.,col,14.-3*i,true)
			shape.draw_rect(Rect2(q-Vector2(24,19),Vector2(47,43)),col)
			shape.draw_arc(Vector2(105,48-2*i),32,0,TAU,36,col,10.-i*2.,true)
		shape.draw_arc(Vector2(105,41),33,3.3,5.02,17,Color("fff5c9"),3.,true)
		shape.draw_circle(Vector2(87,56),6,Color("674827")))

func pause(root:Control,carbon:bool=false,replay:bool=false)->void:
	var sheet:=a.sheet(root,Rect2((root.size-Vector2(705,783))*.5,Vector2(705,783)),-1.4)
	a.tape(sheet,Vector2(323,4),211,4.,71.)
	a.punch(sheet,Vector2(11.,65.),661.)
	a.label(sheet,Rect2(58,51,588,130),"暂 离 片 刻",72,Ink.RED,true,1)
	a.divider(sheet,69,195,565,Ink.RED)
	a.label(sheet,Rect2(75,200,560,75),"门外的脚步声也停了。",32,Ink.INK,false,1)
	for i:int in 4:
		var cmd:String=["resume","controls","settings","home"][i]
		var label:String=["回到现场","操作说明","设置","返回主菜单"][i]
		if carbon:
			cmd=["pause","restart","options","home"][i]
			label=["回到现场","结束回放" if replay else "重试本夜","声音与操作","返回主菜单"][i]
		var b:=a.button(sheet,Rect2(88,287+116*i,537,104),cmd,label,"tag" if i==0 else "index",Ink.JADE if i!=3 else Ink.RED,38)
		if i==0 and not carbon:b.grab_focus()
	Ink.slide(sheet,Vector2(0.,33.))

func controls(root:Control,mobile:bool,carbon:bool=false)->void:
	var card:=a.sheet(root,Rect2((root.size-Vector2(1480,918))*.5,Vector2(1480,918)),-.43)
	a.tape(card,Vector2(657,5),243,-6)
	a.label(card,Rect2(67,42,1285,107),"入住前须知",64,Ink.RED,true)
	a.stamp(card,Rect2(1082,55,301,93),"租客自留",5)
	p.flat(card,Rect2(62,161,1354,6),Ink.RED)
	var controls_list:Array=[
		["左侧拖动","键盘  W A S D","走动"],["右侧拖动","移动鼠标","环顾四周"],["交互","E","拿起东西、开抽屉、检查门链"],
		["点底下的格子","1 至 4  或滚轮","切换手里的东西"],["使用","鼠标左键","使用手里的东西，倒水和拖地要按住"],
		["手账 / 杂活单","Tab  /  R","读租约、核对杂活"],["跳 / 暂停","空格 / Esc","跳跃、暂停或返回"],
		["盘问 / 回应","Q  /  1 至 3","切换盘问与回应，按顺序选择一行"],
		["监控 / 回听","F  /  V","看楼道监控，重听当前口供"]]
	if carbon:
		controls_list[5]=["手账","Tab","翻看收据、谈话和读过的纸背"]
		controls_list[7]=["再点一次确认","方向键  /  回车","选择回应。先看清门外的人，再开口"]
	for j:int in controls_list.size():
		var y:=176.+j*65.
		a.fit(card,Rect2(91,y,372,63),controls_list[j][0 if mobile else 1],38,Ink.BLUE,true)
		a.fit(card,Rect2(519,y,847,63),controls_list[j][2],36,BLACK)
		a.divider(card,82,y+63,1312)
	a.button(card,Rect2(474,776,536,111),"return" if carbon else "back","收好这张纸","tag",Ink.JADE,39,"back")
	Ink.slide(card,Vector2(0,24))

func settings(root:Control,o:Dictionary,changed:Callable,carbon:bool=false)->void:
	var body:=p.layer(root,Rect2((root.size-Vector2(1220,858))*.5,Vector2(1220,858)),-.35)
	var r:=Rect2(Vector2.ZERO,body.size)
	p.shadow(body,r.grow(12))
	a.texture(body,r.grow(16),3,Color("6f4128"))
	a.texture(body,r,1,Color("344c42"))
	a.fit(body,Rect2(73,34,790,96),"404 室    /    设备调节",53,Ink.CREAM,true)
	for x:float in [26.,1194.]:
		for y:float in [28.,835.]:a.pins(body,x,y,Color("856b46"))
	p.flat(body,Rect2(64,148,1092,3),Color("d8ba8099"))
	a.button(body,Rect2(71,179,522,106),"touch" if carbon else "toggle_mobile","操作     "+("触屏" if o.mobile else "键鼠"),"index",Ink.BLUE,39)
	a.button(body,Rect2(626,179,518,106),"low" if carbon else "toggle_low","画质     "+("流畅" if o.low else "精细"),"index",Ink.BLUE,39)
	var titles:=["背景音乐","环境音效","人物对白","视角灵敏度"]
	for j:int in 4:
		var y:=302.+j*102
		var key:String=["music","sound","voice","sensitivity"][j]
		a.label(body,Rect2(84,y,304,96),titles[j],36,Ink.CREAM)
		if carbon:
			a.button(body,Rect2(270,y,84,94),"less_"+key,"－","plain",Ink.CREAM,39)
			a.button(body,Rect2(939,y,84,94),"more_"+key,"＋","plain",Ink.CREAM,39)
		var slider:=HSlider.new()
		slider.name=key
		slider.accessibility_name=titles[j]
		slider.position=Vector2(365 if carbon else 346,y)
		slider.size=Vector2(570 if carbon else 626,96)
		slider.min_value=0.
		slider.max_value=100.
		slider.step=1.
		slider.value=o[key]*100.
		var value:=a.label(body,Rect2(1022 if carbon else 989,y,124 if carbon else 141,96),"%d%%"%roundi(slider.value),37,Ink.BRASS,false,2)
		var rail:=StyleBoxFlat.new()
		rail.bg_color=Color("17211e")
		rail.content_margin_top=7
		rail.content_margin_bottom=7
		var fill:=rail.duplicate() as StyleBoxFlat
		fill.bg_color=Color("ceaa6b")
		slider.add_theme_stylebox_override("slider",rail)
		slider.add_theme_stylebox_override("grabber_area",fill)
		slider.add_theme_stylebox_override("grabber_area_highlight",fill)
		for state:String in ["grabber","grabber_highlight"]:
			var cap:=GradientTexture2D.new()
			cap.width=42
			cap.height=51
			cap.gradient=Gradient.new()
			var accent:=Color("c3482c") if state=="grabber" else Color("f56d40")
			cap.gradient.colors=PackedColorArray([Color("4c3220"),accent,Color("f8d8a3"),accent,Color("5f2719")])
			cap.gradient.offsets=PackedFloat32Array([0,.13,.39,.54,1.])
			slider.add_theme_icon_override(state,cap)
		body.add_child(slider)
		slider.value_changed.connect(func(v:float)->void:
			value.text="%d%%"%roundi(v)
			if changed.is_valid():changed.call(key,v/100.))
	if carbon:
		a.button(body,Rect2(84,724,518,106),"controls","操作说明","index",Ink.BLUE,35,"file")
	else:
		a.button(body,Rect2(84,724,518,106),"toggle_quick","盘问    "+("只听回答" if o.get("quick",false) else "完整对话"),"index",Ink.BLUE,35)
	a.button(body,Rect2(626,724,518,106),"return" if carbon else "back","保存并返回","tag",Ink.JADE,37,"back")
	Ink.slide(body,Vector2(0,31))
