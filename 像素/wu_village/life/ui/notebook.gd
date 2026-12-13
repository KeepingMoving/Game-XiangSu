extends "../../ui/paper.gd"
## 印刷菜单只持有焦点和意图，选择通过调用者提供的回调提交。
var page := ""
var layer := Control.new()
var panel: Panel
var buttons: Array[Button] = []
var closing := Callable()
var back := Callable()
var _rows: Array = []
var _index := 0
var _choices: Array = []
var _head := ""
var _copy := ""
var _foot := ""
var _close := true
var _map: Control
var _width := 738
var _ink := Color("264339")

func _ready() -> void:
	super._ready()
	add_child(layer)
	layer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	layer.mouse_filter = MOUSE_FILTER_STOP
	layer.hide()
	resized.connect(_layout)

func _layout() -> void:
	if is_instance_valid(panel):
		panel.position = ((size-panel.size)*0.5).floor()

func opened() -> bool:
	return not page.is_empty()

func dismiss() -> void:
	page = ""
	back = Callable()
	layer.hide()
	_reset()
	if closing.is_valid(): closing.call()

func _reset() -> void:
	_map = null
	panel = null
	for child in layer.get_children():
		layer.remove_child(child)
		child.queue_free()
	buttons.clear()
	_rows.clear()

func show_page(id: String,title: String,content: String,options: Array,footnote:="",return_to:=Callable(),map: Control=null,can_close:=true) -> void:
	_reset()
	page = id
	_head = title
	_copy = content
	_foot = footnote
	_choices = options
	_close = can_close
	back = return_to
	_index = 0
	_map = map
	var map_width := 488 if _map else 0
	_width = 660+map_width if _map else 752
	var count := mini(_choices.size(),8)
	card(layer,Vector2.ZERO,size,Color(0.04,0.12,0.105,0.53),INK,0).set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	panel = ticket(layer,Vector2.ZERO,Vector2(_width,604))
	layer.show()
	var inset := 42.0
	var header := card(panel,Vector2(inset,28),Vector2(48,48),RED,RED,0)
	card(header,Vector2(4,4),Vector2(40,40),RED,PAPER,1)
	words(header,"吴",Vector2.ZERO,header.size,24,LIGHT,true)
	words(panel,title,Vector2(inset+68,26),Vector2(_width-245,52),29,INK)
	if _close:
		button(panel,"返回  Esc",Vector2(_width-154,32),Vector2(113,41),escape,false,16)
	rule(panel,Vector2(inset,93),Vector2(_width-2*inset,2),INK)
	if _map:
		panel.add_child(_map)
		_map.position = Vector2(inset,106)
		_map.size = Vector2(456,454)
		inset += map_width
	var area := _width-inset-42
	# 导出后中文按实际标点、空格换行，逐段字宽相加会漏算一行。
	var text := words(panel,"",Vector2(inset,107),Vector2(area,1),19,_ink)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	text.add_theme_constant_override("line_spacing",5)
	text.text = content
	var columns := 1 if count<=3 and text.get_line_count()<=3 and _map==null else 2
	var row_count := ceili(count/float(columns))
	var tail := 73+row_count*57+(47 if _choices.size()>8 else 0)
	var fixed := 107+19+tail
	var size_px := 19
	var lines_px := ceili(text.get_minimum_size().y)
	while fixed+lines_px>692 and size_px>15:
		size_px -= 1
		text.add_theme_font_size_override("font_size",size_px)
		text.add_theme_constant_override("line_spacing",2)
		lines_px = ceili(text.get_minimum_size().y)
	text.size = Vector2(area,lines_px)
	var height := maxi(604 if _map else 335,fixed+lines_px)
	if _choices.size()>8: height = maxi(height,562)
	panel.size.y = height
	_layout()
	var y := height-tail
	if _choices.size()>8:
		button(panel,"上页",Vector2(_width-255,height-117),Vector2(96,36),_flip.bind(-1),false,16)
		button(panel,"下页",Vector2(_width-141,height-117),Vector2(98,36),_flip.bind(1),false,16)
		var pages := words(panel,"",Vector2(inset,height-116),Vector2(130,36),16,BROWN)
		pages.name = "Pages"
	var w := (area-(columns-1)*12)/columns
	for i in count:
		var xy := Vector2(inset+(i%columns)*(w+12),y+floori(i/float(columns))*57)
		var b := button(panel,"",xy,Vector2(w,47),choose.bind(i),true,18)
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.focus_entered.connect(_highlight.bind(i))
		buttons.append(b)
	rule(panel,Vector2(inset,height-68),Vector2(area,1),MUTED)
	var bottom := words(panel,footnote if footnote!="" else "数字快选    ·    方向键移动    ·    回车确认",Vector2(inset,height-64),Vector2(area,42),16,BROWN)
	bottom.clip_text = true
	_refresh()

func _highlight(i: int) -> void:
	if is_instance_valid(_map): _map.highlight(_index+i)

func _refresh() -> void:
	for i in buttons.size():
		var shown := i+_index<_choices.size()
		buttons[i].visible = shown
		if shown:
			var label: String = _choices[i+_index][0]
			buttons[i].text = "%d   %s"%[i+1,label]
			var px := 18
			while px>14 and FONT.get_string_size(buttons[i].text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>buttons[i].size.x-32: px -= 1
			buttons[i].add_theme_font_size_override("font_size",px)
	if _choices.size()>8:
		panel.get_node("Pages").text = "第 %d / %d 页"%[floori(_index/8.0)+1,ceili(_choices.size()/8.0)]
	if not buttons.is_empty(): buttons[0].grab_focus()

func open_at(row: int) -> void:
	if row<0 or row>=_choices.size(): return
	_index = floori(row/8.0)*8
	_refresh()
	buttons[row-_index].grab_focus()
	_highlight(row-_index)

func _flip(dir: int) -> void:
	var pages := ceili(_choices.size()/8.0)
	if pages<=1: return
	_index = wrapi(floori(_index/8.0)+dir,0,pages)*8
	_refresh()

func choose(row: int) -> void:
	if not opened() or row<0 or row>=buttons.size() or row+_index>=_choices.size(): return
	var callback: Callable = _choices[row+_index][1]
	if callback.is_valid(): callback.call()

func escape() -> void:
	if not _close: return
	if back.is_valid(): back.call()
	else: dismiss()

func input_key(k: int) -> void:
	if page=="fold" and k in [KEY_E,KEY_SPACE,KEY_ENTER,KEY_KP_ENTER,KEY_ESCAPE]:
		choose(0)
		return
	if k==KEY_ESCAPE: escape()
	elif k>=KEY_1 and k<=KEY_8: choose(k-KEY_1)
	elif k in [KEY_PAGEDOWN,KEY_BRACKETRIGHT]: _flip(1)
	elif k in [KEY_PAGEUP,KEY_BRACKETLEFT]: _flip(-1)
	elif k in [KEY_B,KEY_TAB,KEY_M,KEY_H] and _close: dismiss()
	else: navigate(k)
