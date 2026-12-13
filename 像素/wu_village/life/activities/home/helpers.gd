extends RefCounted
## 守望与拾取。只凭现场距离、遮挡、当天见证人与物件身份行动。
var site
var host
var page: Dictionary
var clock := 0.0
var light: OmniLight3D

func _init(market) -> void:
	site=market
	host=site.host
	page=site.data.get_or_add("favors",{})
	page.merge({"lantern":0.0,"cover":0.0,"bring":"","fetch":false,"bird":host.feet,"back":false,"issued":0})
	light=OmniLight3D.new()
	site.add_child(light)
	light.light_color=Color("ffdb88")
	light.light_energy=1.66
	light.omni_range=4.0
	light.visible=false

func talk() -> void:
	host.menu("found","吴奶奶    /    旧物箱","挑好没有？站阴凉里慢慢挑。",[
		["找您那枚顶针。",_lantern],["您给我挡一下人。",_cover],["能借袋子吗？",_bag]],"失物和有名字的东西，只能带走一件。")

func _lantern() -> void:
	host.ui.dismiss()
	page.lantern=90.0
	var pos: Vector3=site.boxes.BOXES[2][0]
	host.guide.track("找顶针",pos)
	host.tell("你那是瓶盖。针线笸箩搁门后了。去店后，给你留盏灯。","paper",5.1)

func _cover() -> void:
	host.ui.dismiss()
	var here: Vector3=host.people.all[3].p
	var best:=INF
	var target:=Vector3.INF
	for id in site.boxes.BOXES:
		if id in site.boxes.data.searched: continue
		var at: Vector3=site.boxes.BOXES[id][0]
		if at.distance_to(here)<best:
			best=at.distance_to(here)
			target=at
	if target.is_finite():
		var stool: Vector3=host.paths.near(target+Vector3.RIGHT*1.3,[target],1.03)
		if host.people.assign(3,site.code,stool,"替你挡着旧物箱","sit"):
			page.cover=95.0
			host.guide.track("奶奶旁边的旧物箱",target)
			host.tell("行，咱俩一起丢人。我只能挡住这一边哦。","paper")
			host.diary.save()
			return
	host.tell("今天的箱子都收了，或奶奶还在忙。")

func _bag() -> void:
	host.ui.dismiss()
	if page.issued==host.diary.state.day: host.tell("今天已经借过一个袋子啦。"); return
	page.issued=host.diary.state.day
	site.boxes.data.pouch=true
	host.diary.save()
	host.tell("大的留给菜，小的你拿。今天下一件普通旧物多带一份。","paper")

func visible(a: Vector3,b: Vector3) -> bool:
	var gram: Dictionary=host.people.all[3]
	if page.cover>0 and gram.owner==site.code and host.people.arrived(3,site.code):
		var p: Vector3=gram.p+Vector3.UP
		if Geometry3D.get_closest_point_to_segment(p,a,b).distance_to(p)<0.64: return false
	if site.data.box.is_finite():
		var box: Vector3=site.data.box+Vector3.UP*0.65
		if Geometry3D.get_closest_point_to_segment(box,a,b).distance_to(box)<0.69: return false
	return host.focus.clear_line(a,b)

func new_day() -> void:
	page.cover=0.0
	page.lantern=0.0
	host.people.release(3,site.code)
	site.boxes.data.pouch=false

func feed() -> void:
	site.data.geese=60.0
	page.bird=host.feet+Vector3.RIGHT
	page.bring=""
	page.back=false
	page.fetch=true

func _seek() -> void:
	var best:=7.25
	for key in site.FAVORS:
		if site.data.supplies.get(key,0)==host.diary.state.day: continue
		var p: Vector3=site.FAVORS[key][1]
		if host.feet.distance_to(p)<best and host.focus.clear_line(host.feet+Vector3.UP,p):
			page.bring=key
			best=host.feet.distance_to(p)

func tick(dt: float) -> void:
	clock+=dt
	page.lantern=maxf(0,page.lantern-dt)
	light.visible=page.lantern>0 and site.close(site.boxes.BOXES[2][0],13)
	if light.visible:
		light.position=site.boxes.BOXES[2][0]+Vector3(0.76,1.24,0.67)
		if site.close(light.position,2.1):
			host.hud.hint="灯底下有字    "+("桂兰" if site.boxes.finding(2)=="顶针" else "这是薄荷，再去看看别的箱子吧。")
	if page.cover>0:
		page.cover=maxf(0,page.cover-dt)
		if page.cover<=0: host.people.release(3,site.code)
	if not site.goose.visible:
		page.bring=""
		page.back=false
		return
	if page.fetch and page.bring=="" and host.item().is_empty() and host.locked=="": _seek()
	var p: Vector3=host.feet+Vector3(1,0,0.55).rotated(Vector3.UP,host.eye.yaw)
	if page.bring!="":
		if not host.item().is_empty() or site.data.supplies.get(page.bring,0)==host.diary.state.day:
			page.bring=""
			page.back=false
		elif not page.back:
			var item: Vector3=site.FAVORS[page.bring][1]
			p = item-Vector3.UP*item.y
			if page.bird.distance_to(p)<0.32: page.back=true
		elif host.feet.distance_to(page.bird)<1.58 and host.locked=="":
			var tag: String=page.bring
			if site.take("parcel",site.FAVORS[tag][0],"parcel:"+tag,{"task":tag}):
				host.tell("鹅捎回一件，送到旁边的托盘吧。","bird")
				page.fetch=false
				page.bring=""
				page.back=false
				host.diary.save()
	if page.bird.distance_to(p)>15: page.bird=p
	var start: Vector3=page.bird
	page.bird=page.bird.move_toward(p,dt*5.28)
	var diff: Vector3=page.bird-start
	site.goose.position=page.bird+Vector3.UP*(0.11*absf(sin(clock*7.2)))
	if diff.length()>0.01: site.goose.rotation.y=atan2(diff.x,diff.z)
	if page.back:
		site.parcel.visible=true
		site.parcel.position=site.goose.position+Vector3(0,0.63,0.57).rotated(Vector3.UP,site.goose.rotation.y)
