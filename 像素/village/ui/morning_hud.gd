extends Control

signal selected(index: int)

const INK := Color("203c39")
const PAPER := Color("fff2d0")
const GOLD := Color("ffcf65")
const RED := Color("bc452a")
const DARK := Color(0.047, 0.129, 0.133, 0.91)
const MILK := Color("fffaea")
const JADE := Color("89e0b1")
const Summary = preload("res://village/ui/summary.tscn")
const STEPS := {
	"reply":["01","去老槐树下找吴大爷"],
	"draw":["02","到树下免费抽取异能"],
	"pack":["03","对准沟里的钢卷，按 Q 装袋"],
	"place":["04","走上晨练垫，按 Q 放回钢卷"],
	"turn_in":["05","找吴大爷交差"],
	"complete":["番外","绕到绿桶后，回头看大爷"]
}
var font := SystemFont.new()
var strong := SystemFont.new()
var page := ""
var buttons: Array[Button] = []
var state: Dictionary
var stamina: float = 1.0
var focus_text: String = ""
var marker: Vector2
var offscreen: bool = false
var distance: float
var progress: float
var toast: String
var toast_time: float = 0.0
var notice: String
var header: String
var footer: String
var sheet: Control
var modal_rect: Rect2

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for face: SystemFont in [font, strong]:
		face.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans CJK SC", "SimHei"])
		face.allow_system_fallback = true
	strong.font_weight = 700

func present(snapshot: Dictionary) -> void:
	state = snapshot
	queue_redraw()

func flash(message: String, seconds: float = 3.1) -> void:
	toast = message
	toast_time = seconds

func _process(delta: float) -> void:
	if page.is_empty():
		toast_time = maxf(0, toast_time - delta)
	queue_redraw()

func track(camera: Camera3D, actor: Vector3, goal: Vector3) -> void:
	distance = actor.distance_to(goal)
	var local := camera.to_local(goal + Vector3.UP * 2.55)
	var point := camera.unproject_position(goal + Vector3.UP * 2.55)
	offscreen = local.z >= -0.05 or point.x < 64 or point.x > size.x - 64
	if local.z >= -0.05:
		point = Vector2(size.x if local.x > 0 else 0.0, size.y * 0.47)
	marker = point.clamp(Vector2(68, 154), size - Vector2(68,202))

func _box(rect: Rect2, fill: Color, r: int = 6, border: Color = Color.TRANSPARENT, width: int = 0) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(r)
	style.set_border_width_all(width)
	style.border_color = border
	draw_style_box(style, rect)

func _text(x: float, y: float, value: String, px: int, color: Color, bold: bool = false, center: bool = false) -> void:
	var face: Font = strong if bold else font
	if center:
		x -= face.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x / 2
	draw_string(face, Vector2(roundf(x),roundf(y)), value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func _draw() -> void:
	if state.is_empty():
		return
	var w := size.x
	var h := size.y
	var cx := w / 2.0
	var step: Array = STEPS[state.step]
	var done: bool = state.bin != "untouched"
	var label: String = "按 Tab 查看本次经历" if done else step[1]
	_box(Rect2(24,24,340,86), DARK, 9)
	_box(Rect2(33,33,51,68),RED,5)
	_text(58,60,"村",21,MILK,true,true)
	_text(58,87,"委",21,MILK,true,true)
	_text(101,54,"吴大爷的晨练",19,GOLD,true)
	_text(326,54,step[0] if state.step == "complete" else step[0]+" / 05",14,PAPER,false,true)
	_text(101,88,label,18,MILK,true)
	_box(Rect2(w-290,24,266,82), DARK, 9)
	_text(w-272,55,"口碑",17,GOLD,true)
	_text(w-210,56,str(state.reputation),24,MILK,true)
	_text(w-144,55,"吴大爷",17,GOLD,true)
	_text(w-71,56,str(state.affinity),24,MILK,true)
	_text(w-272,89,"他叫你",16,PAPER)
	_text(w-206,89,"「"+state.title+"」",18,JADE,true)
	if not done and page.is_empty():
		_draw_marker(marker)
	var c := Vector2(cx,h/2.0)
	draw_circle(c,5.5,Color(0.06,0.1,0.09,0.65),false,2.6,true)
	draw_circle(c,4.6,GOLD if focus_text else MILK,false,2.1,true)
	if progress > 0:
		draw_arc(c,21,-PI*0.5,TAU*progress-PI*0.5,50,GOLD,5,true)
	_box(Rect2(24,h-80,300,56),DARK)
	_text(40,h-55,"WASD  行走     Shift  跑     空格  跳",16,MILK,true)
	_box(Rect2(40,h-43,268,6),Color("42615a"),3)
	_box(Rect2(40,h-43,268*stamina,6),JADE if stamina>0.25 else GOLD,3)
	var help := "Tab   随身手册"
	if state.items.has("old_popsicle"):
		help = "G   吃冰棍      " + help
	help += "      Esc   暂停"
	var width := strong.get_string_size(help,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x + 36
	_box(Rect2(w-24-width,h-70,width,46),DARK)
	_text(w-6-width,h-40,help,16,MILK,true)
	if focus_text and page.is_empty():
		var length := strong.get_string_size(focus_text,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x + 48
		_box(Rect2(cx-length/2,h-155,length,50),DARK,8,GOLD,2)
		_text(cx,h-122,focus_text,20,GOLD,true,true)
	if toast_time > 0 and page.is_empty():
		var tw := strong.get_string_size(toast,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x + 44
		_box(Rect2(cx-tw/2,126,tw,46),PAPER,6,RED,2)
		_text(cx,156,toast,19,INK,true,true)
	if not page.is_empty():
		_draw_page()

func _draw_marker(p: Vector2) -> void:
	var symbol := "?" if state.step in ["reply","turn_in"] else "!"
	if offscreen:
		symbol = "‹" if p.x < size.x/2 else "›"
	var point := p - Vector2(0,22)
	var color := PAPER if state.step == "reply" else GOLD
	draw_colored_polygon(PackedVector2Array([p+Vector2(-7,-9),p+Vector2(7,-9),p+Vector2(0,1)]),INK)
	draw_circle(point,18,INK,true,-1,true)
	draw_circle(point,15,color,true,-1,true)
	_text(point.x,point.y+8,symbol,22,INK,true,true)
	if distance > 3.2 or offscreen:
		var caption: String = str(ceili(distance)) + " 米"
		var rect := distance_rect(point, size.x)
		_box(rect,DARK,5)
		_text(rect.get_center().x, rect.position.y+19,caption,15,MILK,true,true)

func distance_rect(point: Vector2, width: float) -> Rect2:
	var anchor := Vector2(-42,-48)
	if distance > 55 and not offscreen:
		# At the gate the roof of the shrine is directly above the quest marker.
		anchor = Vector2(24 if point.x < width-120 else -108, -13)
	return Rect2(point+anchor, Vector2(84,26))

func close_page() -> void:
	for button in buttons:
		button.hide()
		button.queue_free()
	buttons.clear()
	if is_instance_valid(sheet):
		sheet.hide()
		sheet.queue_free()
		sheet = null
	page = ""
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func show_page(kind: String, title: String, line: String, options: Array, note: String = "") -> void:
	close_page()
	page = kind
	header = title
	notice = line
	footer = note
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if page == "summary":
		sheet = Summary.instantiate()
		add_child(sheet)
		sheet.fill(state, strong)
	for i in options.size():
		var button := Button.new()
		button.text = "    %d     %s" % [i+1,options[i]]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.add_theme_font_override("font",strong)
		button.add_theme_font_size_override("font_size",19)
		for mode: String in ["normal","hover","pressed"]:
			var style := StyleBoxFlat.new()
			style.set_corner_radius_all(5)
			style.bg_color = INK if mode == "normal" else (RED if mode == "hover" else Color("842e20"))
			button.add_theme_stylebox_override(mode,style)
			button.add_theme_color_override("font_color" if mode == "normal" else "font_"+mode+"_color",MILK)
		add_child(button)
		button.pressed.connect(_clicked.bind(i+1))
		buttons.append(button)
	_layout()
	queue_redraw()

func _clicked(index: int) -> void:
	selected.emit(index)

func _layout() -> void:
	var height := 246.0 + buttons.size() * 58 if page != "summary" else 497.0
	modal_rect = Rect2((size - Vector2(780,height)) / 2.0, Vector2(780,height))
	if is_instance_valid(sheet):
		sheet.position = modal_rect.position + Vector2(40,100)
	for i in buttons.size():
		buttons[i].position = modal_rect.position + Vector2(36,height - 34 - 58*(buttons.size()-i))
		buttons[i].size = Vector2(708,50)

func _draw_page() -> void:
	_layout()
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.03,0.08,0.08,0.44))
	var p := modal_rect.position
	_box(modal_rect,PAPER,10,INK,3)
	_box(modal_rect.grow(-10),Color.TRANSPARENT,5,Color("c9a269"),1)
	_box(Rect2(p+Vector2(36,28),Vector2(8,39)),RED,2)
	_text(p.x+60,p.y+58,header,26,INK,true)
	_text(p.x+662,p.y+55,"吴家村",19,RED,true)
	if page != "summary":
		draw_multiline_string(font,p+Vector2(38,105),notice,HORIZONTAL_ALIGNMENT_LEFT,700,21,3,INK)
		_text(p.x+38,p.y+187,footer,17,RED,true)
