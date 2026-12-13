extends RefCounted
## 门边回礼和后排的凳子。挪过的位置写回小院，读档后用同一件模型。
const View = preload("meal_view.gd")
const M = preload("../../scenery/shapes.gd")
const VERBS := {"H01":"借猫送的网篓","H02":"取一根慢烤薯","H03":"坐到双人凳","H04":"拉动传菜绳","H05":"推一下门牌","H06":"接筐网换边"}
const DOOR_SIGNS := [Vector3(-16.66,0,11.79),Vector3(-16.71,0,10.37),Vector3(-17.1,0,12.51)]
const CHAIR := Vector3(-11.14,0,10.63)
const LIGHT := Vector3(-11.16,0,11.46)
var site
var host
var view
var data: Dictionary
var placement: Dictionary
var marker: Node3D
var tray: Node3D
var cup: Node3D
var screen: Node3D
var seated := 0.0

func _init(home) -> void:
	site=home
	host=home.host
	view=home.view
	data=home.data
	placement=data.get_or_add("placement",{})
	placement.merge({"post":0,"side":false,"facing":false,"potato":0,"choice":0,"moved":false,"familiar":false})
	var cloth: Node3D=view.groups.cloth
	marker=M.dish(cloth,CHAIR+Vector3.UP*0.059,0.75,0.73,0.033,"203f42",0,0.53)
	cup=view.mug
	screen=M.root(cloth,CHAIR+Vector3.UP*1.84,"OffScreen")
	for i in 6:
		M.cube(screen,Vector3((i-2.5)*0.21,0,0),Vector3(0.187,0.1,1.25),"de9a44" if i%2==0 else "cf7634")
	tray=view.tray
	tick(0.0)

func reset() -> void:
	placement.choice=0
	placement.moved=false
	seated=0.0

func talk() -> void:
	var again: bool=placement.familiar
	var ask := "还是上回那里？" if again else "换个地方"
	var words := "你还记得后排哪儿不晃眼吗？" if again else "后面也看得见。就是灯一亮，我就滑回杯里。"
	host.menu("jelly","柳一人    /    后排留座",words,
		[["我挡一下",_choose.bind(1)],["我给你挪",_choose.bind(2)],[ask,_choose.bind(3)]],
		"挪凳、帮它挡光，或跟着它走。球影还得对准后排。")

func _choose(which: int) -> void:
	host.ui.dismiss()
	placement.familiar=true
	placement.choice=which
	var line: String=["","站到杯子跟前，替它挡两秒钟。","小凳能挪了。把它挪到靠墙那一边。","它带着杯子去了后排，跟上那颗小星星。"][which]
	if which!=3: placement.moved=false
	if which==3:
		placement.moved=true
		host.guide.track("柳一人的座位",CHAIR)
	if which==1: host.guide.track("替它挡光",CHAIR+Vector3.BACK*0.62)
	host.diary.meet("G11",line)
	host.diary.save()
	host.tell(line,"water",5.0)

func spots() -> void:
	if data.kit=="cloth" and placement.choice==2:
		site.spot("shift_chair","挪到亮处" if placement.moved else "挪进阴凉",view.chair.position+Vector3.UP*0.48,0.46,"留言条上画了一团小小的影子。",0.18)
	for id in view.gifts:
		var obj: Node3D=view.gifts[id]
		if not obj.visible: continue
		var where: Vector3 = obj.global_position+Vector3.UP*0.46
		if id=="H04": where=View.BOWL+Vector3(1.58,-1.21,2.8)
		if id=="H06": where=obj.global_position
		site.spot("gift_"+id,VERBS[id],where,0.54,site.Visit.RESULTS[int(id.right(1))-1])

func use(id: String) -> void:
	var hint: String
	match id:
		"shift_chair":
			placement.moved=not placement.moved
			hint="布檐下刚好够放个凳。" if placement.moved else "这边亮，你看它又缩回去了。"
		"H01":
			if host.item().is_empty() and host.locked=="":
				host.sites.delivery.data.wide=0
				host.sites.crater.data.wide=-1
				hint="网篓扣到了公厨的矮碗上。碗口宽了三十二厘米。"
			else: hint="先腾出手，才能把篓挂上。"
		"H02":
			if placement.potato==host.diary.state.day: hint="最后一根正慢慢烤，明天再来。"
			else:
				placement.potato=host.diary.state.day
				host.diary.state.bag["巨型红薯"]=host.diary.state.bag.get("巨型红薯",0)+1
				host.gesture("tea",0.93)
				hint="慢烤摊给了一根薯。坑口的松土球爱闻这个味儿。"
		"H03":
			seated=4.5
			host.gesture("sit",seated)
			hint="半张归你，半张留给上回来过的水母。"
		"H04":
			placement.facing=not placement.facing
			hint="传菜绳把空篓拉回来了。" if not placement.facing else "摇一摇，菜篓就滑到檐口。"
		"H05":
			placement.post=(placement.post+1)%DOOR_SIGNS.size()
			host.gesture("wave",0.51)
			hint=["门牌推回桌边。","在廊下也能看见请进两个字了。","进门先往右看喽。"][placement.post]
		"H06":
			placement.side=not placement.side
			hint="网兜换到长板那头了。" if placement.side else "筐网又架到饭桌边了。"
		_: return
	host.diary.save()
	host.tell(hint,"ratchet")

func shaded() -> bool:
	return placement.moved and view.chair.position.distance_to(CHAIR)<0.16

func tick(dt: float) -> void:
	var goal: Vector3=DOOR_SIGNS[placement.post]
	var signpost: Node3D=view.gifts.H05
	signpost.position=signpost.position.move_toward(goal,dt*4.7) if dt>0 else goal
	var hook: Node3D=view.gifts.H06
	hook.position=View.LIP+Vector3(-1.14,1.01,0) if placement.side else View.TABLE+Vector3(0.98,1.55,-0.47)
	var dest: Vector3=Vector3(0.18,-0.31,0.32) if placement.facing else Vector3(1.46,-1.45,2.64)
	tray.position=tray.position.move_toward(dest,dt*2.94) if dt>0 else dest
	if seated>0:
		seated=maxf(0.0,seated-dt)
		if host.controls.direction()!=Vector3.ZERO or host.pose_name!="sit" or not site.close(view.gifts.H03.position,2.5):
			seated=0
			host.pose_time=0
		else:
			host.sites.people.visitor.position=view.gifts.H03.position+Vector3(-0.35,0.04,0.01)
			host.sites.people.visitor.rotation.y=PI
	if data.kit!="cloth": return
	var chair_goal:=LIGHT if placement.choice==2 and not placement.moved else CHAIR
	view.chair.position=view.chair.position.move_toward(chair_goal,dt*2.55) if dt>0 else chair_goal
	screen.visible=placement.moved
	marker.visible=screen.visible or (placement.choice==1 and host.feet.distance_to(CHAIR+Vector3.BACK*0.62)<0.52)
	var cup_at: Vector3=LIGHT+Vector3.UP*0.46
	if placement.choice==3 and site.seats.curled.has("G11"):
		cup_at=site.seats.curled.G11+Vector3(-0.38,0.15,0.09)
	cup.position=cup_at
