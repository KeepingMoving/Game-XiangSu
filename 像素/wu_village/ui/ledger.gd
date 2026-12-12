extends "paper.gd"
## A view over the current morning. No capacity, transactions, or actions are stored here.
signal closed
const Icon := preload("item_icon.gd")
const TABS := ["全部","首签","工具","食物"]
const NOTES := {
	"starter": ["老槐树下摸到的第一签。","这回先用手摇轮，签上的本事还没开放。"],
	"shovel": ["和首签一起领到的铁锹。","交差时，吴大爷没说要把锹还回去。"],
	"ice_pop": ["吴大爷额外给的一根冰棍。","接了大爷的话茬，挎包里多了点凉快。"]
}
const LEAF := Vector2(472,480)
const CELL := 128
var _all: Array[Dictionary] = []
var _shown: Array[Dictionary] = []
var _tab := 0
var _page_selection := {}
var _selected := 0
var _rail: Array[Button] = []
var _slots: Control
var _right: Control
var _icons: Array[Control] = []


static func items(view: Dictionary) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	if view.get("starter","") != "":
		rows.append({"kind":"starter","name":view.starter,"category":TABS[1],"count":1})
	for kind: String in ["shovel","ice_pop"]:
		var count := int(view.get(kind,0))
		if count > 0:
			rows.append({"kind":kind,"count":count,"name":"破铁锹" if kind == "shovel" else "冰棍",
				"category":TABS[2] if kind == "shovel" else TABS[3]})
	return rows


func _ready() -> void:
	super._ready()
	hide()


func open(view: Dictionary) -> void:
	wipe()
	_all = items(view)
	_rail.clear()
	_page_selection.clear()
	var book := ticket(self,Vector2(-LEAF.x,-LEAF.y/2),Vector2(2*LEAF.x,LEAF.y))
	for x in [-12,-8,-4,0,4,8]:
		rule(book,Vector2(LEAF.x+x,3),Vector2(4,LEAF.y-6),Color(BROWN,0.03*(3-absf(x+2)/4.0)))
	rule(book,Vector2(LEAF.x-1,3),Vector2(2,LEAF.y-6),Color(BROWN,0.36))
	rule(book,Vector2(LEAF.x-11,LEAF.y-14),Vector2(22,38),RED)
	words(book,"随身物品",Vector2(44,29),Vector2(214,46),30,INK)
	var total := words(book,"共 %d 种" % _all.size(),Vector2(272,35),Vector2(156,40),18,BROWN)
	total.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rule(book,Vector2(44,88),Vector2(384,2),INK)
	for i in TABS.size():
		var item := _hotspot(book,"Category%d" % i,Vector2(44+i*96,92),Vector2(96,49),_filter.bind(i))
		item.text = TABS[i]
		item.add_theme_font_override("font",FONT)
		item.add_theme_font_size_override("font_size",19)
		item.add_theme_color_override("font_hover_color",RED)
		var line := card(item,Vector2(22,45),Vector2(52,4),RED,RED,0)
		line.name = "Underline"
		_rail.append(item)
	rule(book,Vector2(44,141),Vector2(384,1))
	_slots = _layer(book,Vector2(44,174))
	_status(book,"口碑",int(view.get("reputation",0)),337)
	_status(book,"吴大爷好感",int(view.get("affinity",0)),390)
	rule(book,Vector2(44,443),Vector2(384,1))
	_right = _layer(book,Vector2(LEAF.x+44,0))
	var close := button(book,"Esc    收好",Vector2(LEAF.x+272,390),Vector2(156,52),_close,false,18)
	close.name = "Close"
	close.focus_mode = Control.FOCUS_NONE
	close.add_theme_color_override("font_hover_color", RED)
	words(book,"上下切分类   左右选物品",Vector2(LEAF.x+44,393),Vector2(227,46),16,BROWN)
	_filter(0)
	show()


func _status(book: Panel, title: String, amount: int, y: int) -> void:
	rule(book, Vector2(44,y), Vector2(384,1))
	words(book,title,Vector2(48,y),Vector2(225,52),19,INK)
	var value := words(book,str(amount),Vector2(294,y),Vector2(128,52),21,RED)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _layer(parent: Node, xy: Vector2) -> Control:
	var layer := Control.new()
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.position = xy
	parent.add_child(layer)
	return layer


func _hotspot(parent: Node, id: String, xy: Vector2, wh: Vector2, callback: Callable) -> Button:
	var b := Button.new()
	b.name = id
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.flat = true
	b.position = xy
	b.size = wh
	for state in ["normal","pressed","hover"]:
		b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	b.pressed.connect(callback)
	parent.add_child(b)
	return b


func _clear(layer: Control) -> void:
	for child in layer.get_children():
		layer.remove_child(child)
		child.queue_free()


func _icon(parent: Node, kind: String, xy: Vector2, length: float) -> Control:
	var art := Icon.new()
	art.kind = kind
	art.position = xy
	art.size = Vector2.ONE * length
	parent.add_child(art)
	return art


func _filter(index: int) -> void:
	_tab = wrapi(index,0,TABS.size())
	for i in _rail.size():
		_rail[i].add_theme_color_override("font_color",RED if i == _tab else INK)
		_rail[i].get_node("Underline").visible = i == _tab
	_clear(_slots)
	_icons.clear()
	_shown.clear()
	for row in _all:
		if _tab == 0 or row.category == TABS[_tab]:
			_shown.append(row)
	if _shown.is_empty():
		words(_slots,"挎包还是空的" if _all.is_empty() else "这一类还没有物品",
			Vector2.ZERO,Vector2(384,CELL),21,BROWN,true)
	else:
		var width := CELL * _shown.size()
		card(_slots,Vector2.ZERO,Vector2(width,CELL),LIGHT,MUTED,1)
		for i in _shown.size():
			var row := _shown[i]
			if i: rule(_slots,Vector2(i*CELL,0),Vector2(1,CELL))
			var slot := _hotspot(_slots,"Slot%d" % i,Vector2(i*CELL,0),Vector2.ONE * CELL,_select.bind(i))
			slot.gui_input.connect(_hover.bind(i))
			_icons.append(_icon(slot,row.kind,Vector2.ONE * 2,CELL-4))
			words(slot,str(row.count),Vector2(94,89),Vector2(24,30),17,INK,true)
	_select(_page_selection.get(_tab,0))


func _hover(event: InputEvent, index: int) -> void:
	if event is InputEventMouseMotion and event.relative != Vector2.ZERO and index != _selected:
		_select(index)


func _select(index: int) -> void:
	_clear(_right)
	if _shown.is_empty():
		mark(_right,"fields",Vector2(72,113),Vector2(240,120))
		words(_right,"老槐庄",Vector2(0,249),Vector2(384,44),24,INK,true)
		return
	_selected = wrapi(index,0,_shown.size())
	_page_selection[_tab] = _selected
	for i in _icons.size():
		_icons[i].selected = i == _selected
	var row := _shown[_selected]
	_icon(_right,row.kind,Vector2(72,8),240)
	words(_right,row.name,Vector2(0,245),Vector2(294,44),28,INK)
	var tag := card(_right,Vector2(308,251),Vector2(76,34),RED,RED,0)
	words(tag,row.category,Vector2.ZERO,tag.size,17,LIGHT,true)
	var copy: Array = NOTES[row.kind]
	words(_right,copy[0],Vector2(0,290),Vector2(384,40),19,INK)
	rule(_right,Vector2(0,337),Vector2(384,1))
	words(_right,copy[1],Vector2(0,341),Vector2(384,40),17,BROWN)


func _close() -> void:
	if visible:
		hide()
		closed.emit()


func key(code: int) -> void:
	if not visible: return
	match code:
		KEY_TAB, KEY_ESCAPE: _close()
		KEY_LEFT: _select(_selected-1)
		KEY_RIGHT: _select(_selected+1)
		KEY_UP: _filter(_tab-1)
		KEY_DOWN: _filter(_tab+1)
