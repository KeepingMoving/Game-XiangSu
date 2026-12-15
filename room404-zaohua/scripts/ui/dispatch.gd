extends Control
## Field overlay. Rendering is independent of the simulation clock.
const Print := preload("res://room404/ui/print_shop.gd")
const FontBase := Print.BASE
const SEGMENTS := [63,6,91,79,102,109,125,7,127,111]
const Ink:=preload("res://scripts/ui/ink.gd")
const Mini:=preload("res://scripts/ui/pocket_art.gd")
const Pocket:=preload("res://scripts/lease/inventory.gd")
const GOLD:=Color("f4cf81")
const VELLUM:=Color("ffecc8")
const ACCENT:=Color("b8deba")
var art:Mini
var a:Ink
var _touch:=false
var _pressed:Dictionary={}
const Enamel:=preload("res://scripts/ui/tenant_badge.gd")
var _badge:Enamel
var _speaker:Control
var _reply:Label
var _name:Label
var _last_words:=""
var _wave:Control
var _slot_lift:=[0.,0.,0.,0.]
var _positions:Array[Vector2]=[]
var _pane_w:=0.
const GREEN := Color("A4F6C5")
const WARN := Color("FF785E")
const DARK := Color("13251FEA")
var p: Print
var _state: Dictionary
var _tick := 0.
var _cooldown := 0.
var _hurt := 0.
var _hp := 300
var _current := ""
var buttons: Dictionary = {}

func _has_checklist()->bool:
	return true

func setup(printer:Print,touch:bool)->void:
	p=printer
	a=Ink.new(p)
	_touch=touch
	art=Mini.new(self)
	var w:=size.x
	var h:=size.y
	var step:=158. if touch else 123.
	for i:int in 4:
		var mid:=Vector2(w*.5+step*(i-1.5),h-(117. if touch else 90.))
		_positions.append(mid)
		if touch: _add(Rect2(mid-Vector2(step*.5,100.),Vector2(step,200.)),"slot_"+str(i))
	if touch:
		_add(Rect2(w-391,22,205,132),"book")
		_add(Rect2(w-184,22,147,132),"pause")
		if _has_checklist():_add(Rect2(25,136,237,125),"jobs")
		_add(Rect2(w-288,h-636,266,266),"jump")
		_add(Rect2(w-574,h-287,273,273),"fire_down")
		_add(Rect2(w-303,h-361,282,282),"use")
	_pane_w=minf(1136.,w-(1189. if touch else 680.))
	_speaker=p.layer(self,Rect2((w-_pane_w)*.5 if touch else 58.,h-(454. if touch else 397.),_pane_w,172))
	_speaker.draw.connect(_draw_caption)
	var narrow:=_pane_w<817.
	var indent:=36. if narrow else 178.
	_badge=Enamel.new()
	p.place(_badge,_speaker,Rect2(25,25,122,122))
	_badge.visible=not narrow
	_wave=p.layer(_speaker,Rect2(_pane_w-92,24,51,44))
	_wave.draw.connect(_draw_voice)
	_name=a.label(_speaker,Rect2(indent,4,_pane_w-indent-110,64),"",34,ACCENT,true)
	_reply=a.label(_speaker,Rect2(indent,54,_pane_w-indent-32,111),"",39,VELLUM,false,0,true)
	_speaker.hide()

func _draw_voice()->void:
	for j:int in 8:
		var h:float=4.+(8.+24.*float(_state.get("lips",0.)))*absf(sin(_tick*10.+float(j*j)))*(.43+.57*sin(PI*j/8.))
		_wave.draw_rect(Rect2(6*j,15.-h*.5,4,h),_badge.accent)

func _draw_caption()->void:
	var w:=_pane_w
	var h:=172.
	var tone:=_badge.accent
	var shape:=PackedVector2Array([Vector2(0,17),Vector2(17,0),Vector2(w-17,0),Vector2(w,17),Vector2(w,h-17),Vector2(w-17,h),Vector2(17,h),Vector2(0,h-17),Vector2(0,17)])
	_speaker.draw_colored_polygon(shape,Color("101e1cf3"))
	_speaker.draw_polyline(shape,Color("0e120df3"),9.,true)
	_speaker.draw_polyline(shape,tone,2.,true)
	_speaker.draw_line(Vector2(0,31),Vector2(0,h-32),tone,8.)
	if _badge.visible:_speaker.draw_line(Vector2(162,22),Vector2(162,149),Color(tone,.26),2.)

func _add(rect:Rect2,id:String)->void:
	var b:=p.layer(self,rect)
	b.name=id
	buttons[id]=b

func at(point:Vector2)->String:
	for id:String in buttons:
		var b:Control=buttons[id]
		if b.visible and Rect2(Vector2.ZERO,b.size).has_point(b.get_global_transform_with_canvas().affine_inverse()*point): return id
	return ""

func highlight(id:String,down:bool)->void:
	_pressed[id]=down

func update_frame(s:Dictionary,dt:float)->void:
	_state=s
	_tick+=dt
	_cooldown-=dt
	_hurt=maxf(0.,_hurt-dt)
	var fight:bool=s.get("panel","")=="boss"
	if fight:
		var deposit:=int(s.get("boss",{}).get("deposit",300))
		if deposit<_hp:_hurt=.55
		_hp=deposit
	if _touch:
		if "jobs" in buttons:buttons.jobs.visible=not fight
		buttons.jump.visible=not s.hiding
		buttons.fire_down.visible=not s.hiding
	_current=str(s.get("prompt",""))
	var words:String=s.get("caption","")
	if not words and fight: words=s.boss.get("hint","")
	if not words: words=s.get("hint","")
	var who:String=s.get("speaker","")
	if fight and s.get("corridor_line",""):
		words=s.corridor_line
		who={"landlady":"王大妈","elder":"陈大爷","aunt":"王阿姨","bed":"床底老哥","tv":"卡顿姐","liu":"小刘"}.get(s.audible,who)
	if fight and not who and words:
		var split:=words.find("：")
		if split>0 and split<=6:
			who=words.left(split)
			words=words.substr(split+1)
		elif words.contains("老娘") or words.begins_with("扣款"):who="王大妈"
		elif words.contains("老弟"):who="床底老哥"
		elif words.contains("盘了三十年"):who="陈大爷"
		else:who="我"
	var cap_key:=who+"#"+words
	if cap_key!=_last_words:
		_last_words=cap_key
		_speaker.visible=not words.is_empty()
		if _speaker.visible:
			_name.text=who if who else ("楼道广播" if fight else "我")
			_badge.portray(_name.text)
			_name.add_theme_color_override("font_color",_badge.accent)
			_speaker.queue_redraw()
			Ink.caption(_reply,words,39)
			Ink.slide(_reply,Vector2(0,10),.126)
	if _speaker.visible:
		_wave.visible=not str(s.get("audible","")).is_empty()
		if _wave.visible:_wave.queue_redraw()
	for i:int in 4:
		_slot_lift[i]=move_toward(_slot_lift[i],1. if i==s.get("selected",0) else .0,dt*10.)
	if _cooldown<=0.:
		queue_redraw()
		_cooldown=.026

func _box(r:Rect2, edge:Color=Color("849476"), base:Color=DARK) -> void:
	var drop := r
	drop.position.y += 5.
	draw_rect(drop.grow_individual(-6,0,-6,0),Color("00000067"))
	for i in 2:
		var border := r.grow(-3*i)
		var ink := edge if i==0 else base
		draw_rect(border.grow_individual(0,-7,0,-7),ink)
		draw_rect(Rect2(border.position+Vector2(7,0),Vector2(border.size.x-14,7)),ink)
		draw_rect(Rect2(border.position+Vector2(7,border.size.y-7),Vector2(border.size.x-14,7)),ink)

func _line(r:Rect2, caption:String, px:int, colour:Color=Print.MILK, outline:bool=false) -> void:
	if not caption: return
	var n := px
	while n>17 and p.bold.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x>r.size.x:
		n -= 1
	var at_xy := Vector2(r.position.x,r.get_center().y+(p.bold.get_ascent(n)-p.bold.get_descent(n))*.5)
	if outline: draw_string_outline(p.bold,at_xy,caption,HORIZONTAL_ALIGNMENT_CENTER,r.size.x,n,8,Color("0F1314EA"))
	draw_string(p.bold,at_xy,caption,HORIZONTAL_ALIGNMENT_CENTER,r.size.x,n,colour)

func _clock(x:float,y:float,stamp:String) -> void:
	for c: String in stamp:
		if c==":":
			for h: int in [10,32]:
				draw_rect(Rect2(x,y+h,6,6),p.GOLD)
			x+=12.
			continue
		var bars := [Rect2(3,0,20,5),Rect2(22,4,5,16),Rect2(22,24,5,16),Rect2(3,39,20,5),Rect2(0,24,5,16),Rect2(0,4,5,16),Rect2(3,20,20,5)]
		for i in bars.size():
			var rect: Rect2 = bars[i]
			rect.position += Vector2(x,y)
			draw_rect(rect,p.GOLD if SEGMENTS[int(c)] & (1<<i) else Color("FFD77D19"))
		x+=35.

func _draw() -> void:
	if _state.is_empty(): return
	var s := _state
	var w := size.x
	var h := size.y
	var touch := bool(s.get("mobile",false))
	var fight:bool = s.get("panel","")=="boss"
	if s.get("hiding",false):
		draw_rect(Rect2(Vector2.ZERO,size),Color("06150A88"))
		for i in 9:
			var cy := (i-.3)*h/8. + 5.*sin(_tick*2.)
			draw_rect(Rect2(0,cy-h/21.,w,h/10.5),Color("070C0E"))
			draw_rect(Rect2(0,cy-h/21.,w,4),Color("39484A"))
	elif _hurt>0.:
		draw_rect(Rect2(Vector2.ZERO,size),Color(.84,.13,.06,_hurt*.26))
	if s.get("mood","")=="eerie":
		for k in 8:
			draw_rect(Rect2(Vector2.ZERO,size).grow(-14.*k), Color(.02,.07,.08,.099-.011*k),false,27.)
	_header(s)
	if fight:_boss(s,w,h)
	else:_alerts(s,w)
	_pockets(s)
	if _touch:_touch_controls(s)
	var center:=size*.5
	if s.get("steam","") and s.get("aim_item","")==s.steam and s.get("hold",0.)<=0.:return
	if not s.get("hiding",false):
		draw_circle(center,6.5,Color("1d1811cf"))
		draw_circle(center,3.8,Color("fffbe5"))
		if _current: draw_arc(center,15.+sin(_tick*3.),.0,TAU,32,Color("ffffdf"),2.3,true)
		var percent:float=s.get("hold",0.)
		if percent>0.:
			draw_arc(center,32.,.0,TAU,40,Color("1b1e18cd"),8.,true)
			draw_arc(center,32.,-PI*.5,-PI*.5+TAU*percent,38,GOLD,6.,true)
		if _current and percent<=0 and not touch:
			var verb:=_current
			var len_px:=Ink.SANS.get_string_size(verb,0,-1,32).x
			var r:=Rect2(center.x-.5*(len_px+106.),center.y+45.,len_px+106.,67.)
			_box(r,Color("665b46a9"),Color("101813d9"))
			draw_rect(Rect2(r.position+Vector2(13,11),Vector2(47,45)),VELLUM,false,2.)
			_line(Rect2(r.position+Vector2(12,6),Vector2(49,51)),"E",32,VELLUM)
			_line(Rect2(r.position+Vector2(70,0),Vector2(len_px+16,65)),verb,32,VELLUM)
		var operation:String=s.get("verb","")
		var where:String=s.get("aim_item","")
		if operation and not touch and not _speaker.visible and (s.get("story",false) or (s.get("hand","tool") not in ["tool",""] and (where or s.hand=="dumpling"))):
			var title:String="左键  "+operation
			if s.get("hold_seconds",0.)>0.: title="按住左键  "+operation.trim_prefix("长按")
			_line(Rect2(center.x-223,center.y+121 if _current else center.y+55,446,53),title,31,VELLUM,true)
	else:
		_line(Rect2(center.x-224,center.y+39,448,65),"离开衣柜" if touch else "E   离开衣柜",33,VELLUM,true)

func _header(s:Dictionary)->void:
	var w:=size.x
	var x:=41.
	var y:=36.
	var r:=Rect2(x,y,323,80)
	_box(r,Color("735638"),Color("191714ef"))
	_box(r.grow(-4),Color("be9b66"),Color("14231fee"))
	for k:int in range(10,71,4):draw_line(Vector2(x+12,y+k),Vector2(x+310,y+k),Color("85744d1e"),1.)
	_line(Rect2(x+13,y,124,80),"第%d晚"%int(s.get("night",1)),35,GOLD)
	draw_line(Vector2(x+146,y+19),Vector2(x+146,y+60),Color("786145"),2.)
	_clock(x+161.,y+17.,str(s.get("clock","00:00")))
	if s.panel!="boss" and _has_checklist():
		var job_rect:=Rect2(44,131 if not _touch else 153,181 if not _touch else 206,52 if not _touch else 76)
		_box(job_rect,Color("f7db9e"),Color("ecd39f"))
		var txt:String=("" if _touch else "R   ")+("查房单" if s.night==7 else "杂活单")
		_line(job_rect,txt,32 if _touch else 29,Color("533423"))
		if s.get("ready",false):draw_polyline(PackedVector2Array([Vector2(job_rect.end.x-44,job_rect.get_center().y-1),Vector2(job_rect.end.x-31,job_rect.get_center().y+9),Vector2(job_rect.end.x-19,job_rect.get_center().y-14)]),Color("af2e1a"),6.,true)
	var book:=Rect2(w-372 if _touch else w-236,37,178 if _touch else 194,97 if _touch else 69)
	_box(book,Color("9d8660bd"),Color("18231fe9"))
	_line(book,"手账" if _touch else "Tab   手账",38 if _touch else 29,VELLUM)
	var f:=float(s.get("note_flash",0.))
	var corner:=book.position+Vector2(book.size.x,0)
	var tone:=Color("fff4a3") if f>0. and sin(18.*f)>.0 else Color("b19064")
	var extent:=21.+f*15.
	draw_colored_polygon(PackedVector2Array([corner,corner-Vector2(extent,0),corner+Vector2(0,extent)]),tone)
	if _touch:
		var pause:=Rect2(w-169,37,119,97)
		_box(pause,Color("9d8660bd"),Color("16211be5"))
		for j:int in 2:draw_rect(Rect2(pause.get_center()+Vector2(-17+23*j,-18),Vector2(11,36)),VELLUM)

func _pockets(s:Dictionary)->void:
	var slots:Array=s.get("slots",Pocket.START)
	var j:int=int(s.get("selected",0))
	for i:int in 4:
		var lift:float=smoothstep(0.,1.,_slot_lift[i])
		var middle:Vector2=_positions[i]-Vector2(0,lift*13.)
		var side:float=133. if _touch else 102.
		var r:=Rect2(middle-Vector2.ONE*side*.5,Vector2.ONE*side)
		_box(r.grow(5.),Color("170e0cb3"),Color("1e1713ed"))
		_box(r,Color("907657").lerp(GOLD,lift),Color("211e19c9").lerp(Color("355b4a"),lift))
		var item:String=slots[i]
		if item:
			art.draw(item,middle+Vector2(1.,2.),side*.75,-.08 if item in ["tool","thermos"] else .12)
			if item=="tool" and s.get("story",false):
				var uses:int=s.f.get("tool_uses",0)
				_line(Rect2(r.end-Vector2(side*.64,side*.37),Vector2(side*.65,side*.39)),"%d次"%uses,31 if _touch else 26,GOLD,true)
			else:
				var count:int=s.items.get(item,0)
				if count>1:_line(Rect2(middle+Vector2(side*.123,side*.14),Vector2(side*.41,side*.38)),"×"+str(count),25,VELLUM,true)
		else: draw_rect(Rect2(middle-Vector2(12,2),Vector2(24,4)),Color("9e8b724d"))
		if not _touch:
			draw_rect(Rect2(r.position-Vector2(3,3),Vector2(30,33)),Color("15201ce8"))
			_line(Rect2(r.position-Vector2(3,3),Vector2(31,32)),str(i+1),23,GOLD if i==j else Color("ceba95"))
		if lift>.05:
			draw_rect(Rect2(middle+Vector2(-.35*side,.5*side),Vector2(.7*side,5.)),GOLD)
			if item and (item!="tool" or _touch):
				_line(Rect2(middle.x-112,middle.y-side*.5-58,224,51),s.get("item_names",Pocket.NAMES).get(item,Pocket.NAMES[item]),30 if _touch else 27,VELLUM,true)

func _touch_controls(s:Dictionary)->void:
	for id:String in ["jump","fire_down","use"]:
		var b:Control=buttons[id]
		if not b.visible:continue
		var light:bool=_pressed.get(id,false)
		var c:=b.position+b.size*.5
		var r:float=b.size.x*(.425 if light else .47)
		var edge:=GOLD if light or (_current and id=="use") else Color("efe3c797")
		var fill:=Color("812f23b4") if id=="fire_down" else Color("234339b4")
		if id=="jump":fill=Color("222b27a5")
		draw_circle(c,r+3.,Color("15181478"))
		draw_circle(c,r,fill.lightened(.16 if light else .0))
		draw_arc(c,r-4,.0,TAU,42,edge,4.,true)
		draw_arc(c,r-12,3.44,5.91,22,Color("fff2d93a"),4.,true)
		var word:String="跳" if id=="jump" else ((s.get("verb","") if s.get("verb","") else "使用") if id=="fire_down" else (_current if _current else "交互"))
		if id=="fire_down" and s.get("hold_seconds",0.)>0.:
			word=word.trim_prefix("长按")
			_line(Rect2(c-Vector2(r*.76,64),Vector2(r*1.52,47)),"长按",30,GOLD,true)
			c.y+=24.
		_line(Rect2(c-Vector2(r*.84,38.),Vector2(r*1.68,76)),word,41,VELLUM,true)

func _alerts(s:Dictionary,w:float)->void:
	var texts:Array[String]=[]
	var left:=100.
	if s.visit_time>0:
		left=minf(left,s.visit_time)
		var word:String=s.get("hazard","敲门声") if s.get("defense","") else "敲门声"
		var value:float=s.visit_time
		if s.hide_time>0 and s.hide_time<5.: word="屏息";value=s.hide_time
		texts.append("%s  %04.1f"%[word,value])
	if s.overload>0:
		left=minf(left,s.overload)
		texts.append("电表过载  %04.1f"%s.overload)
	for tag:String in s.get("ghost_time",{}):
		var value:float=s.ghost_time[tag]
		if value<=0:continue
		left=minf(left,value)
		texts.append("%s  %04.1f"%[{"tv":"电视","bed":"床底","mirror":"镜面"}[tag],value])
	if s.get("ringing",0)>0:texts.append("铃声  %04.1f"%s.ringing)
	if texts:
		var tone:=WARN if left<=5. else GOLD
		var wid:=minf(w-821.,300.*texts.size()+68.)
		var r:=Rect2((w-wid)*.5,42,wid,72)
		_box(r,tone,Color("3c1714eb") if left<=5. else Color("211b13e5"))
		_line(r.grow(-11),"   /   ".join(texts),35,tone)
		_direction(float(s.get("bearing",0)),str(s.get("hazard","")),tone)
		if left<=5.:
			var edge:=Color("bf2820")
			edge.a=.05+.071*absf(sin(_tick*6.))
			for j:int in 5:draw_rect(Rect2(Vector2.ZERO,size).grow(-8*j),edge,false,12.)

func _direction(angle:float,title:String,tone:Color,ally:bool=false) -> void:
	if not title: return
	var direct := Vector2(sin(angle),-cos(angle))
	var center := size*.5+direct*Vector2(size.x*.351,size.y*(.209 if direct.y>0 else .229))
	if ally: center = size*.5+direct*Vector2(size.x*.27,size.y*.14)
	var tip := center+direct*(31.+4.*sin(_tick*5.))
	var side := direct.orthogonal()*15.
	var points := PackedVector2Array([tip-direct*17.+side,tip,tip-direct*17.-side])
	draw_polyline(points,Color("211916D7"),12.,true)
	draw_polyline(points,tone,6.,true)
	var glyph:=center-direct*10.
	draw_circle(glyph,23.,Color("19151BF1"))
	draw_arc(glyph,21.,.0,TAU,24,tone,2.)
	if ally:
		var star:=PackedVector2Array()
		for i in 10:
			star.append(glyph+Vector2.UP.rotated(PI*.2*i)*(16. if i%2==0 else 7.))
		draw_colored_polygon(star,tone)
	elif title.contains("电") or title.contains("过载"):
		draw_colored_polygon(PackedVector2Array([glyph+Vector2(4,-16),glyph+Vector2(-10,2),glyph+Vector2(-2,2),glyph+Vector2(-5,15),glyph+Vector2(11,-2),glyph+Vector2(3,-2)]),tone)
	elif title.contains("床"):
		draw_rect(Rect2(glyph-Vector2(10,2),Vector2(21,14)),tone)
		for i in 4: draw_rect(Rect2(glyph+Vector2(-10+i*6,-10-i%3*2),Vector2(4,13)),tone)
	elif title.contains("门"):
		draw_arc(glyph-Vector2(0,3),8,PI,TAU,12,tone,4.)
		draw_rect(Rect2(glyph+Vector2(-11,-3),Vector2(22,15)),tone)
		draw_rect(Rect2(glyph+Vector2(-2,2),Vector2(4,6)),DARK)
	else:
		_line(Rect2(glyph-Vector2(16,19),Vector2(32,38)),"!",28,tone)
	var text_at:=glyph+Vector2(0,37. if direct.y<0 else -37.)
	_line(Rect2(text_at-Vector2(96,26),Vector2(192,52)),title,29,tone,true)

func _boss(s:Dictionary,w:float,h:float) -> void:
	var b:Dictionary=s.get("boss",{})
	var phase:=int(b.get("phase",1))
	var width:=minf(994.,w-843.)
	var x:=(w-width)*.5
	var edge:=GOLD if b.get("gold",false) else Color("cd925e")
	var room:=Rect2(x,30,width,133)
	var time_left:float=b.get("timer",0.)
	var urgent:bool=(phase==3 and time_left<=6.) or s.get("overload",0.)>0.
	if urgent:edge=WARN
	_box(room,edge,Color("191e19f1"))
	_box(Rect2(x+8,38,113,116),Color("dcaa7a"),Color("8f291c"))
	_line(Rect2(x+12,42,104,104),["","查表","查账","验房"][phase],36,VELLUM)
	var message:String=b.get("clause","")
	var goal:String=b.get("objective","")
	if s.get("overload",0.)>0.:message="电表过载    %04.1f 秒"%s.overload
	_line(Rect2(x+133,37,width-321,53),message,33,WARN if urgent else GOLD)
	_line(Rect2(x+133,89,width-321,58),goal,36,VELLUM)
	var mark:=x+width-175.
	draw_line(Vector2(mark,52),Vector2(mark,139),Color("d9b17169"),3.)
	_line(Rect2(mark+9,46,149,48),"封印  %d/3"%int(b.get("seals",0)) if phase==3 else ["","电表箱","铁算盘"][phase],28,Color("d5c4aa"))
	var points:int=b.get("shield",0)
	var value:="%.1f 秒"%time_left if phase==3 else str(points)
	_line(Rect2(mark+9,86,149,64),value,38,WARN if urgent else VELLUM)
	var bar:=Rect2(x+12,161,width-24,9)
	draw_rect(bar,Color("141107bf"))
	var max_seconds:=33.6 if s.get("mobile",false) else 28.
	bar.size.x*=clampf(time_left/max_seconds if phase==3 else float(points)/(100. if phase==1 else 120.),0.,1.)
	draw_rect(bar,edge)
	var angle:float=s.get("bearing",0.)
	if absf(angle)>.7:_direction(angle,"房东",WARN)
	var help:float=s.get("ally_bearing",0.)
	if absf(help)>.77 and absf(angle_difference(angle,help))>.29:
		_direction(help,str(s.get("ally_label","")),GOLD,true)
	_balance()
	if b.get("stickers",false):
		for side:int in [-1,1]:
			draw_set_transform(Vector2(w*.5+side*w*.318,h*.362),.204*side)
			_box(Rect2(-133,-60,266,119),Color("dec390"),Color("f8deae"))
			draw_rect(Rect2(-118,-47,236,93),Ink.RED,false,4.)
			_line(Rect2(-111,-44,222,88),"违 约 ！",50,Ink.RED)
			draw_set_transform(Vector2.ZERO)

func _balance()->void:
	var frame:=Rect2(42,130,322,154)
	_box(frame,Color("9b7653"),Color("1c1914e5"))
	_line(Rect2(57,140,139,50),"押金余额",29,VELLUM)
	_line(Rect2(200,134,143,58),"¥ %d"%_hp,36,GOLD)
	for i:int in 3:
		var full:=i*100<_hp
		var center:=Vector2(101+102*i,231)
		if not full:
			draw_rect(Rect2(center-Vector2(47,30),Vector2(94,61)),Color("705f49"),false,2.)
		var offset:=Vector2.ZERO
		var angle:=0.
		var alpha:=1.
		if i*100==_hp and _hurt>0.:
			var age:=1.-_hurt/.55
			offset=Vector2(107.*age,-127.*age+47.*age*age)
			angle=.447*age
			alpha=1.-smoothstep(.3,1.,age)
			full=true
		if not full:continue
		draw_set_transform(center+offset,angle)
		draw_rect(Rect2(-46,-28,93,58),Color("f4b29a",alpha))
		draw_rect(Rect2(-43,-25,87,52),Color("a73728",alpha))
		draw_rect(Rect2(-39,-21,79,44),Color("ffcf9f",alpha),false,1.8)
		draw_arc(Vector2(0,1),20,0.,TAU,26,Color("e79675",alpha*.6),2.4,true)
		_line(Rect2(-43,-28,86,57),"100",25,Color("ffebc5",alpha))
		draw_set_transform(Vector2.ZERO)
