extends RefCounted
## The eye occupies the left side. Questions, inventory and the latch are on a paper visitor slip.
const Ink := preload("res://scripts/ui/ink.gd")
const Print := preload("res://room404/ui/print_shop.gd")
const Eye := preload("res://scripts/ui/peephole.gd")
const Action := preload("res://scripts/ui/action_label.gd")
const Lines:=preload("res://room404/audio/lines.gd")
const RUST := Color("ac3925")
const DARK := Color("20352e")
const JADE := Color("28634f")
var a: Ink
var p: Print
var eye: Eye
var clock: Label
var speaker: Label
var reply: Label
var feed: Action
var timer_line: ColorRect
var warning: Label
var tag: Label
var picks: Array[Action]=[]
var give: Action
var voice: Control
var _talk_time: float = 0.
var _left: float = 0.
var _last_question: int = -2
var _last_message: String = ""
var _stamp: Control
var _bonus:Label
var _questions:Label
var _count:=-1
var _life:=0.
var _guest: int = 0
var _mic: Control
var _context:Label
var _audible:=false
var _open:=0.
var _tray: Control
var _tray_key: Array = []

func _init(printer:Print) -> void:
	p=printer
	a=Ink.new(printer)

func build(root:Control,s:Dictionary) -> void:
	var v:Dictionary=s.visitor
	_guest=v.id
	var w:float=root.size.x
	var h:float=root.size.y
	var eye_width:float=clampf(w*.59,1110.,maxf(1110.,h+210.))
	var left:float=(w-812.)*.5+10.
	var page:=p.layer(root,Rect2(Vector2(0,(h-1080.)*.5),Vector2(w,1080)))
	a.texture(root,Rect2(Vector2.ZERO,root.size),1,Color("38463e"))
	root.move_child(page,root.get_child_count()-1)
	# Raised parts of the door and the rivets are visible between the two main objects.
	for x:float in [24.,w-48.]:
		p.flat(page,Rect2(x,-500,19,2100),Color("0d161465"))
		p.flat(page,Rect2(x+1,-500,4,2100),Color("99b19530"))
	eye=Eye.new()
	p.place(eye,page,Rect2(left-eye_width*.5,477-eye_width*.5,eye_width,eye_width))
	eye.setup(v.id,v.fake,s.mobile,v.get("variant",0))
	eye.set_taped(s.get("taped",false))
	eye.attach_zoom(p)
	# Framed LED readout with a small integral fuse.
	var bar:=p.layer(page,Rect2(left-167.,37,334,96))
	_clock_face(bar)
	clock=a.label(bar,Rect2(64,-3,245,90),"",51,Color("ffe6a1"),false,1)
	clock.add_theme_constant_override("outline_size",4)
	clock.add_theme_color_override("font_outline_color",Color("331d13"))
	timer_line=p.flat(bar,Rect2(21,79,292,5),Color("f5b058"))
	_bonus=a.label(bar,Rect2(342,3,142,85),"",47,Color("b1ecac"))
	_bonus.add_theme_constant_override("outline_size",7)
	_bonus.add_theme_color_override("font_outline_color",Color("15251eea"))
	feed=a.button(page,Rect2(53,50,295,96),"monitor","电视 3 台","metal",Color("22423c"),33,"tv")
	warning=a.fit(page,Rect2(53,155,405,72),"",33,Color("FFEEBD"))
	warning.add_theme_constant_override("outline_size",8)
	warning.add_theme_color_override("font_outline_color",Color("171009"))
	var box_w:float=minf(1014.,left*1.84)
	voice=p.layer(page,Rect2(left-box_w*.5,831,box_w,198))
	_bubble(voice,box_w)
	_mic=p.layer(voice,Rect2(35,24,55,43))
	_mic.draw.connect(_waveform)
	speaker=a.label(voice,Rect2(107,4,369,66),v.name,36,Color("91d1af"),true)
	_context=a.label(voice,Rect2(448,4,box_w-481,66),"",29,Color("dac49a"),false,2)
	reply=a.label(voice,Rect2(44,62,box_w-83,128),"",39,Color("fff2cb"),false,0,true)
	reply.add_theme_constant_override("line_spacing",-8)
	var entry:=a.sheet(page,Rect2(w-805.,66,736.,839.),.72,Color("f6e8c8"),true)
	a.tape(entry,Vector2(369,1),245,-4,66)
	a.punch(entry,Vector2(9,42),749,50)
	p.flat(entry,Rect2(43,33,2,779),Color("a3262037"))
	a.label(entry,Rect2(74,41,429,83),"来 访 登 记",59,Ink.RED,true)
	a.label(entry,Rect2(484,57,209,61),"四栋   404 室",29,Ink.RED,false,2)
	p.flat(entry,Rect2(65,137,627,5),Ink.RED)
	p.flat(entry,Rect2(65,149,627,2),Ink.RED)
	_questions=a.label(entry,Rect2(76,161,426,60),"隔 门 问 话",28,Color("755332"))
	var questions:Array=v.get("questions",["外面下雨了吗？","这里是五栋，对吧？","往后退两步给我看看。"])
	for i:int in 3:
		var b:=a.button(entry,Rect2(62,222+111*i,635,106),"ask_"+str(i),str(questions[i]),"ask",Ink.BLUE,36,["check","bait","gesture"][i])
		picks.append(b)
	tag=a.fit(entry,Rect2(74,560,550,58),"门 链 处 置",27,Color("806047"))
	var yes:=a.button(entry,Rect2(62,622,307,113),"accept",v.accept,"metal",JADE,34)
	var no:=a.button(entry,Rect2(385,622,314,113),"reject",v.reject,"metal",Color("884333"),34)
	yes.focus_neighbor_right=yes.get_path_to(no)
	give=a.button(entry,Rect2(66,733,629,96),"give","从门缝递东西","link",Ink.BLUE,34,"take")
	_tray=p.layer(entry,Rect2(62,565,643,261))
	_tray.visible=false
	a.button(page,Rect2(w-806.,948,740,101),"back","离开猫眼","tag",Color("233a30"),38,"back")
	_stamp=a.button(entry,Rect2(492,152,202,68),"listen","回听" if s.mobile else "回听   V","plain",Ink.JADE,31)
	Ink.slide(entry,Vector2(38,17),.2)
	Ink.slide(voice,Vector2(0,24),.28)
	refresh(s,0.)

func _clock_face(n:Control) -> void:
	n.draw.connect(func()->void:
		var rect:=Rect2(Vector2.ZERO,n.size)
		n.draw_rect(rect.grow(6),Color("140c08a8"))
		n.draw_rect(rect,Color("725938"))
		n.draw_rect(rect.grow(-3),Color("b1955a"))
		n.draw_rect(rect.grow(-6),Color("211511"))
		n.draw_rect(rect.grow(-12),Color("170f0d"))
		for j:int in range(17,83,4): n.draw_line(Vector2(15,j),Vector2(319,j),Color("a8432919"),2.)
		n.draw_arc(Vector2(48,41),18,0,TAU,24,Color("ffb067"),4,true)
		n.draw_polyline(PackedVector2Array([Vector2(48,29),Vector2(48,41),Vector2(57,46)]),Color("ffc875"),4,true))

func _bubble(n:Control,w:float) -> void:
	n.draw.connect(func()->void:
		var points:=PackedVector2Array([Vector2(0,22),Vector2(21,0),Vector2(92,0),Vector2(120,-27),Vector2(139,0),Vector2(w-19,0),Vector2(w,19),Vector2(w,179),Vector2(w-19,198),Vector2(21,198),Vector2(0,179),Vector2(0,22)])
		n.draw_colored_polygon(points,Color("0f1c19f3"))
		n.draw_polyline(points,Color("131512a6"),10.,true)
		n.draw_polyline(points,Color("739879"),3.,true)
		n.draw_line(Vector2(36,62),Vector2(w-34,62),Color("8aa68a4c"),2.))

func _waveform() -> void:
	var tint:=Color("a5d8ad")
	if _audible:
		for i:int in 9:
			var amp:float=.6+.4*sin(_talk_time*(12.+float(i%3))+i*4.)
			var height:float=4.+(6.+29*_open)*amp*(.8 if i%2==0 else 1.)
			_mic.draw_rect(Rect2(1.+6*i,15-height*.5,4,height),tint)
	else:
		_mic.draw_polyline(PackedVector2Array([Vector2(8,0),Vector2(47,0),Vector2(47,25),Vector2(28,25),Vector2(18,34),Vector2(18,25),Vector2(8,25),Vector2(8,0)]),tint,3.,true)
		for i:int in 3:
			var rise:=maxf(0.,sin(_talk_time*14.-i*2.)) if _left>.0 else .0
			_mic.draw_rect(Rect2(15+i*10,11-rise*4.,5.,5.),tint)

func _inventory(s:Dictionary) -> void:
	var meter:bool=s.get("reading_meter",false)
	var open:bool=s.get("giving",false) or meter
	var slots:Array=s.get("slots",["tool","","",""])
	if not open and not _tray.visible: return
	var key:Array=[open,meter,slots.duplicate(),s.get("selected",0)]
	if key==_tray_key: return
	_tray_key=key
	_tray.visible=open
	if not open: return
	for child:Node in _tray.get_children():
		child.hide()
		child.queue_free()
	a.texture(_tray,Rect2(-6,-10,656,282),0,Color("efdbb5"))
	if meter:
		a.button(_tray,Rect2(0,15,311,116),"reading_0","报双数","metal",Ink.JADE,35)
		a.button(_tray,Rect2(327,15,311,116),"reading_1","报单数","metal",Ink.BLUE,35)
		a.button(_tray,Rect2(16,142,610,102),"cancel_read","再想想","plain",Ink.RED,32)
		return
	var labels:Dictionary=s.get("item_names",{})
	for j:int in 3:
		var slot:String=slots[j+1]
		var txt:String=labels.get(slot,"空")
		if slot=="tape": txt="糊猫眼"
		var b:=a.button(_tray,Rect2(4+j*213,15,205,116),"present_"+str(j+1),txt,"metal",Ink.JADE,33)
		b.disabled=slot.is_empty() or slot=="tape" and s.get("taped",false)
	a.button(_tray,Rect2(16,142,610,102),"give","把东西收回去","plain",Ink.RED,32)

func refresh(s:Dictionary,dt:float) -> void:
	var v:Dictionary=s.visitor
	if v.is_empty(): return
	_talk_time+=dt
	_left=maxf(0.,_left-dt)
	var enabled:bool=s.circuits.tv
	var taped:bool=s.get("taped",false)
	var channel:bool=enabled and (s.monitor or taped)
	if eye._taped!=taped: eye.set_taped(taped)
	_audible=s.get("door_actor","")==Lines.GUESTS[v.id]
	_open=s.get("lips",0.)
	eye.update_frame(dt,channel,float(s.get("frost",-1.)),_open if _audible else 0.)
	feed.disabled=not enabled or taped
	feed.caption=("监控中" if taped else ("收起监控" if s.monitor else "电视 3 台")) if enabled else "电视没电"
	var time_left:float=maxf(0.,s.visit_time)
	clock.text="%04.1f 秒"%time_left
	var hue:Color=Color("ff6652") if time_left<=5 else Color("ffdb84")
	clock.add_theme_color_override("font_color",hue)
	timer_line.color=hue
	timer_line.size.x=292*clampf(time_left/(12. if s.mobile else 10.),0.,1.)
	var ask_index:int=s.get("last_ask",0 if s.asked else -1)
	var asked:Array=s.get("asked_ids",[0] if s.asked else [])
	for j:int in 3:
		var b:Action=picks[j]
		b.marked=j in asked
		b.active_line=j==ask_index
	_stamp.visible=v.id!=6 or not asked.is_empty()
	if asked.size()!=_count:
		if _count>=0 and _count<asked.size():_life=.99
		_count=asked.size()
		_questions.text="点已问的句子可重读" if _count>0 else ("隔 门 问 话" if s.mobile else "隔 门 问 话     1  /  2  /  3")
	_life=maxf(0.,_life-dt)
	_bonus.visible=_life>0.
	if _bonus.visible:
		_bonus.text="+5 秒" if s.mobile else "+4 秒"
		_bonus.position.y=18.-19.*smoothstep(.27,.99,1.-_life)
		_bonus.modulate.a=smoothstep(0.,.33,_life)
	var message:String=v.answer if s.asked else v.opening
	if message!=_last_message or ask_index!=_last_question:
		_last_message=message
		_last_question=ask_index
		_context.text="我问  "+str(v.questions[ask_index]) if ask_index>=0 and v.has("questions") else ""
		_left=clampf(message.length()*.105,1.,3.5)
		eye.respond(ask_index,_left)
		Ink.caption(reply,message,40)
		Ink.slide(reply,Vector2(0.,9.),.145)
	_mic.queue_redraw()
	_inventory(s)
	warning.text=""
	if s.get("overload",0)>0: warning.text="滋啦……  %3.1f 秒"%s.overload
	elif not s.get("ghosts",{}).is_empty(): warning.text="（背后传来响动）"
