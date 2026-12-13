extends RefCounted

## Shared materials and typesetting, in 1920 × 1080 design coordinates.
const STOCK := preload("res://room404/ui/stock.gdshader")
const Enamel := preload("res://room404/ui/enamel.gd")
const BASE := preload("res://room404/assets/sans.ttf")
const INK := Color("322418")
const OXIDE := Color("a92820")
const MILK := Color("fff1ce")
const PAPER := Color("f6e7c4")
const GOLD := Color("ffd77d")
const GREEN := Color("216347")
const DARK := Color("20382f")
const BLUE := Color("24537a")

var bold := FontVariation.new()
var heavy := FontVariation.new()
var chosen: Callable


func _init(on_action: Callable) -> void:
	chosen = on_action
	bold.base_font = BASE
	bold.variation_embolden = .18
	heavy.base_font = BASE
	heavy.variation_embolden = .39


func place(n: Control, owner: Node, rect: Rect2) -> void:
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.position = rect.position
	n.size = rect.size
	owner.add_child(n)


func layer(owner: Node, rect: Rect2, tilt := 0.0) -> Control:
	var n := Control.new()
	place(n,owner,rect)
	n.pivot_offset = rect.size*.5
	n.rotation_degrees = tilt
	return n


func flat(owner: Node, rect: Rect2, color: Color) -> ColorRect:
	var n := ColorRect.new()
	n.color = color
	place(n,owner,rect)
	return n


func wash(owner: Node, rect: Rect2, colors: Array, offsets: Array, vertical := false) -> TextureRect:
	var n := TextureRect.new()
	var tex := GradientTexture2D.new()
	tex.gradient = Gradient.new()
	tex.gradient.colors = PackedColorArray(colors)
	tex.gradient.offsets = PackedFloat32Array(offsets)
	tex.width = 16 if vertical else 384
	tex.height = 384 if vertical else 16
	tex.fill_to = Vector2.DOWN if vertical else Vector2.RIGHT
	n.texture = tex
	n.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	place(n,owner,rect)
	return n


func stock(owner: Node, rect: Rect2, color := PAPER, folds := false, desk := false) -> ColorRect:
	var mat := ShaderMaterial.new()
	mat.shader = STOCK
	mat.set_shader_parameter("extent",rect.size)
	mat.set_shader_parameter("folded",folds)
	mat.set_shader_parameter("desktop",desk)
	var n := flat(owner,rect,color)
	n.material = mat
	return n


func shadow(owner: Node, rect: Rect2, shift := Vector2(6,13)) -> void:
	for pad in [10,6,3,0]:
		flat(owner,Rect2(rect.position+shift,rect.size).grow(pad),Color("18080330"))


func text(owner: Node, rect: Rect2, content: String, px: int, color := INK, weight := 1,
		align := HORIZONTAL_ALIGNMENT_LEFT, wrap := false) -> Label:
	var n := Label.new()
	n.add_theme_font_override("font",[BASE,bold,heavy][weight])
	n.add_theme_font_size_override("font_size",px)
	n.add_theme_color_override("font_color",color)
	n.add_theme_constant_override("line_spacing",-roundi(px*.16))
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	n.clip_text = true
	n.text = content
	n.horizontal_alignment = align
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	place(n,owner,rect)
	return n


func centered(owner: Node, rect: Rect2, content: String, px: int, color := INK, weight := 1) -> Label:
	return text(owner,rect,content,px,color,weight,HORIZONTAL_ALIGNMENT_CENTER)


func center_fit(owner: Node, rect: Rect2, content: String, px: int, color := INK, weight := 1) -> Label:
	var font: Font = [BASE,bold,heavy][weight]
	while px > 14 and font.get_string_size(content,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x > rect.size.x:
		px -= 1
	return centered(owner,rect,content,px,color,weight)


func plate(owner: Node, rect: Rect2, color := Color("12251fea"), line := Color("829278"), pad := 3) -> Control:
	var n := layer(owner,rect)
	slab(n,Rect2(Vector2(3,6),rect.size),Color("0c0a0878"))
	slab(n,Rect2(Vector2.ZERO,rect.size),line)
	slab(n,Rect2(Vector2.ZERO,rect.size).grow(-pad),color)
	return n


func slab(owner: Node, rect: Rect2, color: Color) -> void:
	flat(owner,rect.grow_individual(-5,-5,-5,-5),color)
	flat(owner,rect.grow_individual(-10,0,-10,-rect.size.y+5),color)
	flat(owner,rect.grow_individual(-10,-rect.size.y+5,-10,0),color)
	flat(owner,rect.grow_individual(0,-10,-rect.size.x+5,-10),color)
	flat(owner,rect.grow_individual(-rect.size.x+5,-10,0,-10),color)


func button(owner: Node, rect: Rect2, id: String, content: String, tint := DARK, px := 36,
		icon := "", rivets := false, ink := MILK) -> Button:
	var n := Enamel.new()
	n.name = id
	n.accessibility_name = content
	n.caption = content
	n.paint = tint
	n.font = bold
	n.px = px
	n.ink = ink
	n.rivets = rivets
	n.glyph_id = icon
	n.position = rect.position
	n.size = rect.size
	if not icon.is_empty():
		n.alignment_mode = HORIZONTAL_ALIGNMENT_LEFT
	n.pressed.connect(chosen.bind(id))
	owner.add_child(n)
	return n


func hit(owner: Node, rect: Rect2, id: String, description: String) -> Button:
	var n := Button.new()
	n.name = id
	n.accessibility_name = description
	n.flat = true
	n.position = rect.position
	n.size = rect.size
	n.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var focus := StyleBoxFlat.new()
	focus.bg_color = Color("fff8cf16")
	focus.border_color = GOLD
	focus.set_border_width_all(4)
	for state in ["normal","pressed","disabled"]:
		n.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	for state in ["hover","focus","hover_pressed"]:
		n.add_theme_stylebox_override(state,focus)
	owner.add_child(n)
	n.pressed.connect(chosen.bind(id))
	return n


func imprint(owner: Node, rect: Rect2, content: String, tint: Color, tilt: float, px: int) -> Control:
	var p := layer(owner,rect,tilt)
	var frame := Rect2(Vector2.ZERO,rect.size)
	_frame(p,frame,tint,4)
	_frame(p,frame.grow(-8),tint,2)
	var size_px := mini(px,floori(rect.size.y*.63))
	center_fit(p,frame.grow_individual(-10,0,-10,0),content,size_px,tint,2)
	_scuff(p,rect.size)
	return p


func _frame(owner: Node, rect: Rect2, color: Color, w: int) -> void:
	for edge in [rect.position.y,rect.end.y-w]:
		flat(owner,Rect2(rect.position.x,edge,rect.size.x,w),color)
	for edge in [rect.position.x,rect.end.x-w]:
		flat(owner,Rect2(edge,rect.position.y,w,rect.size.y),color)


func _scuff(owner: Control, area: Vector2) -> void:
	owner.draw.connect(func():
		var rng := RandomNumberGenerator.new()
		rng.seed = 440
		for i in int(area.x*.75):
			var start := Vector2(rng.randf()*area.x,rng.randf()*area.y)
			owner.draw_rect(Rect2(start,Vector2(rng.randi_range(1,7),rng.randi_range(1,3))),Color("fff2cf87"))
	)


func clip(owner: Node, width: float) -> void:
	var p := layer(owner,Rect2(width*.5-133,-46,266,78))
	var silver := Color("968a75")
	var dark := Color("5c5044")
	flat(p,Rect2(7,66,263,20),Color("24170e62"))
	flat(p,Rect2(0,59,266,17),dark)
	flat(p,Rect2(0,54,266,15),silver)
	flat(p,Rect2(0,54,266,4),Color("dcd0b8"))
	slab(p,Rect2(34,29,198,32),dark)
	slab(p,Rect2(40,24,186,34),Color("b9ac96"))
	slab(p,Rect2(91,0,84,47),Color("b9ac96"))
	slab(p,Rect2(99,3,68,32),Color("decfb1"))
	slab(p,Rect2(115,6,36,26),dark)
	flat(p,Rect2(125,11,16,15),Color("84613d"))


func clipboard(owner: Node, rect: Rect2, tilt: float) -> Control:
	var n := layer(owner,rect,tilt)
	var sheet := Rect2(Vector2.ZERO,rect.size)
	shadow(n,sheet.grow(25))
	stock(n,sheet.grow(24),Color("634029"))
	stock(n,sheet.grow(19),Color("926039"))
	var under := stock(n,sheet,Color("d9bd87"))
	under.pivot_offset = sheet.get_center()
	under.rotation_degrees = 1.5
	stock(n,sheet,PAPER,true)
	clip(n,rect.size.x)
	return n
