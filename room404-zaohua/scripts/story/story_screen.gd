extends "res://scripts/story/story_pages.gd"
## All desktop and touch hit-test rectangles are produced by the same drawing pass.
var answering:=""
var aside:=""
# Used only when rendering the same scene as a movie. There is no
# alternate story state, animation clock or audio path in this mode.
var projection:=false
var aim:Dictionary={}
var camera_rect:=Rect2()
@onready var _reply:=preload("res://scripts/story/response_print.gd").new()

func _ready()->void:
	super()
	add_child(_reply)
	resized.connect(_refit)

func _refit()->void:
	# A resize can arrive between _process and the canvas draw, also while
	# paused. Invalidate the old hit map immediately, before the next input.
	hits.clear()
	nav.clear()
	hover=""
	armed=""
	pressed=""
	if game and is_inside_tree():
		surfaces.update(self,0.)
		_reply.refresh(self)
		queue_redraw()

func refresh(data,point:Dictionary,dt:float)->void:
	game=data
	s=data.s
	aim=point
	elapsed+=dt
	surfaces.update(self,dt)
	_reply.refresh(self)
	queue_redraw()

func _draw()->void:
	if not game or not size.x or not size.y:return
	fit()
	if size.x<size.y:
		shade(Rect2(0,0,w,h),1.)
		txt("请横过手机，回到四栋。",95.,h*.5-55.,51,GOLD,HEAVY,w-190.,1)
		return
	if register_page():return
	match s.mode:
		"intro":intro()
		"peek","table","audit","roll":exchange()
		"film":outcome()
		"receipt":return
		"shoes":
			ramp(Rect2(0,h*.45,w,h*.55),Color("08090800"),Color("050909fe"),true)
			txt(s.body,0.,h-223.,31,IVORY,SONG,w,1)
			button("turn_out","把鞋尖摆朝门外",Rect2(w*.5-159.,h-148.,367.,76.),34,GOLD)
		"sleep":
			if s.unfinished:_startled_awake()
			else:
				shade(Rect2(0,0,w,h),smoothstep(.0,.82,s.age))
				if s.age>.64:txt("清晨　07:00",0.,h*.5-27.,44,Color(GOLD,smoothstep(.67,1.2,s.age)),SONG,w,1)
		"breach":
			if s.visitor and s.page in ["talk","response"]:exchange()
			var t:float=s.age
			ramp(Rect2(0,0,w,h*.5),Color("71090982"),Color("71090900"),true)
			ramp(Rect2(0,h*.5,w,h*.5),Color("71090900"),Color("7b0a0a94"),true)
			if s.unfinished:
				rule(0.,h*.21,w,Color("99564d82"))
			elif not s.cut or not s.visitor or s.page=="mat":
				txt("〔禁忌〕" if s.cut else "监控中断",0,h*.43,69,RED,HEAVY,w,1)
			if t>.44:draw_rect(Rect2(0,roundf(h*.174),w,4.),Color("c8978577"))
			hits.clear()
			nav.clear()
	if not s.mode in ["menu","breach","intro","receipt","film"]:
		if s.medal_left>0. and s.mode not in ["table","peek"]:
			var n:=w-margin-384.
			var drop:=top+112. if s.mode in ["audit","roll"] else 2.
			ramp(Rect2(n-130.,drop,521.,73.),Color("0e0a0600"),Color("0e0a06ea"))
			txt("◆　"+s.medal,n,drop+19.,25,GOLD,HEAVY,380.,2)
		if s.toast_left>0. and (s.mode=="room" and not s.page or s.mode=="audit"):
			var yy:=h-111. if s.mode=="audit" else (h-227. if s.caption else h-161.)
			ramp(Rect2(w*.21,yy-10.,w*.29,58.),Color("07090a00"),Color("07090ac4"))
			ramp(Rect2(w*.5,yy-10.,w*.29,58.),Color("07090ac4"),Color("07090a00"))
			txt(s.toast,w*.21,yy,25,GOLD,SONG,w*.58,1)

func _vigilance(x:float,y:float,length:float)->void:
	var answer:bool=(s.mode=="peek" and s.page=="response") or (s.mode=="table" and s.page=="answer")
	var alarm:=RED if s.vigilance>=70 else GOLD
	var changed:bool=answer and s.vigilance!=s.change_from
	var limit:=length-171. if changed else length-96.
	txt("心理戒备",x,y+3.,29 if s.mobile else 26,IVORY,SONG,limit)
	var end:=x+length
	if changed:
		txt("%d%%"%s.change_from,end-166.,y+4.,26,DUST,SONG,65.,2)
		var tip:=Vector2(end-79.,y+24.)
		draw_line(tip-Vector2(15.,0.),tip,DUST,1.6,true)
		draw_polyline(PackedVector2Array([tip-Vector2(5.,5.),tip,tip-Vector2(5.,-5.)]),DUST,1.6,true)
	txt("%d%%"%s.vigilance,end-75.,y,30,alarm,HEAVY,75.,2)
	bar(x,y+52.,length,s.vigilance*.01,alarm)
	if changed:
		draw_rect(Rect2(x+length*s.change_from*.01-1.,y+49.,2.,12.),Color(DUST,.75))

func _reading(row:Array)->void:
	var id:String=row[0]
	var copy:String=row[1]
	var on:=focused(id)
	var px:=32 if s.mobile else 28
	var length:=clampf(measure(copy,px)+109.,208.,minf(333.,w*.22))
	var box:=Rect2(w-margin-length,h-top-157.,length,106.)
	if row.size()>2 and row[2]:
		var width:=w*.41-margin-35.
		prose(row[2],Rect2(w-margin-width,box.position.y-115.,width,98.),px,IVORY,7)
	region(id,box)
	var tint:=Bright if on else GOLD
	txt(copy,box.position.x,box.get_center().y-px*.68,px,tint,SONG,length-76.,2)
	var tip:=box.end-Vector2(14. if on else 22.,box.size.y*.5)
	draw_line(tip-Vector2(32.,0.),tip,tint,2.,true)
	draw_polyline(PackedVector2Array([tip-Vector2(10.,9.),tip,tip-Vector2(10.,-9.)]),tint,2.,true)
	if on:rule(box.position.x+25.,box.end.y-19.,length-42.,GOLD)

func exchange()->void:
	var eye:bool=s.mode in ["peek","breach"] and not s.visitor.is_empty()
	var audit:bool=s.mode in ["audit","roll"]
	var x:=w*.636 if eye else w*.59
	var r:=w-x-margin
	var y:=top+37.
	if eye and s.delay>0.:
		if s.hiding:
			shade(Rect2(0,0,w*.268,h),.966)
			shade(Rect2(w*.408,0,w*.592,h),.966)
		elif s.queued in ["still","dark"]:shade(Rect2(0,0,w,h),.62)
	ramp(Rect2(w*.422,0.,w*.229,h),Color("04090700"),Color("050b0be6"))
	shade(Rect2(w*.651,0.,w*.349,h),.90)
	ramp(Rect2(0.,0.,w,148.),Color("050704bf"),Color("05070400"),true)
	ramp(Rect2(0,h-371.,w,302.),Color("05070400"),Color("040708e6"),true)
	draw_rect(Rect2(0,h-69.,w,69.),Color("040708e6"))
	if eye:
		if s.monitor and camera_rect.has_area():region("zoom",Rect2(camera_rect.position/u,camera_rect.size/u),false)
		var frame:=Rect2(margin,y,160.,63.)
		Type.brackets(self,frame,16.,GOLD)
		draw_circle(frame.position+Vector2(28.,31.),8.,RED if s.monitor else Color("a0473c"))
		txt("监控",margin+54.,y+9.,32,IVORY,HEAVY)
		region("monitor",frame.grow(6.))
		if s.visit_time>0. and not s.reply and not (s.mode=="breach" and s.age>=.405):
			var cx:=w*.361
			var time_tone:Color=RED if s.visit_time<=3. else GOLD
			txt("%04.1f 秒"%s.visit_time,cx-144.,y-13.,44,time_tone,HEAVY,288.,1)
			bar(cx-144.,y+59.,288.,s.visit_time/maxf(.01,s.duration),time_tone)
		if s.delay>0.:
			txt("%.1f 秒"%s.delay,w*.34-127.,y-7.,39,GOLD,HEAVY,254.,1)
		if not s.delay:
			button("leave","暂离猫眼" if s.page=="response" else "离开猫眼",Rect2(w-margin-176.,y-4.,195.,78.),30)
		if s.page=="talk" and s.event!="guard" and s.mode!="breach" and s.delay<=0.:
			button("hear","再听一遍",Rect2(margin-14.,y+73.,195.,63.),27 if s.mobile else 22,DUST)
	else:
		txt(s.label,margin,y+11.,28,GOLD)
		if s.mode=="table":txt(s.clock,margin+310.,y+7.,33,IVORY)
	_vigilance(x,y,r-211. if eye else r)
	if s.mode=="breach" and s.age>=.46:
		ramp(Rect2(0,h*.68,w,h*.32),Color("07080800"),Color("070808cc"),true)
		return
	var text_w:=x-margin-58.
	var low:=h-top-88.
	var enlarged:bool=eye and s.monitor and camera_rect.end.y/u>low-171.
	if s.page=="talk" and not s.reply and s.cue:
		var cue_px:=28 if s.mobile else 24
		if enlarged:prose(s.cue,Rect2(x+11.,top+111.,r-22.,65.),cue_px,GOLD,4)
		else:txt(s.cue,margin+26.,low-174.,cue_px,GOLD,SONG,text_w-16.)
	var lead:bool=answering!="" and (s.page!="talk" or s.delay>0.)
	var comment:bool=aside!="" and s.page=="audit"
	var speaker:String="我" if lead or s.delay>0. else ("王桂兰" if comment else s.title)
	if audit:
		txt(speaker,margin+21.,low-171.,42,GOLD,HEAVY,text_w)
	else:
		var name_width:=camera_rect.position.x/u-margin-30. if enlarged else text_w
		txt("【"+speaker+"】",margin+12.,low-127.,31 if s.mobile else 28,GOLD,HEAVY,name_width)
	var sentence:String=answering if lead else (aside if comment else s.body)
	var area:=Rect2(margin+26.,low-78.,text_w,146.)
	if audit:area=Rect2(margin+26.,low-100.,text_w,181.)
	prose(sentence,area,35 if s.mobile else 31,IVORY,8)
	if _reply.visible:_reply.arrange(Rect2(x+9.,top+235.,r-18.,445.),u)
	if s.page=="response" and s.radio_left>0.:
		bar(x,top+190.,r*.84,1.-s.radio_left/(game.sheet.duration("station",B.CORRECTION)+.28),BLUE)
		txt("FM 87.5　　更正播报",x,top+141.,26,BLUE)
	if s.delay>0.:
		txt("屏息",x,h*.437,39,GOLD,HEAVY)
		return
	if not s.list:return
	var n:int=s.list.size()
	if s.toast_left>0. and s.mode in ["peek","table"] and s.toast!=s.body and s.toast!=s.dialogue:
		txt(s.toast,margin,top+189.,23,GOLD,SONG,x-margin-100.)
	if n==1 and s.page in ["response","answer","named","admit","keeper","last"]:
		_reading(s.list[0])
		return
	var count_rows:=mini(n,5)
	var spacing:=minf(165.,651./count_rows)
	var yy:float=top+179.+(651.-count_rows*spacing)*.43
	if n==1:yy=top+443.
	var body_px:=(29 if n<=3 else (28 if n==4 else 24))+(6 if s.mobile else 0)
	for row:Array in s.list:
		if row.size()>2:
			while body_px>20 and wrap_copy(row[2],r-52.,body_px).size()*(body_px+5)>spacing-50.:body_px-=1
	for i:int in n:
		var row:Array=s.list[i]
		var id:String=row[0]
		var region_box:=Rect2(x-24.,yy+i*spacing,r+29.,spacing-5.)
		var active:bool=row.size()<4 or row[3]
		var struck:bool=s.cut and s.picked==i
		var glow:=focused(id) or struck
		if active:region(id,region_box)
		if glow:
			ramp(region_box.grow(6.),Color("801b19aa" if struck else "7923217e"),Color("51151900"))
			diamond(Vector2(x-1.,region_box.position.y+36.),10.,Bright)
		var tx:=x+26.
		var label:String=row[1]
		var has_text:bool=row.size()>2 and row[2]!=""
		txt(("〔"+label+"〕") if has_text else label,tx,region_box.position.y+9.,(32 if n<=4 else 30)+(4 if s.mobile else 0),
			(Bright if glow else GOLD) if active else DUST,HEAVY,r-47.)
		if has_text:prose(row[2],Rect2(tx+9.,region_box.position.y+55.,r-52.,spacing-50.),body_px,IVORY if active else DUST,5)
		if struck:
			var a:=smoothstep(0.,.2,s.age)
			var tone:=Color("d13f34",a)
			var right:=w-margin-18.
			for j:int in 4:txt("〔禁忌〕"[j],right-(4-j)*(27.+6.*a),region_box.position.y+15.,28,tone,HEAVY)
			ramp(Rect2(x-18.,region_box.end.y-15.,r*smoothstep(.0,.4,s.age),10.),Color("b72f27ac"),Color("6f160f00"))
	if s.mobile and n>1 and armed:txt("再点确认",x,top+832.,23,DUST)

func _matte()->float:
	# Match a 2.18:1 gate on a TV, reserving space for the phone's safe area.
	var cap:=clampf((h-w/2.18)*.5,51.,92.+top)
	draw_rect(Rect2(0,0,w,cap),Color("030506"))
	draw_rect(Rect2(0,h-cap,w,cap),Color("030506"))
	return cap

func _subtitle(role:String,copy:String,cap:float,alpha:float)->void:
	if not copy or alpha<=.0:return
	var px:=36 if not s.mobile else 39
	var lines:=wrap_copy(copy,minf(w-2.*margin-82.,1216.),px,HEAVY)
	var y:=h-cap-27.-(px+10)*lines.size()
	ramp(Rect2(0.,y-91.,w,h-y+91.),Color("06090800"),Color("040404d5",.83*alpha),true)
	if role:
		txt(role,margin,y-36.,22,Color(GOLD,alpha),HEAVY,w-2.*margin,1)
	for line:String in lines:
		txt(line,margin,y,px,Color(IVORY,alpha),HEAVY,w-2.*margin,1)
		y+=px+10.

func _transport(action:String,copy:String,cap:float)->void:
	if projection:return
	var box:=Rect2(w-margin-199.,maxf(.0,(cap-74.)*.5),201.,74.)
	region(action,box)
	var active:=focused(action)
	var color:=Bright if active else Color("c8bcab")
	txt(copy,box.position.x,box.position.y+20.,24,color,SONG,160.,2)
	var tip:=Vector2(box.end.x-9.,box.get_center().y)
	draw_polyline(PackedVector2Array([tip-Vector2(9.,8.),tip,tip-Vector2(9.,-8.)]),color,2.,true)
	if active:rule(box.position.x+47.,box.end.y-9.,146.,GOLD)

func intro()->void:
	var t:float=s.age
	var cap:=_matte()
	var shot:String=s.intro_shot
	if shot=="landlady" and t>28.7 or shot=="room":
		var op:=smoothstep(28.69,29.1,t)*(1.-smoothstep(32.09,32.55,t))
		ramp(Rect2(w-574.-margin,cap,w,227.),Color("080a0900"),Color("050607",op))
		var pos:=w-margin-454.
		txt("转账成功" if s.balance==240 else "转账确认",pos,cap+32.,24,Color(GOLD,op),SONG,402.,2)
		txt("− ¥ 900.00",pos,cap+72.,47,Color(IVORY,op),HEAVY,402.,2)
		if s.balance==240:txt("余额　¥ 2.40",pos,cap+151.,29,Color(GOLD,op),SONG,402.,2)
	if shot=="tank" and t>13.45:
		var a:=smoothstep(13.45,13.84,t)*(1.-smoothstep(15.45,15.93,t))
		txt("幸 福 小 区　 ·　 四 栋",margin+48.,h-cap-172.,25,Color(GOLD,a),HEAVY)
		txt("月租三百元",margin+44.,h-cap-126.,55,Color(IVORY,a),HEAVY)
	elif s.caption and shot not in ["lane","tank","turn_page"]:
		# Split at the recorded breaths without retriggering the cast.
		var words:String=s.caption
		if shot in ["sign","button"]:
			if t<18.42:words="月租三百全城最低！"
			elif t<21.58:words="可老房子家电金贵，得押三个月，"
			else:words="九百块。"
		elif shot=="landlady":
			if t<25.49:words="试住七晚，半步别跨出这扇门。"
			elif t<27.89:words="周日六点五十五验好房，"
			else:words="九百块一分不少退你。"
		elif shot=="door" and t>54.:
			words="等一下。" if t<55.57 else "还少一个。"
			if t>57.18:words=""
		if words:_subtitle(s.speaker,words,cap,1.)
	if t>1.:_transport("skip","进入房间" if not s.replay else "返回",cap)
	if t<.4:shade(Rect2(0,0,w,h),1.-smoothstep(0.,.4,t))
	if t>=5.62 and t<6.12:shade(Rect2(0,0,w,h),smoothstep(5.62,5.74,t)*(1.-smoothstep(5.96,6.12,t)))
	if t>=64.22:shade(Rect2(0,0,w,h),smoothstep(64.22,65.,t))

func outcome()->void:
	var idx:=Films.number(s)
	var cap:=_matte()
	var t:float=s.age
	var ep:bool=s.ep>0
	var tail:float=s.end_duration-2.5
	var a:=smoothstep(tail,tail+.48,t)
	var line:=Films.caption(idx,t,game.sheet.voices)
	if not line.is_empty():
		var op:=smoothstep(line[2],line[2]+.09,t)*(1.-smoothstep(line[3]-.097,line[3],t))
		_subtitle(line[0],line[1],cap,op)
	if ep and t<2.6:
		txt(s.title,margin+22.,cap+33.,30,Color(IVORY,1.-smoothstep(1.9,2.6,t)),HEAVY)
	if a>0. and (not ep or s.ep==3):
		var x:=margin+37.
		var y:=h-cap-192.+18.*(1.-a)
		ramp(Rect2(0.,y-138.,w,330.),Color("03050500"),Color("040504",a*.81),true)
		var heading:String=s.title if not ep else "四栋，一个都不少"
		txt(s.label,x+3.,y,23,Color(GOLD,a),SONG)
		txt(heading,x,y+41.,56,Color(IVORY,a),HEAVY)
		var end_x:=x+measure(heading,56,HEAVY)+22.
		if not ep:
			stamp(B.ENDINGS[s.end_no][0],end_x,y+46.,25,Color(GOLD if s.end_no<=3 else RED,a))
			var detail:="作证　%d 人　　 退押　¥ %.2f"%[game.Court.witnesses(game).size(),900. if s.end_no<=3 else 0.]
			if s.replay or projection:detail="退租记录　/　幸福小区四栋"
			txt(detail,x+4.,y+132.,22,Color(GOLD,a),SONG)
	if t>.84:_transport("forward",s.list[0][1],cap)
	if t<.36:shade(Rect2(0,0,w,h),1.-smoothstep(0.,.36,t))
	if (s.full and s.ep<3) or projection:
		shade(Rect2(0,0,w,h),smoothstep(s.end_duration-.47,s.end_duration,t))

func _startled_awake()->void:
	var lids:=smoothstep(.0,.43,s.age)*(1.-smoothstep(.54,.86,s.age))
	var fall:=.51*h*lids
	var fringe:=.17*h
	shade(Rect2(0.,0.,w,fall),1.)
	shade(Rect2(0.,h-fall,w,fall),1.)
	ramp(Rect2(0.,fall,w,fringe),Color("080909ee"),Color("08090900"),true)
	ramp(Rect2(0.,h-fall-fringe,w,fringe),Color("08090900"),Color("080909ee"),true)
	var dt:float=s.age-game.Rest.IMPACT
	if dt>=0. and dt<.11:draw_rect(Rect2(0.,0.,w,h),Color("ccefd6",.23*(1.-dt/.11)))
