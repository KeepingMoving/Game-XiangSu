extends Node3D
## 角色近日常与场地同名的回礼。仅在曾有友善来往的次日出现，不按名字匹配。
const M = preload("../scenery/shapes.gd")
const Keeps = preload("keeps/keeps.gd")
const Roster = preload("roster.gd")
# 短名称、落点、正面角度、互动高度、用途与场所。外村人借用老槐庄的实际工位。
const ITEMS := {
	1:["填字报",Vector3(-14.68,0.9,10.45),0.0,0.15,"翻一张","饭桌边"],
	2:["一条水凳",Vector3(-31.91,0.03,45.72),PI/2,0.39,"坐到水面上","钓台西侧"],
	3:["晒暖的花被",Vector3(-22.93,0.832,4.93),PI/2,0.19,"睡到明早","借住屋里"],
	4:["最后一只红凳",Vector3(24.56,0,-11.42),0.0,0.46,"试坐","公厨低桌旁"],
	5:["印字油纸",Vector3(-41.49,0.84,-22.01),PI,0.14,"看看包了什么","小卖部北墙"],
	6:["槐花站",Vector3(9.72,0,1.8),0.0,1.60,"看看班车","老槐树东边"],
	7:["燕子风筝",Vector3(-65.76,1.61,-29.75),0.0,0.39,"放开线","蔗地小路"],
	8:["半封回信",Vector3(-10.05,1.21,-83.64),PI/2,0.18,"请它捎句话","老邮局门前"],
	9:["清嗓的喇叭",Vector3(72.8,0.84,-75.4),0.0,0.22,"听开场","放映机左边"],
	10:["汤勺小船",Vector3(-28.16,0.079,50.09),-PI/2,0.30,"推它一程","钓台尽头"],
	11:["一出小戏",Vector3(37.48,0.84,-36.02),-PI/2,0.4,"看一折","连廊戏楼西侧"],
	12:["半块桂花路牌",Vector3(-33.87,1.06,43.04),PI,0.19,"闻闻桂花香","钓台小桥"],
	13:["双杯豆浆",Vector3(-35.82,0.84,-2.59),PI,0.23,"端起一杯","豆腐坊北墙"],
	14:["竹椅上的纸船",Vector3(-39.42,0,84.76),PI,0.68,"坐着听海","竹编灯棚门口"],
	15:["影子占的座",Vector3(74.6,0.488,-75.4),0.0,0.4,"让影子歇会儿","露天银幕后排"],
	16:["鞋尖的小北斗",Vector3(75.21,0.022,44.35),0.0,0.09,"踩过水洼","陨石观察屋南边"],
	17:["车票背面",Vector3(7.78,0.84,-94.18),0.0,0.09,"看看返程车","北口车站"],
	18:["小单间",Vector3(-24.68,0.84,-6.25),PI,0.26,"装进口袋","旧仓柜台"],
	19:["一场斜雨",Vector3(38.36,0.84,-69.51),-PI/2,0.41,"描一笔","村小黑板旁"],
	20:["随身下课铃",Vector3(48.81,0.84,-69.54),0.0,0.28,"收好这声铃","校门东边"],
	21:["开饭的侧门",Vector3(-17.04,0,-24.73),PI/2,1.20,"推开试试","村委会东墙"]
}
const NOTES := {
	1:"油墨还没干，铅笔芯也削好了。",
	2:"抬脚一落，水面稳稳接住。",
	3:"枕头还温着，刚好能睡。",
	4:"这红漆，是吴婶昨天亲手补的。",
	5:"纸里头果然多了一个小包子。",
	6:"晨间槐花开的时候，班车能折回走过的地方。",
	7:"线尾还写着两个字，远客。",
	8:"信封上只有一句，收到了。",
	9:"放心吧，今天不会咳得让电影从头放了。",
	10:"汤勺上刻着桌号，八号。",
	11:"想看清鞋尖，就站近一点。",
	12:"桂花很香，留给你的一半在这儿。",
	13:"两杯都没洒。",
	14:"风一吹，扶手上的小船就出海了。",
	15:"票是你的，影子替你收着。",
	16:"下回踩到水，别忘了回头看。",
	17:"北口那盏灯替你亮着。",
	18:"这么小的枕头也能做大梦。",
	19:"笔画再歪一点，菜地也能浇上。",
	20:"收进随身口袋，走到哪儿都能摇响。",
	21:"晨间和正午这边通饭桌，晚饭后歇业。"
}
const SIGN := {6:["槐花站",0.37,"f9eab7"],12:["请过桥",0.32,"44281d"],19:["雨",0.16,"fff2c8"]}
const SEATS := [2,4,14]
const POCKET := {18:"纸箱里的小单间",20:"一声下课铃"}
var site
var host
var diary
var nodes := {}
var active := {}
var bases := {}
var stars := []
var _next := 0
var _last := Vector3.INF
var _time := 0.0
var _day := -1
var _jump := {}
var _kite: MeshInstance3D
var _sit := 0
var _from := Vector3.ZERO
var _cool := 0.0
var _wet := 0.0
var _osmanthus := []
var _rain := []

func at(n: int) -> Vector3:
	return ITEMS[n][1]

func yaw(n: int) -> float:
	if n==3: return 0.0
	return ITEMS[n][2]

func approach(n: int) -> Vector3:
	var point := at(n)
	point.y=0
	return point+Vector3.BACK.rotated(Vector3.UP,yaw(n))*(1.55 if n not in [2,10] else 1.34)

func setup(owner_site) -> void:
	site=owner_site
	host=site.host
	diary=host.diary
	site.data.merge({"read":{},"pocket":{}})
	for n in ITEMS:
		var root := M.root(self,Vector3.ZERO,"Return%02d"%n)
		var obj := Keeps.make(root,n,at(n))
		nodes[n]=obj
		bases[n]=root
		obj.rotation.y=ITEMS[n][2]
		if SIGN.has(n):
			var anchor := obj.find_child("SignAnchor",true,false) as Node3D
			var label := M.label(anchor,Vector3.BACK*0.006,SIGN[n][0],SIGN[n][2],SIGN[n][1])
			label.billboard=BaseMaterial3D.BILLBOARD_DISABLED
			label.outline_size=0
			label.visibility_range_begin=0.0
		if n==21:
			M.blocks(obj,Vector3(0,0,-0.133),"TeaDoors",[
				[0,99,0,143,198,9,"813c20"],[0,109,5,140,177,5,"b8552d"],
				[0,102,8,3,192,1,"4e2b14"],[-36,135,9,51,74,4,"ffe6ac"],
				[36,135,9,51,74,4,"ffdf9b"],[-10,89,16,12,12,8,"efbf65"],[10,89,16,12,12,8,"efbf65"]])
			for sign in [-1,1]:
				var note:=M.label(obj,Vector3(sign*0.36,1.35,-0.012),"开" if sign<0 else "饭","74301f",0.34)
				note.billboard=BaseMaterial3D.BILLBOARD_DISABLED
				note.visibility_range_begin=0.0
				note.outline_size=0
		if n in [5,9,11,13,17,18,19,20]:
			var top: Vector3=at(n)
			top.y=0
			var frame := M.blocks(root,top,"WorkTable",[
				[0,79,0,118,10,69,"ad6d38"],[0,68,0,106,12,61,"804726"],
				[-43,34,-22,9,68,9,"a6683c"],[43,34,-22,9,68,9,"a6683c"],
				[-43,34,22,9,68,9,"a6683c"],[43,34,22,9,68,9,"a6683c"],
				[0,21,0,89,7,7,"854927"],[0,67,30,64,5,3,"ce9752"]])
			frame.rotation.y=ITEMS[n][2]
			if n==11: frame.scale.x=1.21
			M.shadow(frame,0.66,0.35)
		if n in [8,12]:
			var post := at(n)-Vector3.UP*at(n).y
			M.cube(root,post+Vector3.UP*at(n).y*0.5,Vector3(0.099,at(n).y,0.096),"905337")
			M.cube(root,at(n)-Vector3.UP*0.049,Vector3(0.43,0.098,0.38),"643e29")
		if n==7:
			var stick := at(7)-Vector3.UP*1.61
			M.cube(root,stick+Vector3.UP*0.4,Vector3(0.06,0.8,0.06),"935932")
			_kite=M.span(root,stick+Vector3.UP*0.8,at(7),0.012,"f1debb")
		root.hide()
		obj.hide()
	for i in 12:
		var star:=M.blocks(self,Vector3.ZERO,"Trace",[
			[0,0,0,18,1,5,"f6cb45"],[0,0,0,5,1,18,"ffdf57"],[0,1,0,8,1,8,"fffab5"]])
		star.hide()
		stars.append(star)
		var drop:=M.cube(bases[19],Vector3.ZERO,Vector3(0.034,0.25,0.034),"8adbe4",0.33)
		drop.rotation.z=0.43
		drop.hide()
		_rain.append(drop)
		var petal:=M.cube(bases[12],Vector3.ZERO,Vector3(0.052,0.036,0.049),"ffd269",0.4)
		petal.hide()
		_osmanthus.append(petal)
	_refresh()

func _refresh() -> void:
	_day=diary.state.day
	for n in ITEMS:
		var mem: Dictionary=diary.state.people.get("r%02d"%n,{})
		var first: int = mem.get("first_day",mem.get("day",0))
		if first>0 and first<_day:
			active[n]=true
			bases[n].show()
			nodes[n].show()

func tick(dt: float) -> void:
	if diary.state.day!=_day: _refresh()
	_time+=dt
	_cool=maxf(0,_cool-dt)
	_wet=maxf(0,_wet-dt)
	for n in active:
		var distance: float=host.feet.distance_squared_to(at(n))
		if n!=16 and distance>45*45 and not _jump.has(n): continue
		var nearby: bool=distance<14
		var remaining: float=_jump.get(n,0.0)
		var p: Node3D=nodes[n]
		p.pose(_time,nearby or remaining>0)
		match n:
			2: p.position.y=move_toward(p.position.y,0.03 if distance<58 else -0.43,dt*1.35)
			7:
				var t:=sin(PI*remaining/7.0)
				p.position=at(7)+Vector3(1.77*sin(_time*2)*t,0.1*sin(_time)+t*3.7,0)
				M.beam(_kite,at(7)-Vector3.UP*0.81,p.position+Vector3.UP*0.31)
			8:
				p.position=at(8)+Vector3(-1.47,1.02,0)*sin(PI*remaining/4.0)
			10:
				p.position=at(10)+Vector3(1.21*sin(PI*remaining/4.0),0.022*sin(_time*2),0.0)
				p.rotation.z=0.035*sin(_time*2)
			12,19:
				var drops: Array=_rain if n==19 else _osmanthus
				for i in drops.size():
					drops[i].visible=remaining>0.0
					if remaining<=0: continue
					var a:=fmod(_time*(1.9 if n==19 else 0.69)+float(i)/12.0,1.0)
					drops[i].position=at(n)+Vector3(sin(1.76*i)-a*0.7,1.86-a*2.6,(0.8 if n==19 else -0.7)+0.42*cos(i))
			16:
				if distance<0.77: _wet=7.5
				if host.sites.has("pond") and host.sites.pond.data.rain>0 and host.feet.distance_to(host.sites.pond.data.rain_at)<2.6: _wet=7.5
				if _wet>0 and host.player.is_on_floor() and host.feet.distance_to(_last)>0.61:
					_last=host.feet
					var star: Node3D=stars[_next]
					star.position=_last+Vector3.UP*0.064
					star.rotation.y=float(_next)*0.4
					star.show()
					_next=(_next+1)%stars.size()
		if remaining>dt: _jump[n]=remaining-dt
		elif remaining>0: _jump.erase(n)
	if _sit>0:
		if host.feet.distance_to(_from)>0.08 or host.controls.direction()!=Vector3.ZERO or host.locked!="" or not host.item().is_empty():
			_sit=0
			host.pose_time=0.0
		else:
			host.gesture("sit",0.1)
			site.visitor.position=at(_sit)
			site.visitor.position.y=0
			site.visitor.rotation.y=yaw(_sit)+PI
	site.visitor.show_stool(_sit==0)

func spots() -> void:
	for n in active:
		if not site.close(at(n),8.0) or (_jump.has(n) and n in [7,8,10]): continue
		var where: Vector3=nodes[n].global_position+Vector3.UP*ITEMS[n][3]
		site.spot("memory_%02d"%n,"看看"+ITEMS[n][0],where,0.36,Roster.TALK[n][0]+"留下的。",0.02)

func open(n: int) -> void:
	if not active.has(n): return
	site.data.read[n]=true
	var info: String=Roster.TALK[n][11]+"\n\n"+NOTES[n]
	var verb: String=ITEMS[n][4]
	if site.data.pocket.has(n): verb="摇一声" if n==20 else "打开小单间"
	host.menu("kept",ITEMS[n][0]+"   /   "+Roster.TALK[n][0],info,[[verb,act.bind(n)],["记住了",host.ui.dismiss]],ITEMS[n][5]+"    ·    翻旅行本可找人或找物")

func flower_stop() -> bool:
	return active.has(6) and diary.phase()==0 and site.close(at(6),3.5)

func act(n: int) -> void:
	host.ui.dismiss()
	if not active.has(n): return
	_jump[n]=7.0 if n==7 else 4.0
	if n in SEATS:
		if host.item().is_empty() and host.locked=="" and not host.controls.driving:
			_sit=n
			_from=host.feet
			host.gesture("sit",0.2)
			host.tell("坐稳了。走动就能起身。","step")
		else: host.tell("先把手里的事忙完。")
		return
	match n:
		1: host.guide.ledger()
		3: host.sites.home.sleep()
		5: host.gesture("tea",0.7); host.tell("一张油纸里包了两个包子，人和影子一人一个。","paper")
		6:
			if flower_stop(): host.guide.map()
			else: host.tell("槐花站只开晨班。明早来。","bird")
		7: host.tell("你一松手，风筝把名字又送远了一段。","bird")
		8: host.tell("鸽子把回信带走了。","bird")
		9: host.tell("吴站长压低了嗓子。开场。","clearing")
		10: host.tell("八号桌的小船赶着去接汤。","water")
		11: host.tell("戏箱里翻出一个等了好久的小花旦。","knock")
		12: host.tell("桥的另一边也闻到了桂花味。","bird")
		13: host.gesture("tea",1.1); host.tell("两杯豆浆碰了碰。","water")
		15: host.guide.track("露天电影",host.sites.movie.LENS)
		16: _wet=7.5; host.tell("往前走几步，再回头看。","water")
		17: host.guide.map()
		18,20:
			if site.data.pocket.has(n): pocket(n)
			else:
				site.data.pocket[n]=true
				diary.save()
				host.tell("收进了随身口袋。按 Tab 打开。","paper")
		19: _wet=7.5; host.tell("歪歪斜斜的雨，正好把两双鞋都打湿了。","water")
		21:
			if diary.phase()==2: host.tell("这会儿门关了。明早再来试试。","knock")
			else: host.guide.travel(host.guide.STOPS[2][1],"借住小院的饭桌")

func pocket(n: int) -> void:
	if not site.data.pocket.has(n): return
	host.ui.dismiss()
	if n==18:
		host.menu("small_room","纸箱旅馆    /    随身小单间","掀开窗帘，窗外就是院子。\n小屋里放得下枕头，也放得下一张回家的地图。",[["指向借住屋",host.guide.track.bind("借住屋",host.guide.STOPS[2][1])],["收好",host.ui.dismiss]],"天南地北，窗户朝南。")
	elif n==20 and _cool<=0:
		_cool=1.0
		for s in host.sites.values():
			if s.has_method("pulse"): s.pulse(host.feet)
		host.tell("下课啦！","schoolbell")
