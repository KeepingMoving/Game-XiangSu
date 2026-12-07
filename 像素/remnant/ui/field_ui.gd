extends "res://remnant/ui/folio.gd"

signal walking_changed(axis: Vector2)
const Desk = preload("res://remnant/ui/desk_view.gd")
const Instruments = preload("res://remnant/ui/tactical_hud.gd")
var instruments: Instruments

func field() -> void:
	_clear("field")
	instruments=Instruments.new()
	add_child(instruments)
	instruments.action_requested.connect(func(id: String):action.emit(id))
	instruments.walking_changed.connect(func(axis: Vector2):walking_changed.emit(axis))

func bag(game, note: String = "", selected: String = "") -> void:
	_overlay("随身行囊","已用 %d / 30 格    ·    %.1f / 20 kg    ·    电池和站长令使用任务专槽" % [game.grid_used(),game.weight()])
	var grid := preload("res://remnant/ui/bag_grid.gd").new()
	rail.add_child(grid)
	grid.populate(game.bag,selected)
	grid.chosen.connect(func(id: String):action.emit(id))
	var rows := _scroll(rail,Vector2(575,110))
	for item in game.bag:
		var h := _row(rows)
		_label(h,"%s    %d 格" % [item.label,item.slots],16)
		_button(h,"旋转","turn/"+str(item.id))
		_button(h,"丢弃","discard/"+str(item.id))
	if game.bag.is_empty(): _copy(rows,"行囊里还没有战利品。留形时掉落的行囊，会留在这座车站。")
	var h := _row(rail)
	for id in game.available_artifacts():
		_button(h,Desk.ART_NAMES.get(id,id)+" Q","equip0/"+str(id))
		if game.second_slot_open(): _button(h,"E","equip1/"+str(id))
	if note: _copy(rail,note)
	_button(rail,"继续行动   [ Tab ]","resume",true)

func map_page(location: String, game, snapshot: String) -> void:
	_overlay("青铜诡面站","当前位置　  "+location)
	_label(rail,"A 安检厅  →  B1 商业街 / B2 站务控制室",18,GOLD)
	_label(rail,"B3 失物金库  ·  从商业街或控制室找开锁线索",15)
	_label(rail,"C1 站台  →  C2 黑鸦车厢  →  C3 悬空车厢",18,GOLD)
	_copy(rail,Desk.ROUTES[clampi(game.visit,1,3)-1])
	_label(rail,"D 神树祭坛  →  镇魂柱  →  X3 紧急电梯",18,GOLD)
	_copy(rail,"C2 的站长令能开祭坛门。进入战斗后入口关闭，摧毁核心后最多还有 45 秒。")
	if snapshot: _copy(rail,snapshot)
	_button(rail,"收起线路图   [ M ]","resume",true)

func pause_page() -> void:
	_overlay("行动暂停","此时行动时钟停住，下潜进度已保存。同一浏览器和地址可接续行动。")
	_button(rail,"继续下潜","resume",true)
	_button(rail,"线路与撤离条件","map")
	_button(rail,"整理行囊","bag")
	_button(rail,"无字账册","journal")
	_button(rail,"操作与镜头设置","settings")
	_button(rail,"主动放弃本次下潜…","abandon_prompt")
