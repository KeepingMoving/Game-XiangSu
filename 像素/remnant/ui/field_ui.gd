extends "res://remnant/ui/folio.gd"

const MiniMap = preload("res://remnant/ui/station_map.gd")
const Desk = preload("res://remnant/ui/desk_view.gd")

func field() -> void:
	_clear("field")
	var mission := _stack(_panel(16,14,426,87,0,0,Color("#132522ef")),12,7,403,0)
	status_line = _label(mission,"",14,MINT)
	objective = _label(mission,"",17,PAPER)
	compass = _label(mission,"",13,GOLD)
	var cart := _panel(-188,14,172,142,1,0,Color("#0f2221ec"))
	_label(_stack(cart,10,4,156,0),"已探区域    N ↑",12,GOLD)
	map_view = MiniMap.new()
	cart.add_child(map_view)
	map_view.position = Vector2(7,23)
	map_view.size = Vector2(158,112)
	map_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var health := _stack(_panel(16,-78,378,63,0,1,Color("#132522ed")),12,5,353,1)
	vitality = _label(health,"",16,PAPER)
	mode_label = _label(health,"",13,MINT)
	var pack := _stack(_panel(-256,-78,240,63,1,1,Color("#132522ed")),10,5,220,1)
	ammo_label = _label(pack,"",17,PAPER)
	action_text = _label(pack,"",12,GOLD)
	sight = _label(self,"",17,MINT)
	var prompt := _panel(-307,-114,614,31,0.5,1,Color.TRANSPARENT)
	interaction = _label(prompt,"",18,GOLD)
	interaction.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	interaction.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interaction.add_theme_constant_override("outline_size",5)
	var hint := _panel(-346,-166,692,45,0.5,1,Color.TRANSPARENT)
	toast = _label(hint,"",16,PAPER)
	toast.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.add_theme_constant_override("outline_size",5)
	progress = ProgressBar.new()
	progress.show_percentage = false
	progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var container := _panel(-130,-86,260,6,0.5,1,Color.TRANSPARENT)
	container.add_child(progress)
	progress.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	progress.add_theme_stylebox_override("fill",_style(GOLD))
	progress.add_theme_stylebox_override("background",_style(INK))
	progress.hide()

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
