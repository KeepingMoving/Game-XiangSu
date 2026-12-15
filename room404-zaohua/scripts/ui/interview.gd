extends RefCounted
## Two views on the same live visit. No deadline or identity decision is made here.
const Ink:=preload("res://scripts/ui/ink.gd")
const Print:=preload("res://room404/ui/print_shop.gd")
const Eye:=preload("res://scripts/ui/peephole.gd")
const Choice:=preload("res://scripts/ui/door_choice.gd")
const Type:=preload("res://scripts/ui/camera_type.gd")
const Enamel:=preload("res://scripts/ui/door_surface.gdshader")
const Door:=preload("res://scripts/lease/door_responses.gd")
const Lines:=preload("res://room404/audio/lines.gd")
const TITLES:=[
	[],["核对天气","试探楼栋","观察脚步"],["问清住处","试探楼栋","看清手掌"],
	["核实表尾","试探公章","查看工牌"],["询问随身物","试探住址","看清来意"],
	["聊聊工作","试探楼栋","核对网线"],["核对电闸","试探楼栋","查看袖章"],
	["核对黄历","试探楼栋","查看工具"],["询问押金","试探房东","看清面容"]]
const ECRU:=Color("eddfc8")
const ALERT:=Color("ef624d")
const GOLD:=Color("debe8e")
var p:Print
var eye:Eye
var clock:Label
var speaker:Label
var reply:Label
var feed:Choice
var timer_line:ColorRect
var warning:Label
var picks:Array[Choice]=[]
var give:Choice
var voice:Control
var percent:Label
var _bar:ColorRect
var _bonus:Label
var _count:=-1
var _life:=0.
var _last_message:=""
var _last_row:=-2
var _context:Label
var _closing:Label
var _tray:Control
var _tray_key:Array=[]
var _foot:Control
var _tabs:Control
var _ask:Choice
var _decision:Choice
var _listen:Choice
var _responding:=false
var _blocked:=false
var _cut:ColorRect
var _tick:Control
var _mobile:=false
var _dial:Control
var _rows:Control
var _reply_px:int
var _question_px:int

func _init(printer:Print)->void:
	p=printer

func _label(parent:Control,r:Rect2,value:String,px:int,tone:Color,bold:bool=false,align:int=0)->Label:
	var l:=p.text(parent,r,value,px,tone,0,align)
	l.add_theme_font_override("font",Type.BOLD if bold else Type.SERIF)
	l.add_theme_color_override("font_shadow_color",Color("030605e0"))
	l.add_theme_constant_override("shadow_offset_y",1)
	l.add_theme_constant_override("shadow_outline_size",4)
	return l

func _link(parent:Control,r:Rect2,id:String,word:String,kind:String="utility")->Choice:
	var b:=Choice.new()
	b.setup(id,kind,word,p.chosen,0,_mobile)
	p.place(b,parent,r)
	b.mouse_filter=Control.MOUSE_FILTER_STOP
	return b

func build(root:Control,s:Dictionary)->void:
	var v:Dictionary=s.visitor
	_mobile=s.mobile
	var w:=root.size.x
	var h:=root.size.y
	var ground:=p.flat(root,Rect2(Vector2.ZERO,root.size),Color.WHITE)
	var surface:=ShaderMaterial.new()
	surface.shader=Enamel
	surface.set_shader_parameter("extent",root.size)
	ground.material=surface
	var left:=w*.318
	var right:=w*.637
	var width:=w-right-51.
	var eye_width:=minf(w*.612,1370.)
	var page:=p.layer(root,Rect2(0,(h-1080.)*.5,w,1080))
	eye=Eye.new()
	p.place(eye,page,Rect2(left-eye_width*.5,475.-eye_width*.5,eye_width,eye_width))
	eye.setup(v.id,v.fake,s.mobile,v.get("variant",0))
	eye.set_taped(s.get("taped",false))
	eye.attach_zoom(p)
	# Safe top and foot falls over the eye only. No cards occlude evidence.
	p.wash(page,Rect2(0,-(h-1080.)*.5,w,h),[Color("020303a3"),Color("02030300"),Color("02030300"),Color("050605a9")],[0.,.176,.714,1.],true)
	p.wash(page,Rect2(0,725.,right+9,485.),[Color("03050300"),Color("03050329"),Color("030503df"),Color("03050313")],[0.,.10,.58,1.],true)
	feed=_link(page,Rect2(48,45,183,82),"monitor","监控","monitor")
	warning=_label(page,Rect2(48,134,417,59),"",28,ECRU)
	_build_clock(page,left)
	_build_caption(page,v.name,right-120.)
	var side:=p.layer(page,Rect2(right,0,width,1080))
	_build_vigilance(side,width)
	_tabs=p.layer(side,Rect2(0,167,width,86))
	_ask=_link(_tabs,Rect2(-13,-6,168,94),"questioning","盘问","tab")
	_decision=_link(_tabs,Rect2(155,-6,160,94),"respond","回应","tab")
	_listen=_link(_tabs,Rect2(width-182,-6,182,94),"listen","回听" if s.mobile else "回听  V","tab")
	p.flat(_tabs,Rect2(0,77,width,1),Color("dbbc8736"))
	_rows=p.layer(side,Rect2(0,272,width,538))
	var words:=Door.responses(v.id).map(func(row:Dictionary)->String:return row.text)
	_reply_px=Choice.common_size(words,width,_mobile)
	_question_px=Choice.common_size(v.get("questions",[]),width,_mobile)
	for i:int in 3:
		var row:=Choice.new()
		row.setup("ask_"+str(i),"row","",_choose,i+1,s.mobile)
		p.place(row,_rows,Rect2(0,i*178, width,162))
		row.mouse_filter=Control.MOUSE_FILTER_STOP
		picks.append(row)
	_foot=p.layer(side,Rect2(0,858,width,142))
	p.flat(_foot,Rect2(0,0,width,1),Color("dbc79d4a"))
	var unit:=width/3.
	var yes:=_link(_foot,Rect2(-4,14,unit+4,109),"accept",v.accept)
	var no:=_link(_foot,Rect2(unit,14,unit,109),"reject",v.reject)
	give=_link(_foot,Rect2(unit*2,14,unit,109),"give","递东西")
	for x:float in [unit,unit*2]:p.flat(_foot,Rect2(x,50,1,39),Color("ccb49055"))
	yes.focus_neighbor_right=yes.get_path_to(no)
	_tray=p.layer(side,Rect2(0,742,width,274))
	_tray.visible=false
	_cut=p.flat(root,Rect2(Vector2.ZERO,root.size),Color.BLACK)
	_cut.visible=false
	refresh(s,0.)

func _choose(action:String)->void:
	if not _blocked:p.chosen.call(action)

func _track(parent:Control,r:Rect2,color:Color)->ColorRect:
	var edge:=p.layer(parent,r)
	edge.draw.connect(func()->void:
		edge.draw_rect(Rect2(Vector2.ZERO,edge.size).grow(2),Color("edd9b467"),false,2.))
	p.flat(edge,Rect2(Vector2.ZERO,r.size),Color("100b08b5"))
	var line:=p.flat(edge,Rect2(Vector2.ZERO,r.size),color)
	line.draw.connect(func()->void:
		for i:int in 4:
			line.draw_rect(Rect2(Vector2.ZERO,line.size).grow(2+i*3),Color(line.color,.07)))
	return line

func _build_clock(page:Control,left:float)->void:
	var bar:=p.layer(page,Rect2(left-155.,29.,310.,107.))
	_dial=p.layer(bar,Rect2(23,20,40,40))
	_dial.draw.connect(func()->void:
		var color:=timer_line.color
		_dial.draw_arc(Vector2(20,20),18,0.,TAU,40,color,3.,true)
		_dial.draw_polyline(PackedVector2Array([Vector2(20,8),Vector2(20,20),Vector2(30,25)]),color,3.,true))
	clock=_label(bar,Rect2(72,-9,252,90),"",49,GOLD,true)
	timer_line=_track(bar,Rect2(6,80,298,9),GOLD)
	_tick=p.layer(bar,Rect2(0,80,3,9))
	_tick.draw.connect(func()->void:
		_tick.draw_line(Vector2(0,-10),Vector2(0,19),Color("ffe5a9"),2,true)
		_tick.draw_circle(Vector2(0,4),6,Color("ffda977f")))
	_bonus=_label(bar,Rect2(320,0,166,68),"",33,Color("ddd6a4"),true)

func _build_vigilance(parent:Control,w:float)->void:
	var width:=minf(455.,w*.552)
	_label(parent,Rect2(0,39,width-98,63),"心理戒备",33,ECRU,true)
	percent=_label(parent,Rect2(width-163,29,163,76),"",42,ALERT,true,2)
	_bar=_track(parent,Rect2(0,109,width,8),ALERT)
	var x:float=(width+w-198.)*.5
	p.flat(parent,Rect2(x,55,1.5,66),Color("dfcebc63"))
	_link(parent,Rect2(x+12,28,w-x-12,115),"back","离开猫眼","exit")

func _build_caption(page:Control,actor:String,w:float)->void:
	voice=p.layer(page,Rect2(84,837,w,189))
	_label(voice,Rect2(0,0,42,57),"【",34,GOLD,true)
	_closing=_label(voice,Rect2(0,0,51,57),"】",34,GOLD,true)
	speaker=_label(voice,Rect2(38,0,353,57),actor,32,GOLD,true)
	_context=_label(voice,Rect2(360,0,w-385.,57),"",29,Color("bfae93"),false,2)
	reply=_label(voice,Rect2(16,57,w-31.,123),"",38,Type.PAPER,true)

func _caption(s:Dictionary,v:Dictionary,index:int)->void:
	if _blocked or s.get("taboo_index",-1)>=0 and not _last_message.is_empty():return
	var lead:bool=_responding and v.id==2 and not s.get("dialogue_busy",false) and not s.get("audible","")
	var message:String=v.answer if s.asked else v.opening
	if lead:
		message="他右手还攥着东西……那一点红，是核桃，还是起子的柄？"
	if _last_row==index and message==_last_message:return
	_last_row=index
	_last_message=message
	speaker.text="我" if lead else v.name
	var px:=Type.fit(Type.BOLD,speaker.text,319.,32,27)
	speaker.add_theme_font_size_override("font_size",px)
	var label_w:=Type.BOLD.get_string_size(speaker.text,0,-1,px).x
	_closing.position.x=40.+label_w
	_context.text="隔着防盗门屏住呼吸" if lead else ("我问  "+str(v.questions[index]) if index>=0 and v.has("questions") else "")
	_context.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT if lead else HORIZONTAL_ALIGNMENT_RIGHT
	_context.position.x=125. if lead else 360.
	var space:=voice.size.x-_context.position.x-27.
	_context.size.x=space
	_context.add_theme_font_size_override("font_size",Type.fit(Type.SERIF,_context.text,space,29,27))
	if not lead:eye.respond(index,clampf(message.length()*.105,1.,3.5))
	Ink.caption(reply,message,41 if _mobile else 38,Type.BOLD)
	Ink.slide(reply,Vector2(0.,7.),.145)

func _inventory(s:Dictionary)->void:
	var meter:bool=s.get("reading_meter",false)
	var open:bool=s.get("giving",false) or meter
	_foot.visible=not open and not _responding
	_rows.visible=not open
	_tabs.visible=not open
	if not open and not _tray.visible:return
	var slots:Array=s.get("slots",["tool","","",""])
	var key:Array=[open,meter,slots.duplicate(),s.get("selected",0)]
	if key==_tray_key:return
	_tray_key=key
	_tray.visible=open
	for child:Control in _tray.get_children():
		_tray.remove_child(child)
		child.queue_free()
	if not open:return
	var width:=_tray.size.x
	_tray.position.y=317.
	_label(_tray,Rect2(0,0,width,86),"核对表尾" if meter else "从门缝递东西",42,GOLD,true)
	p.flat(_tray,Rect2(0,100,width,1.5),Color("d8c09472"))
	if meter:
		for j:int in 2:
			_link(_tray,Rect2(0,118+j*118,width,104),"reading_"+str(j),"报双数" if j==0 else "报单数")
		_link(_tray,Rect2(0,430,width,110),"cancel_read","再想想")
		return
	var labels:Dictionary=s.get("item_names",{})
	for j:int in 3:
		var slot:String=slots[j+1]
		var txt:String="糊猫眼" if slot=="tape" else labels.get(slot,"空")
		var b:=_link(_tray,Rect2(0,110+j*112,width,108),"present_"+str(j+1),txt)
		b.disabled=slot.is_empty() or slot=="tape" and s.get("taped",false)
	_link(_tray,Rect2(0,489,width,102),"give","把东西收回去")

func _verdict(s:Dictionary)->void:
	_blocked=true
	var age:float=s.taboo_elapsed
	for b:Choice in picks:
		b.disabled=true
	for b:Choice in [_ask,_decision,_listen,feed]:b.disabled=true
	picks[int(s.taboo_index)].reveal(age)
	if age>=.4:
		eye.interrupt((age-.4)/.16)
		_cut.visible=true
		_cut.color.a=smoothstep(.48,.554,age)
		_tabs.modulate.a=1.-smoothstep(.4,.52,age)
		_rows.modulate.a=_tabs.modulate.a

func refresh(s:Dictionary,dt:float)->void:
	var v:Dictionary=s.visitor
	if v.is_empty():return
	var power:bool=s.circuits.tv
	var taped:bool=s.get("taped",false)
	var channel:bool=power and (s.monitor or taped)
	var verdict:bool=s.get("taboo_index",-1)>=0
	if eye._taped!=taped:eye.set_taped(taped)
	if not verdict:
		var speaking:bool=s.get("door_actor","")==Lines.GUESTS[v.id]
		eye.update_frame(dt,channel,float(s.get("frost",-1.)),s.get("lips",0.) if speaking else 0.)
		feed.power(power,channel,taped)
	var pressure:int=s.get("vigilance",Door.vigilance(s))
	percent.text="%d%%"%pressure
	_bar.size.x=minf(455.,_foot.size.x*.552)*pressure*.01
	var time_left:float=maxf(0.,s.visit_time)
	clock.text="%04.1f 秒"%time_left
	var hue:=Color("ff895f") if time_left<=5. else Color("ffd295")
	if timer_line.color!=hue:
		clock.add_theme_color_override("font_color",hue)
		timer_line.color=hue
		_dial.queue_redraw()
	timer_line.size.x=298.*clampf(time_left/(12. if _mobile else 10.),0.,1.)
	_tick.position.x=6.+timer_line.size.x
	var idx:int=s.get("last_ask",0 if s.asked else -1)
	var asked:Array=s.get("asked_ids",[0] if s.asked else [])
	_responding=s.get("responding",false)
	_ask.highlight(not _responding)
	_decision.highlight(_responding)
	_listen.visible=v.id!=6 or not asked.is_empty()
	var rows:=Door.responses(v.id)
	var questions:Array=v.get("questions",[])
	for j:int in 3:
		var b:=picks[j]
		var id:=("response_" if _responding else "ask_")+str(j)
		if b.name!=id:b.name=id
		if _responding:
			b.set_line(rows[j].title,rows[j].text,_reply_px,false,false)
		else:
			b.set_line(TITLES[v.id][j],str(questions[j]),_question_px,j in asked,j==idx)
	if asked.size()!=_count:
		if _count>=0 and _count<asked.size():_life=.99
		_count=asked.size()
	_life=maxf(0.,_life-dt)
	_bonus.visible=_life>0. and not verdict
	if _bonus.visible:
		_bonus.text="+5 秒" if _mobile else "+4 秒"
		_bonus.position.y=18.-19.*smoothstep(.27,.99,1.-_life)
		_bonus.modulate.a=smoothstep(0.,.33,_life)
	_caption(s,v,idx)
	_inventory(s)
	warning.text=""
	if s.get("overload",0)>0:warning.text="滋啦……  %3.1f 秒"%s.overload
	elif not s.get("ghosts",{}).is_empty():warning.text="（背后传来响动）"
	if verdict:_verdict(s)
