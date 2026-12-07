extends Control

signal action(id: String)

const INK := Color("#102323")
const PAPER := Color("#f2ebd6")
const MINT := Color("#8ce1c0")
const GOLD := Color("#dcb572")
const MUTED := Color("#aebfb6")
const VERMILION := Color("#eb825a")
const SANS := preload("res://remnant/ui/sans.ttf")
const SERIF := preload("res://remnant/ui/serif.ttf")

var rail: VBoxContainer
var toast: Label
var status_line: Label
var objective: Label
var interaction: Label
var ammo_label: Label
var vitality: Label
var compass: Label
var sight: Label
var active_page := ""

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var skin := Theme.new()
	skin.default_font = SANS
	skin.default_font_size = 15
	theme = skin

func _clear(page: String) -> void:
	active_page = page
	for child in get_children():
		remove_child(child)
		child.queue_free()
	toast = null
	mouse_filter = Control.MOUSE_FILTER_IGNORE if page == "field" else Control.MOUSE_FILTER_STOP

func _style(color: Color, border := Color.TRANSPARENT) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border
	box.set_border_width_all(1)
	return box

func _panel(x: float,y: float,w: float,h: float,ax: float,ay: float, color: Color) -> Panel:
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	panel.set_anchor(SIDE_LEFT, ax)
	panel.set_anchor(SIDE_RIGHT, ax)
	panel.set_anchor(SIDE_TOP, ay)
	panel.set_anchor(SIDE_BOTTOM, ay)
	panel.offset_left=x
	panel.offset_top=y
	panel.offset_right=x+w
	panel.offset_bottom=y+h
	panel.add_theme_stylebox_override("panel",_style(color))
	return panel

func _stack(parent: Control, x: int, y: int, w: int, gap: int) -> VBoxContainer:
	var v := VBoxContainer.new()
	parent.add_child(v)
	v.position=Vector2(x,y)
	v.custom_minimum_size.x=w
	v.mouse_filter=Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation",gap)
	return v

func _label(parent: Node, value: String, size_px: int, color := PAPER, serif := false) -> Label:
	var item := Label.new()
	parent.add_child(item)
	item.text=value
	item.add_theme_font_size_override("font_size",size_px)
	item.add_theme_color_override("font_color",color)
	if serif:
		var variation := FontVariation.new()
		variation.base_font=SERIF
		variation.fallbacks=[SANS]
		item.add_theme_font_override("font",variation)
	item.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return item

func _copy(parent: Node, value: String, size_px := 15) -> Label:
	var para := _label(parent,value,size_px,MUTED)
	para.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	return para

func _line(parent: Node) -> void:
	var line := ColorRect.new()
	line.color=Color("#64796d80")
	line.custom_minimum_size.y=1
	line.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)

func _button(parent: Node, caption: String, id: String, strong := false) -> Button:
	var b := Button.new()
	parent.add_child(b)
	b.text=caption
	b.custom_minimum_size.y=36
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	var normal := _style(GOLD if strong else Color("#203530"),Color("#526459"))
	normal.content_margin_left=14
	normal.content_margin_right=14
	b.add_theme_stylebox_override("normal",normal)
	b.add_theme_stylebox_override("hover",_style(Color("#f1cd88") if strong else Color("#39534a"),MINT))
	b.add_theme_stylebox_override("pressed",_style(MINT))
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		b.add_theme_color_override(state,INK if strong or state=="font_pressed_color" else PAPER)
	b.pressed.connect(func(): action.emit(id))
	return b

func _row(parent: Node) -> HBoxContainer:
	var h := HBoxContainer.new()
	parent.add_child(h)
	h.add_theme_constant_override("separation",8)
	return h

func _menu_background(page: String, width := 425) -> void:
	_clear(page)
	var pane := _panel(0,0,width,1200,0,0,Color("#0d201fed"))
	_panel(width-3,0,3,1200,0,0,Color("#ae965f"))
	rail=_stack(pane,34,25,width-68,8)

func home(data: Dictionary, note := "") -> void:
	_menu_background("home",443)
	_label(rail,"拾 遗 阁     /     城 市 裂 隙 档 案",13,GOLD)
	_label(rail,"尘渊行者",58,PAPER,true)
	_label(rail,"R E M N A N T   W A L K E R",14,MINT)
	_line(rail)
	_label(rail,"老城三号线",30,PAPER,true)
	_label(rail,"青铜诡面站     /     D 级裂隙",17,GOLD)
	_copy(rail,"三号线已停运，地下的报站声还在继续。界安局最后一支先遣队，只送回了两节应急电池的位置。")
	_label(rail,"本次委托",15,MINT)
	_copy(rail,"找齐电池，从东侧维修井撤离。也可以走西门，查明是谁在祭坛里报站。")
	_line(rail)
	var state := "已封印" if data.closed else ("倒灌" if int(data.crisis)>=3 else "裂隙开放")
	_label(rail,"%s   ·   危机 %d / 3   ·   店款 %d 元" % [state,data.crisis,data.money],15,GOLD)
	_button(rail,"进入封印演练   →" if data.closed else ("受领紧急处置   →" if int(data.crisis)>=3 else "进入青铜诡面站   →"),"start",true)
	var row := _row(rail)
	_button(row,"鉴宝工作台","shop")
	_button(row,"行动手册","guide")
	if not note.is_empty():
		_copy(rail,note,13)
	var signpost := _panel(-315,-79,285,46,1,1,Color("#102524d9"))
	_label(_stack(signpost,15,9,258,0),"营业中    /    拾遗阁 · 古玩修复",17,GOLD)

func guide() -> void:
	_menu_background("guide",485)
	_label(rail,"拾遗阁   /   出勤准备",14,MINT)
	_label(rail,"行动手册",43,PAPER,true)
	for line in ["WASD 移动　鼠标环视　方向键辅助转向","左键 射击　右键 近战　R 换弹","空格 闪避　X 跳跃　F 手电　V 切换人称","E 调查、拿取或操作　Q 使用火蜥蜴胸针","Tab 整理背包　M 查线路　Esc 暂停"]:
		_label(rail,line,17)
	_line(rail)
	_copy(rail,"枪声会把傩面犬引过来。橱窗里的诡面人偶怕光。重甲卫正面举盾，冲锋过后会露出弱点。")
	_copy(rail,"乾坤匣有两格，可在背包中存入小件古物。普通撤离保住身上物资；提交镇魂柱封印即可保住城市进度。")
	_button(rail,"回到拾遗阁","home",true)

func shop(profile: Dictionary, note: String) -> void:
	_menu_background("shop",500)
	_label(rail,"拾遗阁    /    库房账册",14,GOLD)
	_label(rail,"鉴宝工作台",39,PAPER,true)
	_label(rail,"店款 %d 元   ·   封印功绩 %d" % [profile.money,profile.merit],18,MINT)
	var listed: Array=[]
	for item in profile.stock:
		listed.append(str(item.label))
	_copy(rail,"库房（%d）  %s" % [listed.size(),"尚无带回的古物" if listed.is_empty() else "、".join(listed).left(64)])
	var items: Array=[]
	for item in profile.display:
		items.append(str(item.label))
	_copy(rail,"展柜（%d）  %s" % [items.size(),"空" if items.is_empty() else "、".join(items).left(55)])
	_line(rail)
	var row := _row(rail)
	_button(row,"鉴定一件","appraise")
	_button(row,"出售一件","sell")
	_button(row,"陈列一件","exhibit")
	_button(rail,"火蜥蜴胸针    ·    %s" % ("已佩戴" if profile.brooch else "未佩戴"),"brooch")
	_button(rail,"购买下次行动补给    ·    已备 %d 份" % int(profile.kit),"kit")
	_copy(rail,note if note else "完整带出蒙尘古物，或在行动中将小件藏入乾坤匣，即可在此鉴定。")
	_button(rail,"返回店面","home",true)

func field() -> void:
	_clear("field")
	var mission := _stack(_panel(18,16,440,82,0,0,Color("#102320e0")),13,7,419,0)
	status_line=_label(mission,"",13,MINT)
	objective=_label(mission,"",16,PAPER)
	compass=_label(mission,"",12,GOLD)
	var health := _stack(_panel(18,-68,268,52,0,1,Color("#102320e0")),13,6,245,0)
	vitality=_label(health,"",15,PAPER)
	_label(health,"生命    /    耐力    /    奇物",12,MUTED)
	var ammo := _stack(_panel(-234,-68,216,52,1,1,Color("#102320e0")),13,6,194,0)
	ammo_label=_label(ammo,"",16,PAPER)
	_label(ammo,"弹匣 / 备弹     ·     [R] 换弹",12,MUTED)
	var center := _panel(-9,-16,18,32,0.5,0.5,Color.TRANSPARENT)
	sight=_label(center,"+",22,PAPER)
	sight.add_theme_constant_override("outline_size",3)
	var prompt := _panel(-230,-97,460,28,0.5,1,Color.TRANSPARENT)
	interaction=_label(prompt,"",17,GOLD)
	interaction.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	interaction.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	interaction.add_theme_constant_override("outline_size",5)
	var hint := _panel(-300,-156,600,42,0.5,1,Color.TRANSPARENT)
	toast=_label(hint,"",16,PAPER)
	toast.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	toast.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	toast.add_theme_constant_override("outline_size",5)

func overlay(title: String, sub: String) -> void:
	_clear("overlay")
	_panel(0,0,4096,2160,0,0,Color("#0a171686"))
	var pane := _panel(-320,-292,640,584,0.5,0.5,Color("#152a28fa"))
	rail=_stack(pane,24,14,592,6)
	_label(rail,"界 安 局    /    老 城 三 号 线",12,GOLD)
	_label(rail,title,31,PAPER,true)
	if sub: _copy(rail,sub,15)
	_line(rail)

func bag(run, note: String) -> void:
	overlay("随身物资","主包 %d 格    ·    总重 %.1f    ·    乾坤匣在阵亡时保住小件古物。" % [run.grid_used(),run.weight()])
	for item in run.bag:
		var place := "匣内" if item.safe else "背包"
		var row := _row(rail)
		_button(row,"%s    ·    %s    ·    %d 格" % [item.label,place,item.slots],"safe/"+str(item.id))
		if item.kind not in ["battery1","battery2"]:
			_button(row,"丢弃","discard/"+str(item.id))
	if run.bag.is_empty(): _copy(rail,"还没有拿到随身物资。应急医疗箱可直接补给。")
	if note: _copy(rail,note,13)
	_button(rail,"继续行动   [Tab]","resume",true)

func map_page(zone: String, recon: String) -> void:
	overlay("三号线路图","当前区域   %s" % zone)
	_label(rail,"A     安检大厅",21,GOLD)
	_label(rail,"├─  B1  左翼商业街      古董与失物金库",17,PAPER)
	_label(rail,"└─  B2  右翼控制室      监控与稳定电池 Ⅰ",17,PAPER)
	_label(rail,"                  ↓   检票闸机 / 破损通道",15,MUTED)
	_label(rail,"C     主站台        一号车厢 · 电池 Ⅱ",21,GOLD)
	_label(rail,"东 → 维修竖井      两节电池启动后坚守 25 秒",16,MINT)
	_label(rail,"西 → 青铜防爆门   重甲卫持有站长令",16,MUTED)
	_label(rail,"D     祭坛 → 镇魂柱 → 紧急电梯",19,GOLD)
	if recon: _copy(rail,recon)
	_button(rail,"收起线路图   [M]","resume",true)

func pause_page() -> void:
	overlay("行动暂歇","WASD 移动　鼠标环视　左键射击　右键近战　E 交互　Q 胸针　F 手电　V 切人称")
	_button(rail,"继续行动","resume",true)
	_button(rail,"查看线路与撤离条件","map")
	_button(rail,"整理随身物资","bag")
	_button(rail,"放弃本次行动并结算","abandon")

func results(data: Dictionary) -> void:
	_menu_background("result",520)
	_label(rail,"拾遗阁    /    本次出勤回执",14,MINT)
	_label(rail,"撤离成功" if data.survived else "行动失联",44,PAPER,true)
	_label(rail,str(data.reason),20,GOLD)
	_copy(rail,"裂隙已封印，街区恢复平静。" if data.sealed else "裂隙仍在，返店可在地图上查看危机进度。")
	var goods: Array=[]
	for item in data.kept:
		goods.append(str(item.label) if item is Dictionary else str(item))
	_copy(rail,"留存物资   %s" % ("无" if goods.is_empty() else "、".join(goods)))
	_copy(rail,"遗失 %d 件    ·    本次报酬 %d 元" % [data.lost.size(),data.reward])
	if data.replay: _label(rail,"演练回执    ·    物资与功绩独立",15,MINT)
	_button(rail,"回拾遗阁查看战利品   →","home",true)
