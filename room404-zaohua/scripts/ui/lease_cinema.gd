extends RefCounted
## The handover tape, waking up, and two-second death cuts. All timing is owned by GlobalState.
const Ink:=preload("res://scripts/ui/ink.gd")
const Print:=preload("res://room404/ui/print_shop.gd")
const Lens:=preload("res://scripts/ui/peephole.gd")
const Film:=preload("res://scripts/ui/tape_glass.gdshader")
const CREAM:=Color("fff1cf")
const LIT:=Color("ffd087")
const RUST:=Color("ab3020")
const DEEP:=Color("14201ff2")
const MESSAGES:={
	"tv":"你怎么还看啊！", "bed":"这回轮到你值夜班啦。", "altar":"我这儿可没给你留位置。",
	"strip":"停电了？你倒是先松手啊。", "mirror":"今晚的活，就交给你了。",
	"boss":"押金充公！","door":"楼道里那位进来了。"}
const BY:={"tv":"卡顿姐","bed":"床底下","altar":"关二爷","strip":"物业","mirror":"镜子里","boss":"王大妈","door":"我"}
const DOOR_WORDS:=["","汤撒了，你来擦。","手借我用用。","先把这笔公摊结了。","还差最后一下！","今晚能入职吧？","（对方无声地摘下了帽子。）","擦玻璃、开锁、通下水道！","押金的事，咱俩慢慢谈。"]
var a:Ink
var p:Print
var band:Control
var line:Label
var name:Label
var note:Label
var meter:Label
var lamp:ColorRect
var time_bar:ColorRect
var dark:ColorRect
var glass:ShaderMaterial
var daybreak:Control
var lens:Lens
var _prior:=""
var _who:=""
var _phrase:=""
var _lead:=""
var _chapter:=-1
var w:float
var h:float

func _init(printer:Print)->void:
	p=printer
	a=Ink.new(p)

func build(stage:Control,s:Dictionary)->void:
	w=stage.size.x
	h=stage.size.y
	var root:=Rect2(0,0,w,h)
	if s.panel=="sleep":
		dark=p.flat(stage,root,Color.BLACK)
		return
	if s.panel=="morning":
		_sunrise(stage,s.night)
		return
	if s.panel=="death":_cut(stage,s)
	if s.panel=="intro":_tape(stage,s)
	if s.panel not in ["intro","death"]:
		p.wash(stage,root,[Color("0c070620"),Color("18110200"),Color("0e0b0697")],[0.,.48,1.],true)
	var intro:bool=s.panel=="intro"
	var width:=minf(w-245.,1384. if intro else 1276.)
	var y:=h-288. if intro else h-213.
	band=p.layer(stage,Rect2((w-width)*.5,y,width,151))
	var r:=Rect2(0,0,width,151)
	p.shadow(band,r,Vector2(3,6))
	p.flat(band,r,DEEP)
	p.flat(band,Rect2(0,0,8,r.size.y),LIT)
	name=a.fit(band,Rect2(34,14,229,122),"",36,LIT,true,1)
	p.flat(band,Rect2(272,31,2,89),Color("c5ae7980"))
	line=a.label(band,Rect2(308,4,width-338,143),"",42,CREAM)
	if intro:
		note=a.label(stage,Rect2((w-1720.)*.5,h-112.,1720,86),"",38,CREAM,true,1)
		note.add_theme_constant_override("outline_size",6)
		note.add_theme_color_override("font_outline_color",Color("0a0b09fa"))

func _tape(n:Control,s:Dictionary)->void:
	var r:=Rect2(0,0,w,h)
	var film:=p.flat(n,r,Color.WHITE)
	glass=ShaderMaterial.new()
	glass.shader=Film
	glass.set_shader_parameter("amount",.56 if s.get("low",false) else .96)
	film.material=glass
	p.wash(n,r,[Color("121309b8"),Color("17130800"),Color("34260f00"),Color("0a0c0ae8")],[0.,.24,.62,1.],true)
	var tape:=p.layer(n,Rect2(44,37,637,94))
	p.flat(tape,Rect2(0,0,637,93),Color("101b17e0"))
	p.flat(tape,Rect2(2,1,633,3),Color("d1b97799"))
	p.flat(tape,Rect2(2,90,633,3),Color("607064"))
	lamp=p.flat(tape,Rect2(27,32,25,25),Color("f7523a"))
	a.label(tape,Rect2(83,3,351,85),"404 室   交房录像",37,CREAM,true)
	meter=a.label(tape,Rect2(425,3,188,85),"",36,LIT,false,1)
	a.button(n,Rect2(w-716,34,185,102),"pause","暂停","metal",Ink.OIL,35)
	a.button(n,Rect2(w-512,34,202,102),"next","下一段","metal",Ink.OIL,35)
	a.button(n,Rect2(w-289,34,249,102),"back","跳过录像","metal",Color("684431"),35)
	var count:int=s.get("intro_count",10)
	var ww:=w-100.
	p.flat(n,Rect2(50,h-19,ww,4),Color("e0c59648"))
	time_bar=p.flat(n,Rect2(50,h-19,1,4),LIT)
	for j:int in range(1,count):
		p.flat(n,Rect2(46+ww*j/count,h-24,8,14),Color("101814"))

func _cut(n:Control,s:Dictionary)->void:
	var cause:String=s.get("death_tag","")
	var v:Dictionary=s.get("visitor",{})
	_phrase=MESSAGES.get(cause,"三百块，算是白交了。")
	_who=BY.get(cause,"我")
	if cause=="door" and v:
		_phrase=DOOR_WORDS[v.id]
		_who=v.name
		lens=Lens.new()
		p.place(lens,n,Rect2(0,0,w,h))
		lens.setup(v.id,v.fake,s.mobile,v.get("variant",0))
		lens.close_up(w/h)
		lens.respond(1,1.84)
		lens.modulate.a=0.
	p.wash(n,Rect2(0,0,w,h),[Color("380400b0"),Color("6005000f"),Color("230200cf")],[0.,.5,1.],true)
	a.texture(n,Rect2(0,0,w,h),4,Color("410501d1"))
	var clock_tag:=p.layer(n,Rect2(w*.5-191,49,382,105))
	p.flat(clock_tag,Rect2(0,0,382,105),Color("230906de"))
	p.flat(clock_tag,Rect2(4,0,374,4),Color("e8856988"))
	a.fit(clock_tag,Rect2(4,2,374,94),str(s.get("fail_clock","")) if s.get("fail_clock","") else s.clock,65,Color("ff9371"),false,1)
	dark=p.flat(n,Rect2(0,0,w,h),Color(0,0,0,0))

func _sunrise(n:Control,day:int)->void:
	p.wash(n,Rect2(0,0,w,h),[Color("f3c97478"),Color("db944e31"),Color("1e120d9a")],[.0,.4,1.],true)
	daybreak=a.sheet(n,Rect2(w*.5-308.,h*.5-202,616,387),-3.,Color("f6e2b6"))
	a.tape(daybreak,Vector2(293,7),200,4.)
	a.fit(daybreak,Rect2(43,36,530,81),"七 月   "+str(15+day)+" 日    ·    早",38,Ink.INK,true,1)
	a.divider(daybreak,66,123,484,Ink.RED)
	a.label(daybreak,Rect2(46,119,524,147),"07:00",113,Ink.RED,true,1)
	a.stamp(daybreak,Rect2(115,265,379,85),"第 %d 晚   平 安"%day,-3.,Ink.JADE)
	dark=p.flat(n,Rect2(0,0,w,h),Color("100a07"))

func _message(who:String,words:String)->void:
	if _prior==who+"|"+words:return
	_prior=who+"|"+words
	band.visible=not words.is_empty()
	if not band.visible:return
	name.text=who
	var pt:=38
	while pt>22 and Ink.SONG.get_string_size(who,0,-1,pt).x>name.size.x:pt-=1
	name.add_theme_font_size_override("font_size",pt)
	Ink.caption(line,words,43)
	Ink.slide(line,Vector2(15,0),.15)

func refresh(s:Dictionary,dt:float)->void:
	var t:float=s.get("elapsed",0.)
	var words:String=s.get("caption","")
	var who:String=s.get("speaker","")
	match s.panel:
		"sleep":
			dark.color.a=pow(clampf(s.get("eyelids",0.),0.,1.),1.21)
			return
		"morning":
			dark.color.a=1.-smoothstep(0.,.55,t)
			daybreak.modulate.a=smoothstep(.27,.81,t)*(1.-smoothstep(2.45,3.,t))
			daybreak.scale=Vector2.ONE*(1.06-.06*smoothstep(0.,1.19,t))
			return
		"intro":
			var segment:int=s.get("intro_index",0)
			var count:int=s.get("intro_count",10)
			var progress:float=s.get("intro_t",0.)
			glass.set_shader_parameter("seconds",t)
			glass.set_shader_parameter("splice",1.-smoothstep(.0,.047,progress))
			lamp.color.a=.65+.35*cos(t*5.)
			time_bar.size.x=(w-100.)*(float(segment)+progress)/count
			if segment!=_chapter:
				_chapter=segment
				_who=who
				_phrase=words
				_lead=s.get("hint","")
				meter.text="%02d / %02d"%[segment+1,count]
			if _phrase:
				note.text=_lead
				_message(_who,_phrase)
			else:
				note.text=""
				band.position.y=h-219.
				_message("交接备注",_lead)
			if _phrase:band.position.y=h-288.
			return
		"death":
			if lens:
				lens.update_frame(dt,false,0.,float(s.get("lips",0.)))
				lens.modulate.a=smoothstep(.12,.38,t)
				lens.rush(t)
			dark.color.a=maxf(.79*(1.-smoothstep(.0,.31,t)),smoothstep(1.73,2.,t))
			if words=="":
				words=_phrase
				who=_who
	_message(who if who else "楼道广播",words)
