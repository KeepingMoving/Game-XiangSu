extends Control
## Frame the 3D view, leaving HUD text unfiltered. No screen texture copy.
var _pin := Vector2.ZERO
var _target := ""
var _alpha := 0.0
var _reticle := 0.0
var _impact := 0.0
var _danger := 0.0
var _clock := 0.0
var _vignette := GradientTexture2D.new()
const FONT := preload("res://room404/assets/sans.ttf")

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_vignette.width = 192
	_vignette.height = 108
	_vignette.fill = GradientTexture2D.FILL_RADIAL
	_vignette.fill_from = Vector2(.5,.5)
	_vignette.fill_to = Vector2(1,1)
	_vignette.gradient = Gradient.new()
	_vignette.gradient.offsets = PackedFloat32Array([0,.45,.79,1])
	_vignette.gradient.colors = PackedColorArray([Color("180e0900"),Color("180e0900"),Color("180e0919"),Color("120e104b")])

func hit() -> void:
	_impact = 1.0

func guide(game: Variant, camera: Camera3D, points: Dictionary, focus: String, delta: float) -> void:
	_clock += delta
	_reticle = move_toward(_reticle,0.0 if focus.is_empty() else 1.0,delta*8)
	_impact = maxf(_impact - delta*4.5,0.0)
	_danger = 0
	_target = ""
	if game.timer > 0 and game.panel=="play":
		_danger = 1.0-clampf(game.timer/5.0,0.0,1.0)
		var id := ""
		if game.boss:
			id = ["","breaker","altar","contract"][game.boss]
		elif game.timer <= (8.5 if game.mobile else 6.5):
			id = "breaker" if game.power else "wardrobe"
		if id != "" and points.has(id) and focus!=id:
			var local := camera.to_local(points[id])
			if local.z > 0 or absf(local.x) > absf(local.z)*0.45:
				_target = {"breaker":"电闸","altar":"香炉","contract":"合同","wardrobe":"衣柜"}[id]
				var step := -1.0 if local.x<0 else 1.0
				_pin = Vector2(size.x*(.5+step*.355),size.y*.45)
	_alpha = minf(1.0,_alpha+delta*8) if _target else 0.0
	queue_redraw()

func _draw() -> void:
	draw_texture_rect(_vignette,Rect2(Vector2.ZERO,size),false)
	var center := size*.5
	if _danger>0:
		draw_texture_rect(_vignette,Rect2(Vector2.ZERO,size),false,Color(1,.1,.1,_danger*(.7+.3*sin(_clock*8))))
	if _reticle>0.01:
		var color := Color(1,.93,.68,_reticle)
		draw_arc(center,14.0+5*(1-_reticle),0,TAU,24,Color(0,0,0,_reticle*.55),5,true)
		draw_arc(center,14.0+5*(1-_reticle),0,TAU,24,color,2.2,true)
	if _impact>0:
		for i in 4:
			var ray := Vector2.RIGHT.rotated(PI*.25+i*PI*.5)
			draw_line(center+ray*14,center+ray*(42-10*_impact),Color(1,.85,.45,_impact),5,true)
	if _target:
		var color := Color(1,.88,.61,_alpha)
		var sign_x := signf(_pin.x-center.x)
		var a := _pin+Vector2(sign_x*(63+6*sin(_clock*6)),0)
		var v := Vector2(-sign_x*14,17)
		for width in [11.0,6.0]:
			var ink := Color(0,0,0,.85*_alpha) if width>7 else color
			draw_polyline(PackedVector2Array([a+v,a,a+Vector2(v.x,-v.y)]),ink,width,true)
		var base := _pin+Vector2(-45,11)
		draw_string_outline(FONT,base,_target,HORIZONTAL_ALIGNMENT_CENTER,90,34,8,Color(0,0,0,.8))
		draw_string(FONT,base,_target,HORIZONTAL_ALIGNMENT_CENTER,90,34,color)
