extends RefCounted
## Appliance faces are scaled in the same logical pixels as the rest of the HUD.
const Ink:=preload("res://scripts/ui/ink.gd")
const Print:=preload("res://room404/ui/print_shop.gd")
const Eye:=preload("res://scripts/ui/peephole.gd")
const CHANNELS:=["","小区晚间播报","午夜连续剧","四楼监控","无信号"]
const TV:=preload("res://scripts/ui/telecast.gdshader")
const GREEN:=Color("a6edbe")
const RED:=Color("ff7959")
const IVORY:=Color("ffedc3")
const BROWN:=Color("503724")
var a:Ink
var p:Print
var face:Control
var screen:ShaderMaterial
var picture:Eye
var warning:Label
var voice:Label
var source:Label
var subtitle:Label
var fine:Label
var digits:Label
var picker:Control
var receiver:Control
var small_clock:Label
var signal_lamp:ColorRect
var _s:Dictionary
var _clock:=0.
var _last:=""
var _key:=""
var _cursor:=0.
var _pulse:=0.
var _stage:Control
var _toggles:Dictionary={}
var _knobs:Array=[]
var _reset:Control
var _call:Control

func _init(printer:Print)->void:
	p=printer
	a=Ink.new(p)

func build(stage:Control,s:Dictionary,kind:String,show:bool)->void:
	_s=s
	_key=kind
	_stage=stage
	match kind:
		"power": _power()
		"phone": _phone()
		"tv": _tv()
		"radio": _radio()
	if show:Ink.slide(face,Vector2(0,32),.173)
	refresh(s,0.)

func _base(w:float,h:float,col:Color,wood:bool=false)->Control:
	var root:=p.layer(_stage,Rect2((_stage.size-Vector2(w,h))*.5-Vector2(0,13),Vector2(w,h)))
	var box:=Rect2(Vector2.ZERO,root.size)
	p.shadow(root,box.grow(19),Vector2(8,27))
	a.texture(root,box.grow(18),3 if wood else 1,col.darkened(.52))
	a.texture(root,box.grow(12),3 if wood else 1,col.lightened(.09))
	a.texture(root,box,3 if wood else 1,col)
	for x:float in [22.,w-22]:
		for y:float in [23.,h-23]:
			var stud:=p.layer(root,Rect2(x-13,y-13,26,26))
			stud.draw.connect(func()->void:
				stud.draw_circle(Vector2(13,14),14,Color("140d0888"))
				stud.draw_circle(Vector2(13,12),11,Color("a4906c"))
				stud.draw_circle(Vector2(12,10),9,Color("c5ab84"))
				stud.draw_line(Vector2(7,18),Vector2(19,6),Color("594430"),4.,true))
	return root

func _power()->void:
	_meter_shell("switch_")
	a.button(face,Rect2(736,732,474,105),"back","合上电表箱","tag",Ink.JADE,36,"back")

func _meter_shell(prefix:String,altar_name:String="香炉")->void:
	face=_base(1273,878,Color("3a514a"))
	a.label(face,Rect2(69,34,709,93),"四栋 404 室分路电表",51,IVORY,true)
	a.label(face,Rect2(856,51,341,67),"单相电能表    220 V",28,Ink.BRASS,false,2)
	p.flat(face,Rect2(62,147,1148,4),Color("d3b579ab"))
	var casing:=Rect2(67,187,602,171)
	p.flat(face,casing.grow(9),Color("a9a078"))
	p.flat(face,casing.grow(6),Color("534330"))
	p.flat(face,casing,Color("190f0d"))
	digits=a.label(face,Rect2(92,195,552,136),"",100,Color("ff8356"),false,1)
	digits.add_theme_color_override("font_shadow_color",Color("c6281569"))
	digits.add_theme_constant_override("shadow_offset_x",1)
	digits.add_theme_constant_override("shadow_outline_size",9)
	a.label(face,Rect2(113,314,511,43),"累 计 读 数      千 瓦 时",24,Color("da9e7f"),false,1)
	var memo:=a.sheet(face,Rect2(719,182,493,184),2.,Color("efdeb4"),false)
	a.tape(memo,Vector2(209,-1),155,5.,38.)
	a.label(memo,Rect2(24,22,438,53),"值班电工留言",32,Ink.RED,true)
	fine=a.label(memo,Rect2(24,75,438,97),"",31,Ink.INK,false,0,true)
	for i:int in 3:
		var key:String=["light","tv","altar"][i]
		var x:=53.+398*i
		var label:String=["主灯","电视",altar_name][i]
		var rack:=p.layer(face,Rect2(x,411,368,270))
		p.flat(rack,Rect2(0,0,368,270),Color("16231e"))
		p.flat(rack,Rect2(4,4,360,262),Color("5c6050"))
		a.texture(rack,Rect2(9,9,350,253),0,Color("e3cfaa"))
		a.label(rack,Rect2(21,13,326,71),label,43,Ink.INK,true,1)
		p.flat(rack,Rect2(76,96,217,127),Color("1e231e"))
		p.flat(rack,Rect2(119,89,132,144),Color("191e1a"))
		for j:int in 4:
			p.flat(rack,Rect2(93,108+j*31,185,2),Color("b7b58d60"))
		var indicator:=p.flat(rack,Rect2(48,39,22,22),Color("8c856c"))
		var state:=a.label(rack,Rect2(284,78,74,155),"",34,Ink.RED,true,1)
		var lever:=p.layer(rack,Rect2(65,84,237,93))
		var mat:=p.flat(lever,Rect2(4,10,228,80),Color("402c1d"))
		p.flat(lever,Rect2(0,4,238,71),Color("241a17"))
		var handle:=p.flat(lever,Rect2(4,7,230,60),Color("287553"))
		for row:int in 4:p.flat(lever,Rect2(27,17+row*12,183,4),Color("f2f2de44"))
		var b:=a.button(rack,Rect2(0,0,368,271),prefix+key,"","plain")
		b.accessibility_name=label
		_toggles[key]=[lever,indicator,state,handle,b,mat]
	warning=a.label(face,Rect2(54,733,636,96),"",38,IVORY,true,1)

func _set_lever(name_tag:String,live:bool,dt:float)->void:
	var values:Array=_toggles[name_tag]
	values[0].position.y=move_toward(values[0].position.y,82. if live else 155.,1200.*dt) if dt>0 else (82. if live else 155.)
	values[1].color=GREEN if live else Color("6e6252")
	values[2].text="合" if live else "分"
	values[2].add_theme_color_override("font_color",Ink.JADE if live else Ink.RED)
	var button:Ink.InkButton=values[4]
	var glow:=.21 if button.indicated and not button.disabled else (.12 if button.is_hovered() else 0.)
	values[3].color=Color("1e7059" if live else "8f3829").lightened(glow)

func _radio()->void:
	_radio_shell()
	a.button(face,Rect2(239,598,293,106),"tune_left","向左拧","tag",Ink.JADE,36)
	a.button(face,Rect2(559,598,278,106),"radio_off","关机","tag",Ink.RED,35)
	a.button(face,Rect2(861,598,296,106),"tune_right","向右拧","tag",Ink.JADE,36)
	a.button(face,Rect2(552,713,295,84),"back","松开旋钮","plain",IVORY,33,"back")

func _radio_shell()->void:
	face=_base(1405,800,Color("834d31"),true)
	p.flat(face,Rect2(51,59,1303,512),Color("382b21"))
	a.texture(face,Rect2(58,66,1289,498),0,Color("d5be93"))
	var left:=p.layer(face,Rect2(89,97,404,422))
	left.draw.connect(func()->void:
		left.draw_rect(Rect2(0,0,402,421),Color("301f18"))
		for j:int in 37:
			for i:int in 35: left.draw_circle(Vector2(13+i*11,12+j*11),3.,Color("756658"))
		for j:int in 15:
			left.draw_rect(Rect2(12+26*j,2,13,418),Color("957b53"))
			left.draw_rect(Rect2(12+26*j,2,4,418),Color("d4b784"))
		left.draw_rect(Rect2(101,162,203,84),Color("66402a"))
		left.draw_rect(Rect2(107,168,191,72),Color("292721")))
	a.label(left,Rect2(106,163,190,81),"春  雷",42,Ink.BRASS,true,1)
	var panel:=p.layer(face,Rect2(525,98,785,416))
	p.flat(panel,Rect2(0,0,785,416),Color("372e20"))
	a.texture(panel,Rect2(6,6,773,404),1,Color("243e36"))
	digits=a.label(panel,Rect2(48,17,685,86),"",58,Color("ffda77"))
	var tick:=p.layer(panel,Rect2(40,119,704,83))
	tick.draw.connect(func()->void:
		for j:int in 73:
			tick.draw_rect(Rect2(7+j*9.5,8,2,36 if j%6==0 else 17),Color("c7b37e"))
		for k:int in 7:
			tick.draw_string(Ink.SANS,Vector2(k*104+11,71),str(40+k*10),0,82,26,Color("e7c38a")))
	picker=p.layer(panel,Rect2(43,101,21,86))
	p.flat(picker,Rect2(0,0,4,84),Color("ff6b45"))
	signal_lamp=p.flat(panel,Rect2(700,57,22,22),RED)
	voice=a.label(panel,Rect2(44,209,711,179),"",37,IVORY,false,0,true)
	voice.add_theme_constant_override("line_spacing",-5)
	for row:int in 2:
		var dial:=p.layer(face,Rect2(103+1184*row,604,119,128))
		_round_knob(dial,-.68 if row==0 else .68)
		_knobs.append(dial)

func _round_knob(n:Control,angle:float)->void:
	n.rotation=angle
	n.draw.connect(func()->void:
		var center:=Vector2(58,56)
		for radius:int in [57,52,47,36,31]:
			var color:Color=[Color("241b17"),Color("ae8e5d"),Color("594639"),Color("2e2824"),Color("977451")][[57,52,47,36,31].find(radius)]
			n.draw_circle(center,radius,color)
		for j:int in 24:
			var v:=Vector2.UP.rotated(TAU*j/24.)
			n.draw_line(center+v*37,center+v*46,Color("d5b676"),3.)
		n.draw_rect(Rect2(53,10,10,36),IVORY))

static func _hole(index:int)->Vector2:
	var angle:=1.04+index*.565
	return Vector2(cos(angle),sin(angle))*242.

func _phone_shell()->void:
	face=_base(1437,853,Color("822e23"))
	a.label(face,Rect2(65,42,726,96),"幸福小区  ·  公用电话",55,IVORY,true)
	picker=p.layer(face,Rect2(92,148,638,638))
	var wheel:=picker
	wheel.draw.connect(func()->void:
		for r:int in [323,314,301,282,198,173,147,126]:
			var col:Color=[Color("371e14"),Color("b79657"),Color("d0a96b"),Color("4b3124"),Color("8c683d"),Color("281e17"),Color("ddb77e"),Color("f3dfb1")][[323,314,301,282,198,173,147,126].find(r)]
			wheel.draw_circle(Vector2(319,319),r,col)
		for j:int in 10:
			var at:=Vector2(319,319)+_hole(j)
			wheel.draw_circle(at,60,Color("ccab75"))
			wheel.draw_circle(at,53,Color("160e0b"))
			wheel.draw_circle(at+Vector2(0,4),43,Color("362621")))

func _phone()->void:
	_phone_shell()
	var center:=picker.get_rect().get_center()
	a.label(face,Rect2(center.x-107,center.y-71,214,89),"404",64,Ink.RED,true,1)
	a.label(face,Rect2(center.x-113,center.y+11,226,67),"四楼东户",30,Ink.INK,false,1)
	for j:int in 10:
		var pos:=center+_hole(j)
		var number:=str((j+1)%10)
		a.button(face,Rect2(pos-Vector2(57,57),Vector2(114,114)),"dial_"+number,number,"plain",IVORY,51)
	var right:=a.sheet(face,Rect2(812,124,551,511),1.8,Color("faeaca"))
	a.tape(right,Vector2(231,9),164,-5.7)
	a.label(right,Rect2(47,28,467,83),"住 户 核 验" if _s.night==7 else "通 话 记 录",44,Ink.RED,true)
	a.divider(right,45,123,461,Ink.RED)
	digits=a.label(right,Rect2(46,132,466,93),"",52,Ink.PEN)
	source=a.label(right,Rect2(47,230,464,69),"",35,Ink.JADE,true)
	voice=a.label(right,Rect2(46,301,465,185),"",34,Ink.INK,false,0,true)
	voice.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	voice.add_theme_constant_override("line_spacing",-5)
	_call=a.button(face,Rect2(806,657,261,106),"place_call","拨出","tag",Ink.JADE,35)
	_reset=a.button(face,Rect2(1093,657,251,106),"hang_up","重拨","tag",Ink.RED,35)
	receiver=a.button(face,Rect2(806,657,261,106),"answer_call","接听","tag",Ink.JADE,35)
	a.button(face,Rect2(1142,18,266,95),"back","放回听筒","plain",IVORY,32,"back")
	small_clock=a.label(face,Rect2(799,10,312,97),"",32,IVORY,false,1)

func _tv_shell(heading:String="频 道 选 择")->Control:
	face=_base(1542,868,Color("53352b"),true)
	var bezel:=Rect2(52,52,1010,750)
	p.flat(face,bezel.grow(11),Color("c19c68"))
	p.flat(face,bezel.grow(6),Color("3d3330"))
	p.flat(face,bezel,Color("100e0d"))
	var tube:=p.flat(face,bezel.grow(-14),Color.WHITE)
	screen=ShaderMaterial.new()
	screen.shader=TV
	tube.material=screen
	source=a.label(face,Rect2(124,103,902,85),"",42,IVORY,true)
	source.add_theme_constant_override("outline_size",6)
	source.add_theme_color_override("font_outline_color",Color("14202d"))
	voice=a.label(face,Rect2(136,229,836,308),"",56,Color("ffeed0"),true,1,true)
	voice.add_theme_color_override("font_shadow_color",Color("17231c"))
	voice.add_theme_constant_override("shadow_offset_x",4)
	voice.add_theme_constant_override("shadow_offset_y",5)
	voice.add_theme_constant_override("line_spacing",9)
	subtitle=a.label(face,Rect2(118,623,873,115),"",34,Color("d6eabc"),false,1,true)
	var surround:=p.layer(face,Rect2(1102,45,385,759))
	a.texture(surround,Rect2(0,0,385,759),1,Color("3b3930"))
	p.flat(surround,Rect2(13,13,359,733),Color("191b1ace"))
	a.label(surround,Rect2(28,28,328,67),heading,35,Ink.BRASS,true,1)
	signal_lamp=p.flat(face,Rect2(471,831,21,14),RED)
	a.label(face,Rect2(500,805,173,64),"长   虹",27,Ink.BRASS,true,1)
	return surround

func _tv()->void:
	var surround:=_tv_shell()
	picture=Eye.new()
	p.place(picture,face,Rect2(253,77,606,679))
	var v:Dictionary=_s.visitor
	picture.setup(v.get("id",1),v.get("fake",false),_s.mobile,v.get("variant",0),true)
	picture._body.visible=not v.is_empty()
	picture.visible=_s.channel==3
	for i:int in 4:
		var b:=a.button(surround,Rect2(32,122+109*i,323,98),"channel_"+str(i+1),["1    播报","2    港剧","3    监控","4    雪花"][i],"index",Ink.JADE,37)
		_knobs.append(b)
	for j:int in 7:p.flat(surround,Rect2(53,576+j*6,277,3),Color("b6996840"))
	a.button(surround,Rect2(32,630,323,97),"back","退后一步","tag",Color("66402c"),32,"back")

func refresh(s:Dictionary,dt:float)->void:
	_clock+=dt
	match _key:
		"power":
			digits.text="  ".join(("%05d"%s.meter).split(""))
			fine.text="新租客试电，首晚不限路数。" if s.night==1 else ("抄表员已加签，可开三路。" if s.grid_limit==3 else "老线怕烫，同时只开两路。")
			for name_tag:String in _toggles:
				_set_lever(name_tag,s.circuits[name_tag],dt)
			warning.text="电表过载   %.1f 秒"%s.overload if s.overload>0 else "上合通电       下分断电"
			warning.add_theme_color_override("font_color",RED if s.overload>0 else IVORY)
		"phone":
			var ring:bool=s.ringing>0.
			if _last!=s.dial and s.dial:
				_pulse=.34
			_last=s.dial
			_pulse=maxf(0.,_pulse-dt)
			picker.rotation=-sin(PI*_pulse/.34)*.297
			digits.text=s.dial if s.dial else "—  —  —  —  —"
			if s.night==7 and s.dial.length()==3 and s.dial.begins_with("40"):
				digits.text="分机  "+s.dial
			source.text=s.caller
			voice.text=s.call_text if not ring else "铃铃铃……"
			if s.night==7 and not s.at_phone:
				var remaining:=PackedStringArray()
				for i:int in range(1,9):
					if i not in s.verified_calls:remaining.append(str(400+i))
				source.text="待回拨　%d / 8"%remaining.size()
				voice.text="  ".join(remaining.slice(0,4))+"\n"+"  ".join(remaining.slice(4))+"\n听完再挂断。"
			receiver.visible=ring
			_call.visible=not ring and not s.at_phone
			_call.disabled=not s.dial
			_reset.caption="挂断" if s.at_phone or ring else "清空"
			small_clock.text="铃声   %04.1f"%s.ringing if ring else ""
		"radio":
			digits.text="FM   %04.1f  MHz"%(s.radio*.1) if s.radio else "关  机"
			signal_lamp.color=GREEN if s.radio in [988,404] else Color("583636")
			voice.text=s.station
			var target:=44.+clampf((s.radio-400)/670.,0.,1.)*702.
			picker.position.x=lerpf(picker.position.x,target,minf(1.,dt*17.)) if dt>0. else target
		"tv":
			var ch:int=s.channel if s.circuits.tv else 0
			var card:bool=s.ghosts.has("tv") and ch!=0
			screen.set_shader_parameter("seconds",_clock)
			screen.set_shader_parameter("channel",ch)
			screen.set_shader_parameter("ads",s.ad_on_air or card)
			screen.set_shader_parameter("busy",s.noise)
			var intrusion:float=s.get("snow_exposure",0.)/3. if ch==4 and not card else .0
			screen.set_shader_parameter("intrusion",intrusion)
			voice.modulate.a=1.-smoothstep(.21,.6,intrusion)
			picture.visible=ch==3 and not card
			if picture.visible:picture.update_frame(dt,true,0.)
			signal_lamp.color=GREEN if ch>0 else Color("8f2118")
			for i:int in 4:
				_knobs[i].marked=ch==i+1
				_knobs[i].disabled=ch==0
			voice.visible=not picture.visible
			source.visible=not picture.visible
			subtitle.visible=not picture.visible
			source.text="第 %d 台    /    "%ch+CHANNELS[ch] if ch>0 else ""
			voice.text=s.broadcast if ch else "指示灯没亮。"
			subtitle.text="幸福小区业主委员会" if ch==1 and not s.ad_on_air else ""
			if card:
				source.text="连续包月会员专享"
				voice.text="非会员观看惊吓\n需等待 119 秒"
				subtitle.text="晓雪    别看我，好丢人啊……"
