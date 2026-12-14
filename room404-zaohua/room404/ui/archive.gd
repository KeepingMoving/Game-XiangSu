extends RefCounted

const Print := preload("res://room404/ui/print_shop.gd")
const Photo := preload("res://room404/ui/negative.gd")
const Desk := preload("res://room404/ui/desk.gd")
var p: Print
var scroll: ScrollContainer


func _init(printer: Print) -> void:
	p = printer


func open(owner: Control, game: Variant, compact: bool, grid: bool, selected: int, impact := Callable()) -> void:
	p.stock(owner,Rect2(Vector2.ZERO,owner.size),Color.WHITE,false,true)
	var stage := p.layer(owner,Rect2((owner.size-Vector2(1920,1080))*.5,Vector2(1920,1080)))
	var failed: bool = game.panel in ["fail","betrayal"]
	_props(stage)
	var headline := "404 室作死档案"
	if failed:
		headline = "双向背刺！" if game.panel=="betrayal" else "合同作废！"
	if compact and failed:
		p.button(stage,Rect2(290,23,643,103),"bill","违约收据",p.GREEN if not grid else p.DARK,40)
		p.button(stage,Rect2(985,23,643,103),"photos","作死图鉴    %d / 17" % game.unlocked.size(),p.GREEN if grid else p.DARK,40)
	else:
		var torn := p.layer(stage,Rect2(598,32,691,134),-3.4)
		p.shadow(torn,Rect2(0,0,691,134))
		p.stock(torn,Rect2(0,0,691,134))
		var stamp := p.imprint(torn,Rect2(16,13,659,108),headline,p.OXIDE,0,76)
		if impact.is_valid():
			stamp.modulate.a = 0
			stamp.create_tween().tween_property(stamp,"modulate:a",1.0,.11).set_delay(.19)
			var drop := torn.create_tween().set_parallel()
			drop.tween_property(torn,"position:y",32.0,.21).from(-134.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			drop.tween_property(torn,"rotation_degrees",-3.4,.24).from(4.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not compact or not grid:
		_sheet(stage,game,selected,compact,impact)
	if not compact or grid:
		_photos(stage,game,selected,compact)
	var back := p.button(stage,Rect2(1051,942,539,110),"menu" if failed else "back","返回主菜单",Color("61412d"),39,"",true)
	if failed:
		p.button(stage,Rect2(316,942,602,110),"retry","从第 %d 晚快速续租" % game.retry_night(),p.GREEN,40,"retry",true).grab_focus()
	else:
		back.position.x = 687
		back.grab_focus()


func _props(owner: Control) -> void:
	var folder := p.layer(owner,Rect2(1421,-20,613,313),11)
	p.shadow(folder,Rect2(0,0,613,313))
	p.stock(folder,Rect2(0,0,613,313),Color("c69c61"))
	p.imprint(folder,Rect2(57,73,320,77),"物业留存联",Color("70391d"),-5,42)
	for x in [403,441]:
		p.flat(folder,Rect2(x,0,8,313),Color("952a18"))
		p.flat(folder,Rect2(x+2,0,2,313),Color("d05539"))
	p.place(Desk.new(),owner,Rect2(0,0,1920,1080))


func _sheet(owner: Control, game: Variant, index: int, compact: bool, impact: Callable) -> void:
	var box := Rect2(137,247,690,620)
	if compact:
		box = Rect2(383,209,1154,655)
	var page := p.clipboard(owner,box,-3.6 if not compact else -1)
	var w := box.size.x
	var fail: bool = game.panel in ["fail","betrayal"]
	var now: bool = fail and game.failure == index
	var backstab: bool = now and game.panel=="betrayal"
	p.center_fit(page,Rect2(38,37,w-76,85),"404 室违约扣款通知单" if now else "404 室违约档案副本",55 if compact else 47,p.OXIDE,2)
	p.flat(page,Rect2(48,131,w-96,5),p.OXIDE)
	p.flat(page,Rect2(48,141,w-96,2),p.OXIDE)
	if index<0:
		p.centered(page,Rect2(0,243,w,68),"尚无违约记录",41,p.GREEN)
		p.centered(page,Rect2(0,331,w,57),"押金完好无损。房东有点失望。",29,p.INK)
		return
	var entry: Dictionary = game.endings[index]
	var title: String = "双向背刺" if backstab else entry.title
	var reason: String = "室友连夜整理了举报材料。房东吞了押金，一千元看房补贴也泡了汤。" if backstab else entry.reason
	var sub := "单据编号    NO. 0404–%03d" % index
	if now:
		sub = "入住时间    第 %d 晚  ·  %s" % [game.night, "06:55" if game.night==7 else "02:15"]
	p.text(page,Rect2(49,163,w-98,56),sub,34 if compact else 28)
	p.text(page,Rect2(49,222,w-98,64),"#%02d    %s" % [index,title],43 if compact else 37,p.INK,2)
	p.text(page,Rect2(49,295,w-98,50),"扣押金 ¥300，奖金作废" if index==16 else "扣款金额    ¥300",35 if compact else 30)
	var seal := p.imprint(page,Rect2(w-277,281,219,65),"押金充公",p.OXIDE,-14,41)
	if now and impact.is_valid():
		_land(page,seal,impact)
	p.text(page,Rect2(49,346,w-98,125),reason,38 if compact else 29,p.INK,1,HORIZONTAL_ALIGNMENT_LEFT,true)
	var section := 494 if compact else 470
	for j in int((w-98)/17):
		p.flat(page,Rect2(49+j*17,section,10,2),p.OXIDE)
	p.text(page,Rect2(49,section+9,w-98,119),"[复盘]  "+str(entry.hint),36 if compact else 28,p.OXIDE,1,HORIZONTAL_ALIGNMENT_LEFT,true)


# Only the first visit to the receipt gets the physical stamp. The board owns
# the timeline, so navigating away also cancels any unplayed Foley cues.
func _land(page: Control, seal: Control, impact: Callable) -> void:
	var at := page.position
	var tilt := page.rotation_degrees
	var drops := page.create_tween()
	drops.tween_property(page,"position",at,.13).from(at+Vector2(-135,-115)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	drops.parallel().tween_property(page,"rotation_degrees",tilt,.13).from(tilt-6)
	drops.tween_callback(impact.bind("paper"))
	seal.modulate.a = 0
	drops.tween_interval(.06)
	drops.tween_property(seal,"scale",Vector2(.92,.88),.12).from(Vector2(2.8,2.8)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	drops.parallel().tween_property(seal,"modulate:a",1.0,.12).from(0.0)
	drops.parallel().tween_property(seal,"rotation_degrees",-14.0,.12).from(-24.0)
	drops.tween_callback(impact.bind("stamp"))
	drops.tween_property(page,"position",at+Vector2(-3,8),.03)
	drops.parallel().tween_property(seal,"scale",Vector2(1.09,1.05),.04)
	drops.tween_property(page,"position",at,.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	drops.parallel().tween_property(seal,"scale",Vector2.ONE,.08)


func _photos(owner: Control, game: Variant, selected: int, compact: bool) -> void:
	var box := Rect2(918,205,907,677)
	if compact:
		box = Rect2(289,170,1342,712)
	var n := p.layer(owner,box,1.9 if not compact else .3)
	var w := box.size.x
	var frame := Rect2(Vector2.ZERO,box.size)
	p.shadow(n,frame)
	p.stock(n,frame.grow(10),Color("85582e"))
	p.stock(n,frame.grow(6),Color("dbc191"))
	p.stock(n,frame,Color("d4af77"),true)
	p.text(n,Rect2(41,7,w-100,73),"404 室作死图鉴     %d / 17" % game.unlocked.size(),39,p.INK,2)
	p.text(n,Rect2(w-334,15,282,60),"点照片查看扣款单",26,p.INK,1,HORIZONTAL_ALIGNMENT_RIGHT)
	p.flat(n,Rect2(38,78,w-76,4),Color("72432699"))
	scroll = ScrollContainer.new()
	scroll.name = "Photographs"
	scroll.position = Vector2(27,97)
	scroll.size = Vector2(w-52,box.size.y-109)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	n.add_child(scroll)
	var strip := Control.new()
	var cell_height := 200 if compact else 188
	strip.custom_minimum_size = Vector2(w-80,cell_height*6)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.add_child(strip)
	var cw := floorf((w-80.0)/3.0)
	for i in 17:
		var is_open: bool = i in game.unlocked
		var rect := Rect2(cw*(i%3)+11, floori(float(i)/3.0)*cell_height+7,cw-23,cell_height-19)
		var card := p.layer(strip,rect,1.15 if i%2 else -1.4)
		var whole := Rect2(Vector2.ZERO,rect.size)
		p.flat(card,Rect2(Vector2(4,7),rect.size),Color("42251175"))
		if selected == i:
			p.flat(card,whole.grow(5),p.OXIDE)
		p.flat(card,whole,Color("ffe3a0") if is_open and i==16 else p.PAPER)
		var icon := Photo.new()
		icon.index = i if is_open else 17
		p.place(icon,card,Rect2(10,10,rect.size.x-20,rect.size.y-56))
		var title := "#%02d  " % i + (str(game.endings[i].title) if is_open else "未解锁")
		p.center_fit(card,Rect2(7,rect.size.y-47,rect.size.x-14,47),title,29 if compact else 24,p.INK,1)
		if is_open:
			p.hit(card,whole,"photo_%d" % i,title)
	if selected>=9:
		scroll.set_deferred("scroll_vertical",floori(float(selected)/3.0)*cell_height-cell_height)
