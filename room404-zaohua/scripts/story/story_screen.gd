extends "res://scripts/story/story_pages.gd"
## All desktop and touch hit-test rectangles are produced by the same drawing pass.
var answering:=""
var options_open:=false
var ending_time:=0.
var aim:Dictionary={}
var camera_rect:=Rect2()

func refresh(data,point:Dictionary,dt:float)->void:
	game=data
	s=data.s
	aim=point
	elapsed+=dt
	queue_redraw()

func _draw()->void:
	if not game or not size.x or not size.y:return
	fit()
	if size.x<size.y:
		shade(Rect2(0,0,w,h),1.)
		txt("请横过手机，回到四栋。",95.,h*.5-55.,51,GOLD,HEAVY,w-190.,1)
		return
	if options_open:settings(s.paused);return
	if s.paused:paused_page();return
	match s.mode:
		"menu":
			if s.page=="dossier":dossier()
			elif s.page:sheet()
			else:title_page()
		"intro":intro()
		"room":
			if s.page:sheet()
			else:field()
		"peek","table","audit","roll":exchange()
		"film":outcome()
		"receipt":return
		"shoes":
			ramp(Rect2(0,h*.45,w,h*.55),Color("08090800"),Color("050909fe"),true)
			txt(s.body,0.,h-223.,31,IVORY,SONG,w,1)
			button("turn_out","把鞋尖摆朝门外",Rect2(w*.5-159.,h-148.,367.,76.),34,GOLD)
		"sleep":
			shade(Rect2(0,0,w,h),smoothstep(.0,.82,s.age))
			if s.age>.64:txt("清晨　07:00",0.,h*.5-27.,44,Color(GOLD,smoothstep(.67,1.2,s.age)),SONG,w,1)
		"breach":
			if s.visitor and s.page in ["talk","response"]:exchange()
			elif s.page=="mat":sheet()
			var t:float=s.age
			ramp(Rect2(0,0,w,h*.5),Color("71090982"),Color("71090900"),true)
			ramp(Rect2(0,h*.5,w,h*.5),Color("71090900"),Color("7b0a0a94"),true)
			if not s.cut or not s.visitor or s.page=="mat":
				txt("〔禁忌〕" if s.cut else "监控中断",0,h*.43,69,RED,HEAVY,w,1)
			if t>.44:draw_rect(Rect2(0,roundf(h*.174),w,4.),Color("c8978577"))
			hits.clear()
			nav.clear()
	if not s.mode in ["menu","breach","intro","receipt"]:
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

func field()->void:
	var mobile:bool=s.mobile
	ramp(Rect2(0,0,w,172.),Color("030504b7"),Color("03050400"),true)
	ramp(Rect2(0,h-203.,w,203.),Color("03050400"),Color("030504c6"),true)
	var x:=margin
	txt("第%s夜"%"一二三四五六七"[s.night-1],x,36.,34,GOLD,HEAVY)
	rule(x,95.,249.)
	txt(s.clock,x+137.,32.,38,IVORY)
	txt(B.NIGHTS[s.night][0]+"　/　"+B.NIGHTS[s.night][3],x,111.,21,IVORY)
	if s.event=="drama":
		txt("二台　/　%03d 秒"%ceili(s.ad_left) if s.ad_left>0. else "把视线从电视移开",w*.5-221.,45.,33,RED,HEAVY,442.,1)
		bar(w*.5-127.,112.,254.,s.ad_left/119.,RED)
	elif s.event!="":
		var word:="门外有人" if s.visitor else "床底有动静"
		if s.event=="double":word="门外有人　·　墙机在响"
		txt(word,w*.5-250.,42.,34,Color("f6ba89"),HEAVY,500.,1)
		if s.visited and s.visit_time>0.:txt("%.1f 秒"%s.visit_time,w*.5-123.,92.,27,RED,SONG,246.,1)
	elif s.night<7 and not s.medal_left:
		txt(game.Room.goal(s),w-margin-562.,41.,25,IVORY,SONG,530.,2)
	if s.hiding:
		shade(Rect2(0,0,w*.416,h),.955)
		shade(Rect2(w*.583,0,w*.417,h),.955)
	var center:=Vector2(w*.5,h*.5)
	draw_circle(center,5.1,Color("080d0e8e"))
	draw_circle(center,3.1,GOLD if s.prompt else IVORY)
	if s.snow_exposure>0.:
		draw_arc(center,37.,-PI*.5,-PI*.5+TAU*s.snow_exposure/3.,56,RED,5.,true)
		txt("别回头",center.x-106,center.y+59.,23,RED,HEAVY,212.,1)
	if s.hold>0.:draw_arc(center,22.,-PI*.5,-PI*.5+TAU*s.hold,46,GOLD,4.,true)
	var verb:String=s.verb
	if s.prompt or s.hiding:
		var act:String="离开衣柜" if s.hiding else s.prompt
		var yy:=center.y+48.
		ramp(Rect2(center.x-260.,yy-6.,260.,57.),Color("07080800"),Color("0708089e"))
		ramp(Rect2(center.x,yy-6.,260.,57.),Color("0708089e"),Color("07080800"))
		txt(("" if mobile else "E　")+act,center.x-284.,yy,27,IVORY,HEAVY,568.,1)
	if verb:txt(("" if mobile else "左键　")+verb,center.x-236.,center.y+101.,24,Bright,SONG,472.,1)
	for i:int in 4:
		var xx:=x+i*(154. if not mobile else 168.)
		var l:float=149. if not mobile else 162.
		var yy:=h-84.
		var item:String=s.slots[i]
		var on:bool=i==s.selected
		if on:
			ramp(Rect2(xx-9.,yy-15.,l,64.),Color("1c1510d9"),Color("1216141a"))
			rule(xx,yy-15.,l-12.,GOLD)
		var label:String=s.item_names.get(item,"空")
		if item and s.items.get(item,0)>1:label+="×"+str(s.items[item])
		txt("%d "%(i+1)+label,xx,yy,23 if not mobile else 27,GOLD if on else DUST,HEAVY,l-13.)
		if mobile:region("slot_"+str(i),Rect2(xx-7.,yy-36.,l,109.),false)
	if s.night==1 and s.elapsed<15. and not s.visitor and not s.done and not s.f.get("handover",false):
		var tip:="左侧移动　右侧滑动转身　靠近圆桌点交互" if mobile else "WASD 移动　　鼠标转身　　靠近圆桌按 E"
		txt(tip,w*.5-373.,h-229.,25,IVORY,SONG,746.,1)
	if not mobile:txt("R   杂活单　　 Tab   手账　　 Esc   暂停",w-margin-623.,h-85.,23,IVORY,SONG,598.,2)
	else:
		for i:int in 3:button(["jobs","book","pause"][i],["杂活","手账","暂停"][i],Rect2(x+i*126.-12.,162.,125.,92.),30)
		for j:int in 3:
			var pos:=Vector2(w-margin-104.-float(j%2)*171.,h-186.-j*89.)
			var on:bool=pressed==["use","fire","jump"][j]
			draw_circle(pos,72.,Color("1e282ba6" if not on else "ad7a52aa"))
			draw_arc(pos,72.,-.13,4.62,51,Color("e5cc9892"),2.,true)
			txt(["交互","使用","跳"][j],pos.x-70.,pos.y-20.,32,IVORY,SONG,140.,1)
			region(["use","fire","jump"][j],Rect2(pos-Vector2(79,78),Vector2(158,156)),false)

	if s.caption and not s.hiding:
		var cap:String="「"+s.speaker+"」  "+s.caption
		prose(cap,Rect2(w*.217,h-211.,w*.566,102.),26,IVORY,8)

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
	ramp(Rect2(0,h-295.,w,295.),Color("05070400"),Color("040708fb"),true)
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
		if s.listening>.05 and not s.reply and s.event in game.dialogs and s.mode=="peek":
			txt("话音落下后计时",w*.361-175.,y+78.,21,IVORY,SONG,350.,1)
		if s.delay>0.:
			txt("%.1f 秒"%s.delay,w*.34-127.,y-7.,39,GOLD,HEAVY,254.,1)
		if not s.delay:button("leave","离开猫眼",Rect2(w-margin-176.,y-4.,195.,78.),30)
		if s.page=="talk" and s.event!="guard" and s.mode!="breach" and s.delay<=0.:
			button("hear","再听一遍",Rect2(margin-14.,y+73.,195.,63.),22,DUST)
	else:
		txt(s.label,margin,y+11.,28,GOLD)
		if s.mode=="table":txt(s.clock,margin+310.,y+7.,33,IVORY)
	var bar_width:=r-211. if eye else r
	txt("心理戒备",x,y+3.,26,IVORY)
	var alarm:=RED if s.vigilance>=70 else GOLD
	txt("%d%%"%s.vigilance,x+bar_width-111.,y,30,alarm,HEAVY,111.,2)
	bar(x,y+52.,bar_width,s.vigilance*.01,alarm)
	if s.mode=="breach" and s.age>=.46:
		ramp(Rect2(0,h*.68,w,h*.32),Color("07080800"),Color("070808cc"),true)
		return
	var text_w:=x-margin-75.
	var low:=h-top-88.
	if eye and not s.reply and s.cue:
		txt(s.cue,margin+26.,low-171.,23,GOLD,SONG,text_w-16.)
	if s.mode=="table" and s.cue:txt(s.cue,margin+26.,low-176.,23,GOLD,SONG,text_w)
	if audit:
		txt("我" if answering else s.title,margin+21.,low-171.,42,GOLD,HEAVY,text_w)
	else:
		txt("【"+("我" if answering else s.title)+"】",margin+12.,low-125.,28,GOLD,HEAVY,text_w)
	var sentence:String=answering if answering else s.body
	var area:=Rect2(margin+26.,low-78.,text_w,158.)
	if audit:area=Rect2(margin+26.,low-100.,text_w,181.)
	prose(sentence,area,35 if s.mobile else 31,IVORY,8)
	if s.page=="response" and s.radio_left>0.:
		bar(x,top+354.,r*.84,1.-s.radio_left/(game.sheet.duration("station",B.CORRECTION)+.28),BLUE)
		txt("FM 87.5　　更正播报",x,top+288.,26,BLUE)
	if s.delay>0.:
		txt("屏息",x,h*.437,39,GOLD,HEAVY)
		txt("别让门外听见动静。",x,h*.514,27,IVORY)
		return
	if not s.list:return
	var n:int=s.list.size()
	var count_rows:=mini(n,5)
	var spacing:=minf(165.,651./count_rows)
	var yy:float=top+179.+(651.-count_rows*spacing)*.43
	if n==1:yy=top+443.
	var body_px:=(28 if n<=3 else (26 if n<=4 else 24))+(4 if s.mobile else 0)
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
		txt(("〔"+label+"〕") if has_text else label,tx,region_box.position.y+12.,(31 if n<=4 else 28)+(3 if s.mobile else 0),
			(Bright if glow else GOLD) if active else DUST,HEAVY,r-47.)
		if has_text:prose(row[2],Rect2(tx+9.,region_box.position.y+55.,r-52.,spacing-50.),body_px,IVORY if active else DUST,5)
		if struck:
			var a:=smoothstep(0.,.2,s.age)
			var tone:=Color("d13f34",a)
			var right:=w-margin-18.
			for j:int in 4:txt("〔禁忌〕"[j],right-(4-j)*(27.+6.*a),region_box.position.y+15.,28,tone,HEAVY)
			ramp(Rect2(x-18.,region_box.end.y-15.,r*smoothstep(.0,.4,s.age),10.),Color("b72f27ac"),Color("6f160f00"))
	if s.mobile and n>1:txt("点选预览　·　再点确认",x,top+832.,21,DUST)
	if s.toast_left>0. and s.mode in ["peek","table"]:txt(s.toast,margin,top+159.,23,GOLD,SONG,x-margin-100.)

func intro()->void:
	var t:float=s.age
	var shot:String=s.intro_shot
	if t<6.:shade(Rect2(0,0,w,h),1.)
	if shot in ["lane","tank"]:
		var p:float=(t-6.)*.1
		cover(Alley,Rect2(0,0,w,h),Rect2(.112*p,0.,1.-.158*p,1.-.158*p))
		shade(Rect2(0,0,w,h),.14)
	if shot=="lane":
		_phone_insert(t)
	if shot=="landlady" and t>28.7 or shot=="room":
		ramp(Rect2(w*.591,0,w*.409,h*.44),Color("09090400"),Color("060b09ca"))
		txt("转账成功" if s.balance==240 else "转账确认",w-margin-423.,top+166.,25,GOLD,SONG,415.,2)
		txt("− ¥900.00",w-margin-419.,top+211.,50,IVORY,HEAVY,415.,2)
		if s.balance==240:txt("余额　¥ 2.40",w-margin-419.,top+301.,30,RED,HEAVY,415.,2)
	if shot=="paper" or shot=="carbon":
		txt("四栋  ·  404　　收押金　玖佰元整",margin+78.,top+161.,28,GOLD)
	if shot=="keys":txt("钥匙少了一把。",margin+68.,top+159.,26,GOLD)
	ramp(Rect2(0,h*.63,w,h*.37),Color("06090700"),Color("060807f7"),true)
	shade(Rect2(0,0,w,54.+top),.88)
	shade(Rect2(0,h-55.-top,w,54.+top),.9)
	if s.caption and shot!="lane":
		txt(s.speaker,margin+69.,h-top-221.,24,GOLD)
		prose(s.caption,Rect2(margin+69.,h-top-171.,w-2*margin-135.,115.),33)
	if s.age>1.:
		button("skip","进入房间" if not s.replay else "返回",Rect2(w-margin-183.,top+61.,200.,64.),25,DUST)
		rule(margin,h-29.,w-2.*margin,Color("7b725a61"))
		rule(margin,h-29.,(w-2.*margin)*s.age/65.,GOLD)
	var fade_out:=1.-smoothstep(0.,.51,t-6.) if t>=6. else 0.
	if t>=6. and fade_out>0.:shade(Rect2(0,0,w,h),fade_out)
	if t>=64.3:shade(Rect2(0,0,w,h),smoothstep(64.3,65.,t))

func outcome()->void:
	var ep:bool=s.ep>0
	var x:=w*.541
	var width:=w-x-margin-50.
	if ep:
		shade(Rect2(0,0,w,h),1.)
		var rect:=Rect2(w*.097,top+31.,506.,838.)
		cover(Memories,rect,Rect2((s.ep-1)*.333333+.002,.0,.329,1.))
		Type.brackets(self,rect.grow(9.),22.,Color("bfaa787f"))
	else:
		ramp(Rect2(w*.325,.0,w*.212,h),Color("060b0900"),Color("050a09fa"))
		shade(Rect2(w*.537,0.,w*.463,h),.979)
	txt(s.label,x,top+182.,24,GOLD)
	txt(s.title,x,top+246.,48,IVORY,HEAVY,width-73.)
	if not ep:
		var seal_x:=x+minf(measure(s.title,48,HEAVY),width-73.)+16.
		stamp(B.ENDINGS[s.end_no][0],seal_x,top+244.,23,GOLD if s.end_no<4 else RED)
	rule(x,top+344.,width)
	prose(s.body,Rect2(x,top+396.,width,232.),29,IVORY,15)
	rule(x,top+651.,width)
	if s.replay and not ep:txt("退租记录　／　放映中",x,top+684.,24,GOLD)
	elif not ep:
		var label:="作证　%d 人　　退押　¥ %.2f"%[game.Court.witnesses(game).size(),900. if s.end_no in [1,2,3] else 0.]
		txt(label,x,top+684.,24,GOLD)
	if s.age>.84:button("forward",s.list[0][1],Rect2(x-23.,top+760.,width,82.),31,IVORY)
	if s.full and s.ep<3:bar(x,top+854.,width,s.age/s.end_duration,GOLD)
	shade(Rect2(0,0,w,h),1.-smoothstep(0.,.49,s.age))

func _phone_insert(t:float)->void:
	# A physical, cracked phone intrudes into the photograph. Its only
	# motion is the hand lifting it out of shot before looking up.
	var rise:=smoothstep(6.,6.65,t)-smoothstep(10.19,10.7,t)
	var x:=margin+118.+left*.57
	var y:=h-721.*rise-4.*sin(3.7*t)
	ramp(Rect2(0,0,w*.61,h),Color("030d0d91"),Color("050d0a00"))
	draw_set_transform(Vector2(x,y)*u,-.058,Vector2.ONE*u)
	var edge:=PackedVector2Array([Vector2(0,34),Vector2(34,0),Vector2(461,0),Vector2(491,28),
		Vector2(491,870),Vector2(0,870)])
	draw_colored_polygon(edge,Color("81786a"))
	draw_colored_polygon(PackedVector2Array([Vector2(4,36),Vector2(35,5),Vector2(457,5),Vector2(485,30),Vector2(485,864),Vector2(5,870)]),Color("11171b"))
	draw_line(Vector2(190,32),Vector2(301,32),Color("4d504b"),9.)
	draw_circle(Vector2(153,33),6.,Color("4c6f71"))
	ramp(Rect2(20.,64.,450.,754.),Color("203c3f"),Color("08171b"),true)
	txt("09:41      短信",48.,96.,23,GOLD)
	for i in 4:draw_rect(Rect2(372.+i*9.,114.-i*4.,6.,6.+i*4.),Color("beccba"))
	draw_rect(Rect2(419.,101.,25.,14.),Color("beccba"),false,2.)
	draw_rect(Rect2(422.,104.,6.,8.),Color("e29b64"))
	txt("周日　09:00",48.,184.,31,GOLD)
	txt("终面通知",44.,242.,63,IVORY,HEAVY)
	txt("请携带本地住址证明。",48.,348.,33,IVORY)
	rule(48.,444.,397.)
	txt("账户余额",48.,489.,26,GOLD)
	txt("¥ 902.40",46.,536.,47,IVORY,HEAVY)
	for line:Array in [[[22,64],[109,146],[168,148],[232,202],[295,210],[336,236]],
			[[108,146],[90,183],[116,243],[86,305],[121,370],[109,404]],
			[[90,181],[58,171],[20,195]],[[469,432],[419,429],[370,458],[356,521],[330,555]],
			[[372,457],[386,410],[356,368],[361,328],[307,274]],[[356,521],[382,592],[357,686]]]:
		for j:int in range(1,line.size()):
			draw_line(Vector2(line[j-1][0],line[j-1][1]),Vector2(line[j][0],line[j][1]),Color("d9e6d347"),1.7,true)
	draw_set_transform(Vector2.ZERO,0.,Vector2.ONE*u)
