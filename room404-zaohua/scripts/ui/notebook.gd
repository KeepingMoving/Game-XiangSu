extends RefCounted
## Ten facing leaves. Facts never appear on a missing page or before the tenant finds them.
const Print:=preload("res://room404/ui/print_shop.gd")
const Ink:=preload("res://scripts/ui/ink.gd")
const GARBLED:=preload("res://scripts/ui/garbled.gdshader")
const TITLES:=["顶楼住户","水电与住客","供桌保养","电视故障","私人物品","楼道来访","家具查验","物业通知","检修记录","房费底单"]
const NUM:=["壹","贰","叁","肆","伍","陆","柒","捌","玖","拾"]
var a:Ink
var p:Print

func _init(printer:Print)->void:
	p=printer
	a=Ink.new(p)

# Both leases open the same leather cover. Content, evidence and tabs are separate.
func binding(root:Control)->Array[Control]:
	var stage:=p.layer(root,Rect2((root.size-Vector2(1860,1000))*.5,Vector2(1860,1000)))
	var cover:=Rect2(40,56,1780,864)
	p.shadow(stage,cover,Vector2(11,24))
	a.texture(stage,cover,3,Color("68412a"))
	p.flat(stage,cover.grow(-7),Color("36221a"))
	var l:=a.sheet(stage,Rect2(66,65,859,826),-.71,Color("f3dfb7"))
	var r:=a.sheet(stage,Rect2(938,65,852,826),.52,Color("f6e6c1"))
	p.wash(l,Rect2(730,0,129,826),[Color("62341800"),Color("63391645")],[0.,1.])
	p.wash(r,Rect2(0,0,149,826),[Color("64361654"),Color("53290900")],[0.,1.])
	_bind(stage)
	return [stage,l,r]

func compose(root:Control,s:Dictionary,page:int)->void:
	var leaves:=binding(root)
	var stage:=leaves[0]
	var l:=leaves[1]
	var r:=leaves[2]
	a.label(l,Rect2(56,42,683,87),"404 室租赁入住须知",52,Ink.RED,true)
	a.divider(l,54,147,721,Ink.RED)
	a.divider(l,54,154,721,Ink.RED)
	a.label(l,Rect2(63,171,713,109),NUM[page]+"    "+TITLES[page],53,Ink.INK,true)
	var corrupt:bool=s.altar_level==2 and page in s.corrupt_ids
	var found:bool=("T%02d"%(page+1)) in s.truth_ids
	var target:Dictionary=s.truths[page]
	var content:String
	if page<8:
		content=s.rules[page].corrupt if corrupt else s.rules[page].text.substr(2)
	elif page==8: content=s.neighbor_note if s.neighbor_note else "本页供临时检修及代收门房留言使用。"
	else: content="本室每月租金叁佰元整。免首月租金。押金凭据，退租时收回。\n\n另付看房补贴壹仟元整。"
	var para:=a.label(l,Rect2(68,290,687,337),content,41,Ink.RED if corrupt else Ink.INK,false,0,true)
	para.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	para.add_theme_constant_override("line_spacing",8)
	if corrupt:
		var ink:=ShaderMaterial.new()
		ink.shader=GARBLED
		para.material=ink
	if found and page in [0,3,4,7] and not corrupt:
		_strike(l,content)
		a.stamp(l,Rect2(389,552,328,94),"说 谎", -6.,Ink.RED)
	a.divider(l,65,664,694,Color("74462980"),true)
	a.label(l,Rect2(69,689,655,87),"房屋出租人    王秀兰",35,Color("76593c"),true)
	a.stamp(l,Rect2(543,699,180,64),"留  底",6.,Color("a24435c6"))
	# The tenant's carbon copy carries handwriting only on a recovered leaf.
	for i:int in 12:a.divider(r,91,176+i*50,709,Color("6a92714e"))
	p.flat(r,Rect2(112,146,2,588),Color("b55f5b55"))
	a.tape(r,Vector2(364,5),203,-4.,55.)
	a.label(r,Rect2(93,57,445,94),"租 客 手 账",51,Ink.BLUE,true)
	a.label(r,Rect2(578,81,203,56),"%02d   /   10"%[page+1],31,Color("876947"),false,2)
	if found:
		a.label(r,Rect2(135,188,639,105),target.title,56,Ink.PEN,true)
		var words:=a.label(r,Rect2(140,312,613,281),target.note,39,Ink.BLUE,true,0,true)
		words.vertical_alignment=VERTICAL_ALIGNMENT_TOP
		words.add_theme_constant_override("line_spacing",6)
		words.rotation_degrees=-1.27
		a.fit(r,Rect2(138,602,594,70),target.source,29,Color("6e553f"))
	else:
		_dogear(r)
		a.label(r,Rect2(135,378,620,83),"这页被撕走了。",38,Color("89735c"),true,1)
	a.button(r,Rect2(129,688,288,100),"jobs","杂活单","index",Ink.BLUE,34,"book")
	a.button(r,Rect2(436,688,340,100),"honors","租客红黑榜","index",Ink.RED,32,"badge")
	for i:int in 10:
		var active:bool=page==i
		var name_tag:="T%02d"%(i+1)
		var b:=a.button(stage,Rect2(112+142*i,873 if active else 889,131,103),"rule_"+str(i),"%02d"%(i+1),"index",Ink.RED if active else (Ink.JADE if name_tag in s.truth_ids else Color("67523e")),36)
		b.marked=active
		if name_tag in s.truth_ids:
			p.flat(b,Rect2(17,9,97,5),Color("e7cc81") if active else Ink.JADE)
	a.button(stage,Rect2(1551,886,234,102),"back","收起","metal",Ink.JADE,35,"back")
	Ink.slide(r,Vector2(17.,0.),.145)

func _bind(stage:Control)->void:
	var n:=p.layer(stage,Rect2(871,94,126,791))
	n.draw.connect(func()->void:
		for i:int in 10:
			var y:=35.+i*79.
			for x:float in [23.,98.]:
				n.draw_circle(Vector2(x,y+2),13,Color("fff1c1"))
				n.draw_circle(Vector2(x,y-1),11,Color("472917"))
			n.draw_line(Vector2(22,y),Vector2(97,y),Color("20171180"),15.,true)
			n.draw_line(Vector2(22,y-4),Vector2(97,y-4),Color("85795f"),10.,true)
			n.draw_line(Vector2(24,y-5),Vector2(92,y-5),Color("f6ddb1"),3.,true))

func _strike(parent:Control,body:String)->void:
	var mark:=p.layer(parent,Rect2(54,301,704,294))
	mark.draw.connect(func()->void:
		var span:=704.
		var width:=Ink.SANS.get_string_size(body,0,-1,41).x
		var count:=clampi(ceili(width/656.),1,5)
		for k:int in count:
			var y:=23.+k*67.
			var end:=span if k<count-1 else clampf(width-k*656.+57.,78.,704.)
			mark.draw_polyline(PackedVector2Array([Vector2(9,y+4),Vector2(.28*end,y),Vector2(.67*end,y-2),Vector2(end,y-6)]),Color("b8271ad6"),5.,true)
			mark.draw_line(Vector2(18,y+7),Vector2(end*.91,y-8),Color("9a291a8c"),2.,true))

func _dogear(sheet:Control)->void:
	var tear:=p.layer(sheet,Rect2(142,182,570,167),-3.)
	p.shadow(sheet,Rect2(145,184,548,86),Vector2(4,10))
	sheet.move_child(tear,-1)
	tear.draw.connect(func()->void:
		var outline:=PackedVector2Array([Vector2(0,0),Vector2(551,0)])
		for j:int in range(56,-1,-1):
			outline.append(Vector2(j*9.84,86+7.*sin(j*8.)+10.*cos(j*3.14)))
		tear.draw_colored_polygon(outline,Color("f5e9ca"))
		tear.draw_line(Vector2(10,54),Vector2(536,54),Color("7192785e"),2.))
	a.tape(tear,Vector2(264,4),233,11.)

func jobs(root:Control,s:Dictionary)->void:
	var canvas:=p.layer(root,Rect2((root.size-Vector2(1390,843))*.5,Vector2(1390,843)))
	var list:=a.sheet(canvas,Rect2(0,54,789,738),-1.71)
	a.tape(list,Vector2(333,3),229,4.)
	a.punch(list,Vector2(23,57),635)
	a.label(list,Rect2(75,56,576,95),"查 房 备 忘" if s.night==7 else "今 晚 的 杂 活",61,Ink.RED,true)
	a.stamp(list,Rect2(540,64,188,75),"第%d晚"%s.night,7.)
	p.flat(list,Rect2(68,173,653,5),Ink.RED)
	var rows:Array=s.jobs
	if s.night==7:
		a.label(list,Rect2(86,221,645,141),"天快亮了，房东来查房。",43,Ink.INK,true)
	for i:int in rows.size():
		var y:=212.+i*125.
		var key:String=rows[i]
		var done:bool=key in s.done
		var mark:=p.layer(list,Rect2(79,y+15,60,60))
		mark.draw.connect(func()->void:
			mark.draw_rect(Rect2(0,0,55,55),Color("6e5733"),false,3.)
			if done:mark.draw_polyline(PackedVector2Array([Vector2(7,24),Vector2(25,43),Vector2(64,-9)]),Ink.RED,9.,true))
		a.fit(list,Rect2(159,y-4,552,91),s.job_names[key],39,Ink.JADE if done else Ink.INK)
		a.divider(list,81,y+97,636,Color("8056386f"),true)
		if done:
			var strike:=p.layer(list,Rect2(145,y+42,546,5),-1.)
			p.flat(strike,Rect2(0,0,520,4),Color("a73e2f90"))
	if s.night==7:
		a.label(list,Rect2(87,400,609,122),"书桌补签，墙机核验。开门后就不能回头了。",36,Ink.PEN,true,0,true)
	elif s.get("bedside_list",false) and (s.stain or s.bagged):
		a.button(list,Rect2(133,607,523,96),"skip_cleaning","明早再扫，先睡了","index",Ink.BLUE,36)
	else:
		a.label(list,Rect2(87,582,618,108),"临睡前扣上门链，屋里收拾干净。",35,Ink.PEN,true,0,true)
	var note:=a.sheet(canvas,Rect2(821,101,542,524),3.,Color("f8de9d"),false)
	a.pins(note,252,28)
	a.label(note,Rect2(35,50,461,87),"上个租客的便签",45,Ink.BLUE,true)
	a.divider(note,37,146,457)
	var note_text:String=[
		"壶在圆桌。面在电视柜上。\n\n拿着壶对准面桶，慢慢倒。热面端到镜子前。\n\n拖把在铁门旁边。",
		"收音机在床头，别拧错了。\n\n床底要是有动静，先看看墙上的电表。\n\n废纸一定要倒干净。",
		"红香在供桌抽屉。\n\n香炉得有电，关二爷还在为电费闹脾气。\n\n别让镜里的面凉了。",
		"通告别光看头一张。\n\n门旁那部电话有时会响，听筒里说不定是你认识的人。",
		"书桌上可以放东西，腾出手再去忙。\n\n热心人也会听岔了通知。",
		"天快亮了。\n\n我把账藏在老黄历背后。你拿了什么，明早记得带走。",
		"门边电话压着一行小字：住户回拨，分机 401 至 408。\n\n房东的补签单在书桌里。\n也可直接开门查房。"
	][clampi(s.night-1,0,6)]
	var note_label:=a.label(note,Rect2(42,174,461,321),note_text,33,Ink.PEN,true,0,true)
	note_label.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	note_label.add_theme_constant_override("line_spacing",-9)
	a.button(canvas,Rect2(846,662,504,113),"back","揣进兜里","tag",Ink.JADE,40,"back")
	Ink.slide(list,Vector2(0,32))
	Ink.slide(note,Vector2(20,0))
