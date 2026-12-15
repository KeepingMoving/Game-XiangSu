extends "res://scripts/story/lettering.gd"
const Face:=preload("res://room404/assets/story/portrait.png")
const Alley:=preload("res://room404/assets/story/alley.png")
const Memories:=preload("res://room404/assets/story/epilogue.png")
const B:=preload("res://scripts/story/almanac.gd")

func title_page()->void:
	ramp(Rect2(0,0,w*.716,h),Color("070b0bf8"),Color("09101100"))
	ramp(Rect2(0,h*.655,w,h*.345),Color("080e1100"),Color("040b0de3"),true)
	var x:=margin+54.+left*.65
	var y:=top+127.
	txt("幸 福 小 区    /    四 栋   ·   404",x,y-35.,24,GOLD)
	rule(x,y+16.,149.,GOLD)
	txt("月租",x-2.,y+68.,61,IVORY,HEAVY)
	txt("300",x+136.,y+16.,118,Color("e8bb73"),HEAVY)
	txt("元",x+363.,y+66.,63,IVORY,HEAVY)
	txt("凶宅合租守则",x-4.,y+143.,87,IVORY,HEAVY,627.)
	stamp("试住",x+564.,y+172.,25)
	txt("押三个月。住满七晚。",x+4.,y+285.,27,Color("d3cbbc"))
	var opts:Array=[]
	if game.checkpoint:opts.append(["continue_run","继续　·　第%d夜"%game.checkpoint.night])
	opts.append(["new","签约入住" if not game.checkpoint else "重新签约"])
	opts.append(["gallery","住户档案"])
	opts.append(["options","声音与操作"])
	opts.append(["classic","旧版租约"])
	var yy:float=y+371.
	for i:int in opts.size():
		var r:=Rect2(x-26.,yy+57.*i,373.,56.)
		button(opts[i][0],opts[i][1],r,33 if i==0 else 27,GOLD if i==0 else IVORY)
		if i==0 and hover=="" and armed=="":diamond(Vector2(x-20.,r.get_center().y),7.)
	var foot:=h-69.
	if not OS.has_feature("web"):button("quit","离开",Rect2(w-margin-109.,foot-12.,123.,54.),23,DUST)
	txt("七夜试住　　／　　蓝色复写纸",x,foot,19,DUST)
	if s.toast_left>0.:txt(s.toast,w*.49,foot,22,GOLD,SONG,w*.37,1)

func dossier()->void:
	shade(Rect2(0,0,w,h),.95)
	var x:=margin+34.+left*.32
	var xx:=w*.444
	var wide:=w-xx-margin-39.
	var k:=minf(537.,h*.595)
	var y:float=h*.5-.666*k
	cover(Face,Rect2(x,y,k,k*1.332))
	ramp(Rect2(x,y+k*.91,k,k*.42),Color("070a0b00"),Color("060c0cee"),true)
	Type.brackets(self,Rect2(x+14.,y+14.,k-28.,k*1.332-28.),28.,Color("e7c99495"))
	txt("04　／　求职者",x+42.,y+k*1.164,27,GOLD)
	txt("四栋　·　404 室",xx,top+125.,25,GOLD)
	txt("临时住户档案",xx,top+182.,59,IVORY,HEAVY)
	rule(xx,top+281.,wide)
	prose("周日早上九点，最后一轮面试。短信说要带本地住址证明。银行卡里还有九百零二块四，我得先有个住的地方。",Rect2(xx,top+322.,wide,158.),29)
	txt("已收录结局　%d / 6　　成就　%d / 20"%[game.history.cases.size(),game.history.awards.size()],xx,top+490.,25,GOLD)
	var opts:Array=[["album","退租记录"],["medals","成就簿"],["return","回到楼下"]]
	if game.history.watched:opts.push_front(["prologue","重看交房录像"])
	for i:int in opts.size():
		button(opts[i][0],opts[i][1],Rect2(xx-24.,top+553.+68.*i,wide,66.),32)

func settings(paused:bool)->void:
	shade(Rect2(0,0,w,h),.85)
	var x:=w*.5-490.
	txt("四栋　／　404",x,top+103.,25,GOLD)
	txt("声音与操作",x,top+144.,52,IVORY,HEAVY)
	rule(x,top+233.,980.)
	var options:Dictionary=s.options
	var i:=0
	for key:String in ["music","sound","voice","sensitivity"]:
		var y:float=top+281.+i*68.
		txt(["音乐","音效","对白","视角灵敏度"][i],x,y,28,IVORY)
		bar(x+318.,y+18.,409.,options[key],GOLD)
		txt(str(roundi(100.*options[key]))+"%",x+748.,y,26,DUST,SONG,94.,2)
		button("less_"+key,"−",Rect2(x+205.,y-12.,91.,62.),36,GOLD)
		button("more_"+key,"＋",Rect2(x+853.,y-12.,97.,62.),30,GOLD)
		region("bar_"+key,Rect2(x+318.,y-6.,409.,56.),false)
		i+=1
	button("low","画质　　"+("轻量" if options.low else "精细"),Rect2(x-24.,top+571.,401.,73.),29)
	button("touch","设备　　"+("触屏" if s.mobile else "键鼠"),Rect2(x+446.,top+571.,444.,73.),29)
	rule(x,top+667.,980.)
	txt("触屏选项先点选再确认。左侧移动，右侧转向。" if s.mobile else "WASD 移动　　E 交互　　左键使用　　1–4 切换　　R 杂活　　Tab 手账",x,top+691.,23,DUST,SONG,996.)
	button("return","回到暂停" if paused else "返回",Rect2(x+737.,top+768.,231.,67.),31,GOLD)

func paused_page()->void:
	shade(Rect2(0,0,w,h),.78)
	var x:=w*.5-276.
	txt("第%d夜　／　%s"%( [s.night,s.clock] ),x,top+162.,24,GOLD)
	txt("暂时合上手账",x,top+213.,55,IVORY,HEAVY)
	rule(x,top+315.,551.)
	var actions:=[["pause","继续"],["options","声音与操作"],["restart","结束回放" if s.replay else "重试本夜"],["home","返回楼下"]]
	for i:int in actions.size():
		button(actions[i][0],actions[i][1],Rect2(x-23.,top+354.+i*74.,537.,71.),33)
	prose("已记下自由探索进度。盘问与查房中退出，回到本夜最近的安全记录。",Rect2(x,top+686.,563.,91.),23,DUST,8)

func sheet()->void:
	var page:String=s.page
	var cinematic:bool=page in ["mirror","bed","tv"]
	var x:=w*.55 if cinematic else margin+44.+left*.46
	var bottom:=h-top-76.
	var width:=w-x-margin-47.-left*.46
	var columns:=2 if s.list.size()>=7 else 1
	var two_sides:bool=not cinematic and page not in ["read","jobs","radio","phone","history","papers","journal","awards","operator","record","new_run","sign","call"] and s.list.size()<=6 and s.body!=""
	if page=="book":two_sides=true
	if page=="operator" and s.label!="内线簿":two_sides=true
	if cinematic:
		ramp(Rect2(w*.355,0.,w*.266,h),Color("050a0a00"),Color("060d0def"))
		shade(Rect2(w*.621,0.,w*.379,h),.94)
	else:
		shade(Rect2(0,0,w,h),.89)
		ramp(Rect2(0,h*.6,w,h*.4),Color("0d111000"),Color("070907df"),true)
		if page=="read" and s.label.contains("铅笔"):
			ramp(Rect2(0.,0.,w*.68,h),Color("26302f5e"),Color("26302f00"))
	var yy:=top+96.
	var ink:bool=s.night>=3 and s.veil or s.night==5 and s.vigilance>=70
	var sub:String=s.label if s.label else ("幸福小区　／　四栋" if s.mode=="menu" else "%s　·　%s"%[B.NIGHTS[s.night][0],s.clock])
	txt(sub,x,yy,23,GOLD,SONG,width-111.)
	if s.mode=="room":button("dismiss","收起",Rect2(w-margin-139.,yy-13.,129.,60.),25,DUST)
	var big:int=45 if cinematic else 53
	txt(s.title,x,yy+52.,big,IVORY,HEAVY,width-8.)
	var line_y:=yy+141.
	rule(x,line_y,width)
	if page=="phone" and s.label=="拨号盘":
		dial(x,width,line_y)
		return
	if two_sides:
		var body_rect:=Rect2(x,line_y+59.,width*.46,350.)
		if page=="book":
			txt("押金　¥900.00　　余额　¥2.40",x,line_y+43.,27,GOLD)
			body_rect.position.y+=72.
			if ink:
				var ghost_copy:=body_rect
				ghost_copy.position+=Vector2(5,3)
				prose(s.body,ghost_copy,31,Color("377cafe6"),14)
			prose("1　清障工具　　　2–4　随身物品\n放不下的实物暂存在右墙书桌。",Rect2(x,bottom-121.,width*.46,121.),24,DUST)
		prose(s.body,body_rect,31,IVORY,14)
		ramp(Rect2(x+width*.498,line_y+49.,1.,bottom-line_y-88.),Color("d7b68160"),Color("d7b68106"),true)
		rows(Rect2(x+width*.535,line_y+36.,width*.465,bottom-line_y-41.),1)
		return
	var height:=bottom-line_y-31.
	var row_count:=ceili(s.list.size()/float(columns))
	var footprint:=minf(row_count*76.,height*(.86 if not s.body else (.54 if page=="tv" else .62)))
	var available:=height-footprint-15.
	var text_area:=Rect2(x,line_y+38.,width-4.,available)
	var hint:bool=page=="read" and s.label.contains("蓝圆")
	if s.body:
		var c:=BLUE if hint else IVORY
		if page=="call":text_area.size.y-=80.
		prose(s.body,text_area,29 if not s.mobile else 32,c,11)
	if page=="radio" and s.tape_left>0.:
		bar(x,line_y+available-7.,width*.7,1.-s.tape_left/14.,BLUE)
		txt("%04.1f 秒"%s.tape_left,x+width*.74,line_y+available-26.,24,BLUE)
	if page=="radio" and s.radio_left>0.:
		bar(x,line_y+available-7.,width*.7,1.-s.radio_left/maxf(.01,s.duration),BLUE)
		txt("收听　%04.1f 秒"%s.radio_left,x+width*.74,line_y+available-26.,23,BLUE)
	if page=="call" and s.busy>0.:
		bar(x,line_y+available-9.,width*.76,1.-s.busy/maxf(.01,s.duration),GOLD)
	if page=="tv" and s.channel==4 and s.snow_exposure>0.:
		bar(x,line_y+available-7.,width*.88,s.snow_exposure/3.,RED)
	if page=="tv" and s.event=="drama":txt("还剩　%03d 秒"%ceili(s.ad_left),x,bottom-footprint-99.,30,RED)
	rows(Rect2(x-25.,bottom-footprint,width+25.,footprint),columns)

func rows(r:Rect2,columns:int)->void:
	if not s.list:return
	var n:=ceili(s.list.size()/float(columns))
	var step:=minf(84.,r.size.y/n)
	var col:=r.size.x/columns
	for i:int in s.list.size():
		var row:Array=s.list[i]
		var area:=Rect2(r.position+Vector2(i%columns*col,floorf(i/float(columns))*step),Vector2(col-10.,step-1.))
		button(row[0],row[1],area,(32 if s.mobile else 29) if step>=54. else 25,GOLD if row[0] in ["close","book","phone"] else IVORY,row.size()<4 or row[3])

func dial(x:float,width:float,y:float)->void:
	var r:=width*.475
	txt(s.body,x,y+87.,75,GOLD,HEAVY,r)
	rule(x,y+203.,r)
	txt("0　四栋值班室",x,y+258.,26,DUST)
	txt("12345　市民热线" if s.night>=6 else "114　查号台",x,y+325.,26,DUST)
	button("phone","返回",Rect2(x-23.,y+435.,190.,73.),29)
	for i:int in 12:
		var idx:int=10 if i==9 else (9 if i==10 else i)
		var row:Array=s.list[idx]
		var rect:=Rect2(x+r+56.+(i%3)*width*.145,y+46.+floorf(i/3.)*119.,width*.141,104.)
		rule(rect.position.x,rect.end.y,rect.size.x-25.)
		button(row[0],row[1],rect,42 if row[1].length()==1 else 28,IVORY if idx<10 else GOLD,row.size()<4 or row[3])
