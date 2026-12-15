extends RefCounted
## The property desk. Only a case the tenant has experienced may load a photo or reveal a caption.
const Print:=preload("res://room404/ui/print_shop.gd")
const Props:=preload("res://room404/ui/desk.gd")
const Ink:=preload("res://scripts/ui/ink.gd")
const OXIDE:=Color("9c261d")
const TYPE:=Color("372921")
const GOLD:=Color("fcdd8c")
const NOTE:=Color("31534a")
const PHOTO_PATH:="res://room404/assets/album/case%02d.webp"
const DUST:=Color("75513785")
var p:Print
var a:Ink
var _compact:bool
var _failed:bool

func _init(printer:Print)->void:
	p=printer
	a=Ink.new(p)

func compose(root:Control,s:Dictionary,selected:int,grid:bool,page:int,compact:bool,animate:bool)->void:
	_compact=compact
	_failed=s.get("panel","")=="fail"
	var gold:bool=_failed and s.get("betrayal",false)
	var back:=Rect2(Vector2.ZERO,root.size)
	p.flat(root,back,Color("291a12"))
	for j:int in range(-1,7):
		var plank:=Rect2(-8,root.size.y*.5+float(j-3)*217,root.size.x+16,215)
		a.texture(root,plank,3,[Color("5d3823"),Color("75462b"),Color("6c3c20"),Color("62351f")][(j+2)%4])
		p.flat(root,Rect2(-6,plank.position.y+4,root.size.x+14,3),Color("dfba7d40"))
	a.texture(root,back,4,Color("100a09bb"))
	var canvas:=p.layer(root,Rect2((root.size-Vector2(1920,1080))*.5,Vector2(1920,1080)))
	var folder:=a.sheet(canvas,Rect2(1426,-36,502,362),12.,Color("bc925a"))
	for dx:int in [322,331]:p.flat(folder,Rect2(dx,-26,6,407),Color("832d26"))
	a.stamp(folder,Rect2(50,112,241,80),"物业留存联",-6.,Color("673d24"))
	p.place(Props.new(),canvas,Rect2(0,0,1920,1080))
	var count:int=s.unlocked.size()
	if compact:
		a.button(canvas,Rect2(331,34,594,113),"bill","违约扣款单" if _failed else "档案副本","tag",Ink.JADE if not grid else Ink.OIL,44,"file")
		a.button(canvas,Rect2(957,34,626,113),"photos","现场照片    %02d / 18"%count,"tag",Ink.JADE if grid else Ink.OIL,42,"film")
	else:
		var title:="四〇四室违约档案"
		if _failed:title="双向背刺" if gold else "合 同 作 废"
		var torn:=a.sheet(canvas,Rect2(647,31,646,132),-3.,GOLD if gold else Color("f2dbb0"))
		a.stamp(torn,Rect2(17,10,608,112),title,0.,OXIDE if _failed else Ink.BLUE)
		if animate:Ink.slide(torn,Vector2(0,-75),.25)
	if not compact or not grid:_receipt(canvas,s,selected,animate)
	if not compact or grid:_album(canvas,s,selected,page,animate)
	var home:=a.button(canvas,Rect2(1071 if _failed else 667,945,566,109),"home" if _failed else "back","返回主菜单","strip",TYPE,40,"back")
	if _failed:
		var boss:bool=int(s.night)==7 and not gold
		var retry:=a.button(canvas,Rect2(305,942,641,116),"retry","再闯第七晚" if boss else "咬牙重新签约","tag",Ink.JADE,46,"retry")
		if not s.mobile:retry.grab_focus()
	elif not s.mobile:home.grab_focus()

func _receipt(parent:Control,s:Dictionary,index:int,animate:bool)->void:
	var compact:=_compact
	var rc:=Rect2(279,213,1362,657) if compact else Rect2(154,217,756,648)
	var current:bool=_failed and index==int(s.receipt)
	var gold:bool=index==17 and s.get("betrayal" if current else "betrayed",false)
	var page:=a.card(parent,rc,-.7 if compact else -2.4)
	var holder:=page.get_parent() as Control
	var w:=page.size.x
	var ink:=Color("732e19") if gold else OXIDE
	if gold:a.texture(page,Rect2(Vector2.ZERO,page.size),0,GOLD)
	a.fit(page,Rect2(38,38,w-76,77),"404 室违约扣款通知单" if current else "404 室违约档案副本",49 if not compact else 56,ink,true,1)
	for y:int in [119,129]:p.flat(page,Rect2(42,y,w-84,4 if y==119 else 2),ink)
	a.punch(page,Vector2(5,46),548,48)
	if animate:Ink.slide(holder,Vector2(-20,-45),.27)
	if index<0 or index>=s.endings.size() or index not in s.unlocked:
		a.label(page,Rect2(38,223,w-76,93),"暂无违约记录",49,NOTE,true,1)
		a.fit(page,Rect2(42,329,w-84,68),"押金还在。房东有点失望。",37,TYPE,false,1)
		return
	var details:=case_text(s,index,current,gold)
	var name:String=details.title
	var num:String=details.number
	var info:="档案编号     NO. 0404–%03d"%(index+1)
	if current:info="第 %d 晚     %s    ·    押金  ¥300"%[s.night,s.get("fail_clock","") if s.get("fail_clock","") else s.clock]
	a.fit(page,Rect2(46,146,w-92,50),info,36 if compact else 31,TYPE)
	a.fit(page,Rect2(46,201,w-92,61),"#"+num+"    "+name,45 if compact else 41,TYPE,true)
	a.divider(page,43,270,w-86,DUST,true)
	var reason:String=details.reason
	var hint:String=details.hint
	var detail:=a.label(page,Rect2(46,285,w-88,137),reason,40 if compact else 31,TYPE,false,0,true)
	Ink.caption(detail,reason,40 if compact else 31)
	detail.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	a.divider(page,44,426,w-86,DUST)
	var note:=a.label(page,Rect2(47,438,w-89,117),"批注   "+hint,36 if compact else 28,ink,false,0,true)
	Ink.caption(note,"批注   "+hint,36 if compact else 28)
	note.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	var state:="押金充公" if current else "已归档"
	if gold:state="全楼联名"
	a.fit(page,Rect2(46,545,w-335,57),"扣款金额    ¥300" if current else "幸福小区  ·  物业留底",33 if compact else 29,TYPE,true)
	var seal:=a.stamp(page,Rect2(w-271,522,222,79),state,-9.,ink)
	if current and animate:
		seal.modulate.a=0.
		var t:=seal.create_tween()
		t.tween_interval(.18)
		t.tween_property(seal,"scale",Vector2.ONE,.14).from(Vector2.ONE*2.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.parallel().tween_property(seal,"modulate:a",1.,.11)
		t.tween_property(holder,"position:y",holder.position.y,.14).from(holder.position.y+7.).set_trans(Tween.TRANS_SINE)

static func case_text(s:Dictionary,index:int,current:bool,gold:bool)->Dictionary:
	var row:Dictionary=s.endings[index]
	var name:String=_title(row,gold)
	var num:=str(row.id)
	# Shared categories keep their original save index. Only the fresh slip names the exact visitor.
	var v:Dictionary=s.get("visitor",{}) if current and s.get("death_tag","")=="door" else {}
	var account:Dictionary=v.get("review",{}) if v.get("fake",false) else {}
	if v:
		if index in [15,16]:num="V%02d"%int(v.id)
		if account:name=account.title
		elif v.get("fake",true)==false:name="错过来访时间"
	if current:
		if s.get("accident",false) and index==13:name="带电作业"
	var reason:String=row.reason
	var hint:String=row.hint
	if account:
		reason=account.reason
		hint=account.hint
	elif v and not v.get("fake",true):
		reason=v.name+"在门口等了半天。房东把上门费和误工费全算进了你的账里。"
		hint="听见敲门及时去看猫眼。问完别忘了回应，再检查门链。"
	if index==17:
		reason="室友们连夜做了举报材料。人手一张举报费，你连门垫都没分到。" if gold else "王大妈收走最后一张押金，顺手把补贴改成了查房费。"
		hint="做人留一线，日后好合租。" if gold else "先看楼道灯和告示，再找她背后的东西。"
	if current and s.get("death_tag","")=="strip":reason="排插蹦了个火花。你一睁眼，物业已经替你挂好了急诊。"
	if current and not v and not s.get("locked",true) and index==10:reason="没扣门链。门口一阵风，把单元楼里所有小广告都吹进了你屋。"
	return {"title":name,"number":num,"reason":reason,"hint":hint}

static func _title(entry:Dictionary,gold:bool)->String:
	if gold:return "双向背刺"
	return str(entry.title).split("（")[0].split(" / ")[0]

func _album(parent:Control,s:Dictionary,selected:int,page:int,animate:bool)->void:
	var compact:=_compact
	var area:=Rect2(257,184,1406,713) if compact else Rect2(976,184,865,707)
	var n:=a.sheet(parent,area,.4 if compact else 1.74,Color("c7a56c"))
	var w:=area.size.x
	a.texture(n,Rect2(12,4,w-21,area.size.y-16),0,Color("dbc393"))
	a.punch(n,Vector2(12,22),666,61)
	a.fit(n,Rect2(63,12,w-452,82),"现场照片   %02d / 18"%s.unlocked.size(),40 if compact else 37,TYPE,true)
	a.button(n,Rect2(w-386,7,145,87),"prev","上页","metal",Color("59422e"),32)
	a.label(n,Rect2(w-237,9,76,81),"%d/2"%(page+1),30,TYPE,false,1)
	a.button(n,Rect2(w-162,7,138,87),"more","下页","metal",Color("59422e"),32)
	var cell:=Vector2((w-57.)/3.,(area.size.y-111.)/3.)
	for j:int in 9:
		var index:=page*9+j
		if index>=s.endings.size():break
		var known:bool=index in s.unlocked
		var chosen:=selected==index
		var gold:bool=index==17 and s.get("betrayed",false)
		var rect:=Rect2(Vector2(49+cell.x*(j%3),106+cell.y*floori(float(j)/3.)),cell-Vector2(16,14))
		var cover:=p.layer(n,rect,[-1.,1.1,.3,1.3,-1.3,-.5,-.7,.3,1.][j])
		var x:=rect.size.x
		var y:=rect.size.y
		var frame:=Rect2(Vector2.ZERO,rect.size)
		p.flat(cover,Rect2(Vector2(4,6),rect.size),Color("42251186"))
		if chosen:p.flat(cover,frame.grow(5),OXIDE)
		p.flat(cover,frame,GOLD if gold else Color("fff2d4"))
		var r:=Rect2(9,8,x-18,y-54)
		if known:
			var pic:=TextureRect.new()
			var v:Dictionary=s.get("visitor",{}) if _failed and index==int(s.receipt) and s.get("death_tag","")=="door" else {}
			var special:bool=v.get("fake",false) and v.get("id",0) in [1,3,7,8]
			pic.texture=load("res://room404/assets/album/visitor%02d.webp"%int(v.id) if special else PHOTO_PATH%index)
			pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
			p.place(pic,cover,r)
			if j%3==0 or j==2:a.tape(cover,Vector2(x*.5,4),x*.42,-2.,20.)
			var entry:Dictionary=s.endings[index]
			var caption:="#%s   %s"%[entry.id,_title(entry,gold)]
			if v.get("fake",false) and index in [15,16]:caption="#V%02d   %s"%[v.id,v.review.title]
			a.fit(cover,Rect2(8,y-46,x-16,45),caption,30 if compact else 25,TYPE,false,1)
			p.hit(cover,frame,"photo_"+str(index),caption)
		else:
			var blank:=p.layer(cover,r)
			_draw_negative(blank,index)
			a.label(cover,Rect2(4,y-47,x-8,46),"尚未留档",26 if compact else 23,Color("846444"),false,1)
	if animate:Ink.slide(n,Vector2(32,12),.29)

func _draw_negative(panel:Control,idx:int)->void:
	var w:=panel.size.x
	var h:=panel.size.y
	a.texture(panel,Rect2(0,0,w,h),1,Color("554433"))
	var off:=p.layer(panel,Rect2(w*.5-32,h*.5-34,64,68))
	off.draw.connect(func()->void:
		var edge:=Color("c8b68d")
		var dark:=Color("3d3526")
		off.draw_arc(Vector2(32,31),17,PI,TAU,14,edge,8.,true)
		off.draw_rect(Rect2(6,30,52,36),edge)
		off.draw_circle(Vector2(32,44),6,dark)
		off.draw_rect(Rect2(29,43,6,14),dark))
	a.label(panel,Rect2(9,3,80,32),"%02d"%(idx+1),22,Color("a79672"))
