extends "res://scripts/ui/electrics.gd"
## Seven-night controls share the old appliance hardware. Only Session owns the
## commands, their side effects, and the intervals that count as a complete listen.
const Supper:=preload("res://scripts/story/supper.gd")
var _rows:Dictionary={}
var _progress:ColorRect
var _span:=0.
var _previous_switches:Dictionary={}

func mount(root:Control,g,animate:bool)->void:
	# The host owns and discards the previous subtree. Keep only mechanical positions.
	if animate or _key!=g.s.page:
		_previous_switches.clear()
		_cursor=0.
		_last=""
		_pulse=0.
	_stage=root
	_s=g.s
	_key=_s.page
	_rows.clear()
	for row:Array in _s.list:_rows[row[0]]=row
	_toggles.clear()
	_knobs.clear()
	picture=null
	screen=null
	_progress=null
	small_clock=null
	voice=null
	digits=null
	warning=null
	fine=null
	picker=null
	source=null
	subtitle=null
	signal_lamp=null
	match _key:
		"grid":_grid()
		"tv":_television()
		"radio":_receiver()
		"phone","message","operator","call":_wall_phone()
		_:return
	face.position.y-=36.
	if animate:Ink.slide(face,Vector2(0,24),.17)
	tick(g,0.)

func tick(g,dt:float)->void:
	_clock+=dt
	var s:Dictionary=g.s
	match _key:
		"grid":_read_meter(s,dt)
		"tv":_transmit(s,dt)
		"radio":_tune(s,dt)
		"phone","message","operator","call":_listen(s,dt)

func _button(parent:Control,box:Rect2,id:String,style:String="tag",colour:Color=Ink.JADE,px:int=35)->Ink.InkButton:
	var row:Array=_rows[id] if id!="dismiss" else ["dismiss","放回听筒"]
	var b:=a.button(parent,box,id,row[1],style,colour,px)
	b.disabled=row.size()>3 and not row[3]
	if b.disabled:b.modulate=Color("bbb8ac")
	return b

func _copy(label:Label,words:String,px:int)->void:
	if words==label.text:return
	label.text=words
	while px>=24:
		label.add_theme_font_size_override("font_size",px)
		var lines:=label.get_line_count()
		if lines*label.get_line_height()+(lines-1)*label.get_theme_constant("line_spacing")<=label.size.y:break
		px-=1

func _track(parent:Control,box:Rect2,ink:Color)->void:
	p.flat(parent,box,Color("82684d77"))
	_span=box.size.x
	_progress=p.flat(parent,box,ink)

func _fill(fraction:float)->void:
	_progress.size.x=_span*clampf(fraction,0.,1.)

func _grid()->void:
	_meter_shell("power_","电子香炉")
	for key:String in _toggles:
		var row:Array=_rows["power_"+key]
		var b:Button=_toggles[key][4]
		b.accessibility_name=row[1]
		b.disabled=not row[3]
		if b.disabled:
			var wrap:=p.layer(b.get_parent(),Rect2(16,102,336,102),-7.)
			a.texture(wrap,Rect2(-4,-3,344,108),1,Color("511915"))
			a.texture(wrap,Rect2(0,0,336,102),1,Color("9e2822"))
			for i:int in [8,92]:a.divider(wrap,9,i,318,Color("dfa778aa"),true)
			a.label(wrap,Rect2(0,0,336,101),"红布封住",36,IVORY,true,1)
		_set_lever(key,_previous_switches.get(key,_s.circuits[key]),0.)
	_previous_switches=_s.circuits.duplicate()
	_button(face,Rect2(736,732,474,105),"close")

func _read_meter(s:Dictionary,dt:float)->void:
	digits.text="  ".join(("%05d"%s.meter).split(""))
	_copy(fine,s.body.get_slice("\n",0).replace("。第三路","。\n第三路"),31)
	warning.text=s.warning if s.warning else "上合通电       下分断电"
	warning.add_theme_color_override("font_color",RED if s.warning else IVORY)
	if dt>0.:
		for key:String in _toggles:_set_lever(key,s.circuits[key],dt)

func _receiver()->void:
	_radio_shell()
	for i:int in 3:
		var id:String=["fm988","fm875","fm404"][i]
		var b:=_button(face,Rect2(233+317*i,587,302,97),id,"index",Ink.JADE,35)
		b.marked=id=="fm"+str(_s.radio)
	_button(face,Rect2(394,692,302,95),"fm0","tag",Ink.RED)
	_button(face,Rect2(709,692,302,95),"close","tag",Color("63422c"))
	var plate:=p.layer(face,Rect2(128,389,327,101))
	p.flat(plate,Rect2(0,0,327,101),Color("b19267"))
	p.flat(plate,Rect2(5,5,317,91),Color("24251f"))
	small_clock=a.label(plate,Rect2(10,6,307,63),"",30,IVORY,false,1)
	_track(plate,Rect2(26,71,275,9),GREEN)
	if _cursor==0.:_cursor=_needle(_s.radio)

func _needle(freq:int)->float:
	# Each ten MHz interval on the shared panel spans 104 logical pixels.
	return 66.+(freq-400)*1.04 if freq else 44.

func _tune(s:Dictionary,dt:float)->void:
	_cursor=move_toward(_cursor,_needle(s.radio),3200.*dt)
	picker.position.x=_cursor
	_knobs[1].rotation=lerpf(-1.78,1.57,(_cursor-44.)/658.)
	_knobs[0].rotation=-.68 if not s.radio else .19
	digits.text="FM   %.1f  MHz"%(s.radio*.1) if s.radio else "关  机"
	signal_lamp.color=GREEN if s.radio else Color("583636")
	_copy(voice,s.body,37)
	var left:=maxf(s.radio_left,s.tape_left)
	if left>0.:
		small_clock.text=("磁带" if s.tape_left>0. else "收听")+"  余 %04.1f 秒"%left
		_fill(1.-left/maxf(.01,s.duration))
	elif s.get("broadcast_finished",false):
		small_clock.text="收听结束"
		_fill(1.)
	else:
		small_clock.text="调  频" if s.radio else "待  机"
		_fill(0.)

func _television()->void:
	var ad_break:bool="skip_ad" in _rows
	var surround:=_tv_shell("节 目 暂 停" if ad_break else "频 道 选 择")
	var ch:int=_s.channel if _s.circuits.tv else 0
	if ad_break:
		small_clock=a.label(surround,Rect2(29,213,327,114),"",43,IVORY,true,1)
		_track(surround,Rect2(47,338,291,9),RED)
		_button(surround,Rect2(31,391,323,99),"turn")
		_button(surround,Rect2(31,507,323,99),"skip_ad","index",Ink.RED,36)
	else:
		for i:int in 4:
			var id:="ch"+str(i+1)
			var b:=_button(surround,Rect2(32,108+i*98,323,91),id,"index",Ink.JADE,36)
			b.marked=_s.channel==i+1
		for j:int in 4:p.flat(surround,Rect2(53,504+j*5,277,2),Color("b6996860"))
		if "toggle_tv" in _rows:
			_button(surround,Rect2(32,537,323,92),"toggle_tv","tag",Ink.RED if ch else Ink.JADE,33)
	if "close" in _rows:
		_button(surround,Rect2(32,639,323,92),"close","tag",Color("66402c"),33)
	else:
		var back:=a.button(surround,Rect2(31,627,323,97),"dismiss","收起","plain",IVORY,33,"back")
		back.accessibility_name="收起电视"
	var feed:bool=ch==3 and _s.night>=4 and not ad_break
	if feed:
		picture=Eye.new()
		p.place(picture,face,Rect2(304,87,506,555))
		var v:Dictionary=_s.visitor
		picture.setup(v.get("id",0),v.get("fake",false),_s.mobile,4,true)
		subtitle.position=Vector2(115,653)
		subtitle.size=Vector2(884,116)
	voice.visible=not feed
	source.visible=not feed
	# Keep the skyline and the moon above the actors' dialogue.
	var drama:bool=ch==2 and not ad_break and _s.night>=2
	voice.position=Vector2(102,327 if drama else 196)
	voice.size=Vector2(910,308 if drama else 404)
	voice.add_theme_constant_override("outline_size",7)
	voice.add_theme_color_override("font_outline_color",Color("121923dc"))
	subtitle.add_theme_constant_override("outline_size",5)
	subtitle.add_theme_color_override("font_outline_color",Color("15231fdd"))
	var inactive:bool=(ch==2 and _s.night<2) or (ch==3 and _s.night<4) or (ch==4 and _s.night<3)
	# The red membership interstitial uses the CRT's advertising generator.
	screen.set_shader_parameter("channel",1 if ad_break else (0 if inactive else ch))
	screen.set_shader_parameter("ads",ad_break or _s.body.begins_with("【房东插播】"))
	screen.set_shader_parameter("colour_bars",ch==4 and _s.night==3)
	signal_lamp.color=GREEN if ch else Color("8f2118")
	if ch==4:_track(face,Rect2(170,742,774,9),RED)
	if ad_break:
		source.text="二台　/　插播广告"
	elif ch:
		source.text="第 %d 台    /    "%ch+["","小区晚间播报","午夜连续剧","四楼监控","试播"][ch]
		subtitle.text="幸福小区　/　四栋" if ch==1 and _s.night<6 else ""
	else:source.text="电源未接通"

func _transmit(s:Dictionary,dt:float)->void:
	screen.set_shader_parameter("seconds",_clock)
	if picture:
		picture.update_frame(dt,true,0.)
		_copy(subtitle,s.body,34)
	else:_copy(voice,s.body,45)
	if small_clock:
		small_clock.text="还剩 %03d 秒"%ceili(s.ad_left)
		_fill(s.ad_left/Supper.LIMIT)
		subtitle.text=s.caption if s.speaker=="林晓雪" else ""
	elif _progress:
		var amount:float=s.snow_exposure/3.
		_fill(amount)
		screen.set_shader_parameter("intrusion",amount)
		voice.modulate.a=1.-smoothstep(.21,.6,amount)
	elif not s.circuits.tv:subtitle.text=s.warning

func _wall_phone()->void:
	_phone_shell()
	var dialling:bool="key0" in _rows
	var repair:bool=_key=="phone" and not _s.off_hook
	var center:=picker.get_rect().get_center()
	for i:int in 10:
		var number:=str((i+1)%10)
		var box:=Rect2(center+_hole(i)-Vector2(56,51.5),Vector2(112,103))
		if dialling:_button(face,box,"key"+number,"plain",IVORY,51)
		else:a.label(face,box,number,48,Color("d4bf9b"),false,1)
	a.label(face,Rect2(309,381,204,91),"404",63,Ink.RED,true,1)
	if "dial" in _rows:_button(face,Rect2(315,466,192,94),"dial","metal",Ink.JADE,40)
	else:a.label(face,Rect2(298,474,226,67),"四楼东户",30,Ink.INK,false,1)
	if repair:
		var strip:=a.sheet(face,Rect2(142,399,544,125),-12.,Color("f8e6b6"),false)
		a.tape(strip,Vector2(21,58),112,-15.)
		a.tape(strip,Vector2(529,69),105,14.)
		a.stamp(strip,Rect2(101,17,342,93),"暂停使用",0.)
	small_clock=a.label(face,Rect2(768,14,601,87),_s.label if _s.label else "四栋内线　/　留言",33,IVORY,false,1)
	var paper:=a.sheet(face,Rect2(767,126,601,548),1.3,Color("faeaca"))
	a.tape(paper,Vector2(276,8),164,-5.7)
	a.fit(paper,Rect2(31,22,542,72),"维 修 单" if repair else _s.title,43,Ink.RED,true)
	a.divider(paper,30,99,540,Ink.RED)
	if dialling:
		digits=a.label(paper,Rect2(27,137,545,149),"",86,Ink.PEN,false,1)
		a.divider(paper,42,303,514,Ink.PEN,true)
		_button(paper,Rect2(32,385,258,105),"erase","tag",Ink.RED)
		_button(paper,Rect2(311,385,258,105),"call")
	elif _key=="call":
		voice=a.label(paper,Rect2(34,119,535,354),"",38,Ink.INK,false,0,true)
		_track(paper,Rect2(35,489,529,12),Ink.JADE)
	elif repair:
		voice=a.label(paper,Rect2(43,129,511,350),"",40,Ink.INK,false,0,true)
	else:_directory(paper)
	var back:String="close" if "close" in _rows else "dismiss"
	var more:="extensions" if _key=="call" and "extensions" in _rows else "phone"
	if more in _rows:
		_button(face,Rect2(769,709,286,102),more)
		_button(face,Rect2(1076,709,289,102),back,"tag",Ink.RED)
	else:_button(face,Rect2(779,709,582,102),back,"tag",Ink.RED)

func _directory(paper:Control)->void:
	var options:Array[String]=[]
	for id:String in _rows:
		if id not in ["dial","phone","close"]:options.append(id)
	var directory:bool=_key=="operator"
	var many:bool=options.size()>5
	var lines:=ceili(options.size()*.5) if directory else options.size()
	var height:=89. if many else (91. if directory else 101.)
	var top:=524.-height*lines
	voice=a.label(paper,Rect2(31,112,540,top-121.),"",36,Ink.INK,false,0,true)
	for i:int in options.size():
		var id:=options[i]
		var x:=28.+(i%2)*279. if directory else 28.
		var y:=top+(floori(i*.5) if directory else i)*height
		var single:bool=not directory or (i==options.size()-1 and i%2==0)
		var box:=Rect2(x,y,545. if single else 266.,height-5.)
		var b:=_button(paper,box,id,"index",Ink.RED if id=="incoming" else Ink.JADE,33 if directory else 36)
		b.marked=id=="incoming" or (many and id.substr(4) in _s.confirmed)

func _listen(s:Dictionary,dt:float)->void:
	if "key0" in _rows:
		if _last!=s.dial and s.dial.length()>_last.length():_pulse=.28
		_last=s.dial
		_pulse=maxf(0.,_pulse-dt)
		picker.rotation=-sin(PI*_pulse/.28)*.097
		digits.text=s.dial if s.dial else s.body
		digits.add_theme_font_size_override("font_size",86 if s.dial else 53)
		return
	if _key=="call":
		small_clock.text="通话　还剩 %04.1f 秒"%s.busy if s.busy>0. else s.label
		_fill(1.-s.busy/maxf(.01,s.duration))
	_copy(voice,s.body.replace("　　　","\n") if _key=="phone" else s.body,38)
