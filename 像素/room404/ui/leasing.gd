extends RefCounted

const Print := preload("res://room404/ui/print_shop.gd")
var p: Print


func _init(printer: Print) -> void:
	p = printer


func cover(owner: Control, unlocked: int, allow_quit: bool) -> void:
	var w := owner.size.x
	var h := owner.size.y
	p.wash(owner,Rect2(0,0,w,h),[Color("100f0af8"),Color("181209df"),Color("170d0599"),Color("10080500")],[0,.22,.34,.57])
	p.wash(owner,Rect2(0,0,w,h),[Color("120b07a3"),Color("160d0000"),Color("160d0000"),Color("160d10b0")],[0,.17,.69,1],true)
	var sheet := p.layer(owner,Rect2(w*.052,(h-960)*.5,690,960))
	var heading := p.layer(sheet,Rect2(-7,0,672,466),-3.0)
	p.text(heading,Rect2(5,6,583,60),"幸 福 小 区    /    4 栋    ·    404 室",31,Color("ffe6ae"))
	p.flat(heading,Rect2(5,70,590,3),Color("ffe4a78b"))
	p.flat(heading,Rect2(5,76,590,1),Color("ffe4a765"))
	_title(heading,Rect2(0,111,170,152),"月租",79,p.GOLD,Color("724118"))
	_title(heading,Rect2(175,51,334,235),"300",175,p.GOLD,Color("914422"))
	_title(heading,Rect2(501,108,120,154),"元",85,p.GOLD,Color("724118"))
	var red := p.layer(heading,Rect2(-4,271,204,107),-3)
	p.stock(red,Rect2(-2,8,202,107),Color("602215"))
	p.stock(red,Rect2(-2,0,202,107),Color("bc3022"))
	_title(red,Rect2(8,-17,192,130),"凶宅",88,p.MILK,Color("772018"))
	_title(heading,Rect2(209,247,435,146),"合租守则",99,p.MILK,Color("69422c"))
	p.text(sheet,Rect2(4,397,675,65),"住满七晚退押金，另奖 1,000 元。",35,p.MILK,2)
	p.text(sheet,Rect2(4,463,700,45),"查异常，守规矩，选对出口。记得交好三位室友。",27,Color("e8d4ae"))
	p.button(sheet,Rect2(0,537,506,117),"start","办理入住",p.GREEN,46,"start",true).grab_focus()
	p.button(sheet,Rect2(0,680,506,107),"album","违约图鉴    %d / 17" % unlocked,p.DARK,36,"album",true)
	p.button(sheet,Rect2(0,811,506,107),"settings","系统设置",p.DARK,36,"gear",true)
	if allow_quit:
		p.button(owner,Rect2(w-224,h-127,184,101),"quit","退出",Color("362d22"),30)


func _title(owner: Control, rect: Rect2, content: String, px: int, color: Color, shadow: Color) -> void:
	for offset in [Vector2(7,12),Vector2(4,7),Vector2(2,3),Vector2.ZERO]:
		p.text(owner, Rect2(rect.position+offset,rect.size),content,px,
			color if offset.is_zero_approx() else (Color("0f0805da") if offset.y==12 else shadow),2)


func pause(owner: Control) -> void:
	var page := p.clipboard(owner, Rect2((owner.size-Vector2(670,665))*.5,Vector2(670,665)),-1.0)
	p.centered(page,Rect2(0,61,670,86),"试睡暂停",55,p.OXIDE,2)
	p.flat(page,Rect2(60,169,550,4),p.OXIDE)
	p.centered(page,Rect2(60,183,550,61),"门已反锁，计时停止。",30,p.INK)
	p.button(page,Rect2(76,275,518,105),"back","继续试睡",p.GREEN,37,"",true).grab_focus()
	p.button(page,Rect2(76,393,518,105),"settings","系统设置",p.DARK,37,"",true)
	p.button(page,Rect2(76,511,518,105),"menu","返回主菜单",Color("804332"),37,"",true)


func settings(owner: Control, values: Dictionary, on_setting: Callable) -> void:
	var page := p.clipboard(owner,Rect2((owner.size-Vector2(953,808))*.5,Vector2(953,808)),-.6)
	p.text(page,Rect2(63,50,830,99),"404 室    /    系统设置",54,p.OXIDE,2)
	p.flat(page,Rect2(62,154,829,5),p.OXIDE)
	var controls := p.button(page,Rect2(66,193,393,108),"toggle_mobile","操作    %s" % ("触控" if values.mobile else "键鼠"),p.DARK,34)
	var quality := p.button(page,Rect2(495,193,393,108),"toggle_low","画质    %s" % ("流畅" if values.low else "精细"),p.DARK,34)
	place_slider(page,0,"music","音乐音量",values.music,on_setting)
	place_slider(page,1,"sound","音效音量",values.sound,on_setting)
	place_slider(page,2,"sensitivity","转向灵敏度",values.sensitivity,on_setting)
	p.button(page,Rect2(290,656,372,110),"back","保存并返回",p.GREEN,36,"",true).grab_focus()
	controls.focus_neighbor_right = controls.get_path_to(quality)


func place_slider(owner: Control, row: int, id: String, description: String, value: float, changed: Callable) -> void:
	var top := 319 + 105*row
	p.text(owner,Rect2(69,top,199,97),description,32)
	var level := p.text(owner,Rect2(765,top,120,97),"",33,p.GREEN,1,HORIZONTAL_ALIGNMENT_RIGHT)
	var slider := HSlider.new()
	slider.name = id
	slider.accessibility_name = description
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 1
	slider.value = value*100
	slider.position = Vector2(281,top)
	slider.size = Vector2(461,97)
	var trough := StyleBoxFlat.new()
	trough.bg_color = Color("c0a982")
	trough.content_margin_bottom = 9
	trough.content_margin_top = 9
	var fill := trough.duplicate() as StyleBoxFlat
	fill.bg_color = p.GREEN
	slider.add_theme_stylebox_override("slider",trough)
	slider.add_theme_stylebox_override("grabber_area",fill)
	slider.add_theme_stylebox_override("grabber_area_highlight",fill)
	for style in ["grabber","grabber_highlight"]:
		var knob := GradientTexture2D.new()
		knob.width = 38
		knob.height = 52
		knob.gradient = Gradient.new()
		var enamel := p.OXIDE if style=="grabber" else Color("de462b")
		knob.gradient.colors = PackedColorArray([enamel.lightened(.22),enamel,enamel.darkened(.22)])
		knob.fill_to = Vector2.DOWN
		slider.add_theme_icon_override(style,knob)
	slider.value_changed.connect(func(v:float):
		level.text = "%d%%" % roundi(v)
		changed.call(id,v*.01)
	)
	level.text = "%d%%" % slider.value
	owner.add_child(slider)


func calendar(owner: Control, night: int, data: Dictionary, flipped: bool) -> void:
	var page := p.layer(owner,Rect2((owner.size-Vector2(810,828))*.5,Vector2(810,828)),-1.3 if flipped else .9)
	var rect := Rect2(0,0,810,828)
	p.shadow(page,rect.grow(11))
	p.stock(page,rect.grow(11),Color("673b27"))
	p.stock(page,rect.grow(5),Color("cbac73"))
	p.stock(page,rect,p.PAPER,true)
	p.stock(page,Rect2(0,0,810,122),p.BLUE if flipped else p.OXIDE)
	p.centered(page,Rect2(50,9,710,104),"室 友 留 言 簿" if flipped else "幸 福 小 区 老 黄 历",46,p.MILK)
	for x in [80,718]:
		p.flat(page,Rect2(x-5,12,38,41),Color("261b13"))
		p.flat(page,Rect2(x,-29,25,73),Color("9d8564"))
		p.flat(page,Rect2(x+4,-27,12,70),Color("eadcb1"))
	if flipped:
		p.text(page,Rect2(66,174,668,65),"第 %d 晚    ·    写给新租客" % night,36,p.BLUE,2)
		for y in range(246,643,65):
			p.flat(page,Rect2(62,y,686,2),Color("34607955"))
		var note := p.text(page,Rect2(67,254,682,375),data.note,38,p.BLUE,1,HORIZONTAL_ALIGNMENT_LEFT,true)
		note.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		note.add_theme_constant_override("line_spacing",65-p.bold.get_height(38))
		p.imprint(page,Rect2(460,531,282,79),"穷鬼互助会",p.OXIDE,-9,40)
	else:
		p.centered(page,Rect2(100,123,610,234),"0%d" % night,160,p.OXIDE,2)
		p.centered(page,Rect2(90,354,630,65),"试 睡 第 %d 晚" % night,37)
		for i in 2:
			var y := 449+i*97
			var c := p.OXIDE if i==0 else p.BLUE
			p.flat(page,Rect2(153,y,76,76),c)
			p.centered(page,Rect2(153,y,76,76),"宜" if i==0 else "忌",41,p.MILK)
			p.text(page,Rect2(259,y,505,76),data.good if i==0 else data.bad,41,c)
	p.button(page,Rect2(63,668,332,105),"flip","看正面" if flipped else "翻看留言",p.GREEN).grab_focus()
	p.button(page,Rect2(419,668,329,105),"back","放回桌上",p.DARK)
