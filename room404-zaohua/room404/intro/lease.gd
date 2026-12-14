extends Node3D
## Macro insert filmed on a separate desk, outside the walkable apartment.
const M := preload("res://room404/world/model.gd")
const TYPE := preload("res://room404/assets/sans.ttf")
const WOOD := 3
const BRASS := 4
const RED := "A43520"
const INK := "412D1B"
var finish: ShaderMaterial
var stamp: Node3D
var print_mark: Node3D
var keys: Node3D
var pen: Node3D
var signature: Array[Label3D] = []
var file: Node3D
var light: Light3D

func use_room_material(material: ShaderMaterial) -> void:
	# Reuse the WebGL variants already visible on the title screen.
	finish = material

func _ready() -> void:
	var shared := finish != null
	if not shared:
		finish = ShaderMaterial.new()
		finish.shader = preload("res://room404/intro/desk.gdshader")
	var desk := _model("Elm")
	for j in range(-5,6):
		desk.b(0,-.036,j*.154,2,.07,.152,"8A5031" if j%2 else "82482B",WOOD)
	desk.flush()
	var board := _model("File")
	board.root.position = Vector3(-.119,.004,-.021)
	board.root.rotation.y = .088
	board.b(0,.008,0,.393,.014,.484,"6C381C",WOOD)
	board.b(-.003,.018,.002,.367,.006,.456,"C99652",0,0,-3)
	board.b(.002,.023,-.005,.368,.005,.454,"E0BC7C",0,0,2)
	board.b(0,.028,0,.363,.004,.448,"FAE7BA",0 if shared else 1)
	board.b(0,.037,-.208,.203,.009,.028,"656361",BRASS)
	board.b(0,.043,-.214,.152,.006,.025,"BFB8A4",BRASS)
	board.b(0,.044,-.231,.094,.009,.032,"827B63",BRASS)
	for d in [-.078,.078]:
		board.b(d,.044,-.206,.01,.008,.01,"372F27",BRASS)
	for z: float in [-.105,-.098,.061]:
		board.b(0,.031,z,.325,.001,.002,RED)
	_text(board,"幸 福 小 区  ·  4 栋",0,-.174,.014,INK)
	_text(board,"404 室短租合约",0,-.137,.037,RED)
	_text(board,"月 租          ¥ 300",0,-.060,.029,INK)
	_text(board,"租赁期限       七 晚",0,-.013,.022,INK)
	_text(board,"履约奖金     ¥ 1,000",0,.030,.023,INK)
	_text(board,"房东签字",-.099,.094,.017,INK)
	file = board.root
	for i in 3:
		var letter := _text(board,"王大妈"[i],-.121+.027*i,.136-.002*i,.026,"344D64")
		letter.rotation_degrees.y = 7.-i*6.
		signature.append(letter)
	board.b(-.097,.031,.155,.11,.001,.001,INK)
	_text(board,"损 坏 公 物 ， 押 金 不 退",0,.192,.014,RED)
	board.flush()
	var mark := M.new(board.root,"印鉴",finish,TYPE,Vector3(.066,.003,.113),-.16*180/PI)
	for d in [-1,1]:
		mark.b(.083*d,.031,0,.003,.001,.077,RED)
		mark.b(0,.031,.038*d,.168,.001,.003,RED)
		mark.b(0,.031,.031*d,.154,.001,.001,RED)
	_text(mark,"押金已收",0,0,.031,RED,.033)
	mark.flush()
	print_mark = mark.root
	var handle := _model("Seal")
	handle.b(0,.013,0,.175,.024,.086,"A62A18")
	handle.b(0,.030,0,.179,.021,.09,"81431F",WOOD)
	handle.b(0,.044,0,.164,.012,.085,"A9632B",WOOD)
	handle.disk(0,.059,0,.033,.022,"ECB452",BRASS)
	handle.disk(0,.095,0,.024,.072,"884722",WOOD)
	handle.disk(0,.135,0,.036,.041,"9E5729",WOOD)
	handle.disk(0,.159,0,.027,.008,"A66D3B",WOOD)
	handle.flush()
	stamp = handle.root
	_keychain()
	_props()
	if shared:
		var bulb := OmniLight3D.new()
		bulb.omni_range = 1.64
		light = bulb
	else:
		var desk_lamp := SpotLight3D.new()
		desk_lamp.spot_range = 2.3
		desk_lamp.spot_angle = 43.0
		light = desk_lamp
	add_child(light)
	light.position = Vector3(-.28,.86,.32)
	light.look_at(to_global(Vector3(-.04,0,0)))
	light.light_color = Color("ffe1ad")
	light.light_energy = 1.21 if shared else 1.05
	light.shadow_enabled = true
	light.shadow_bias = .027
	light.shadow_normal_bias = .24

func _model(title: String) -> M:
	return M.new(self,title,finish,TYPE)

func _text(m: M,s: String,x: float,z: float,h: float,c: String,y := .032) -> Label3D:
	var text := m.label(s,x,y,z,h,c)
	text.rotation.x = -PI*.5
	text.font_size = 96
	text.pixel_size = h/96.
	text.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return text

func _keychain() -> void:
	var k := _model("Keyring")
	for j in 20:
		var a := j*TAU/20
		k.b(.032*sin(a),.014,.032*cos(a),.012,.007,.007,"E8C678",BRASS,0,rad_to_deg(a))
	for d: float in [-1.,1.]:
		var a := d*.62
		var f := Vector3(sin(a),0,cos(a))
		k.b(f.x*.064,.011,.064*f.z,.054,.011,.056,"D5A044",BRASS,0,rad_to_deg(a))
		k.b(f.x*.064,.018,.064*f.z,.021,.003,.014,"734A21",BRASS,0,rad_to_deg(a))
		k.b(f.x*.131,.008,.131*f.z,.016,.012,.112,"E7BD64",BRASS,0,rad_to_deg(a))
		for i in 3:
			var step := .146+.015*i
			k.b(f.x*step+.009,.008,f.z*step-sin(a)*.011,.027,.013,.008,"EAC871",BRASS,0,rad_to_deg(a))
	k.b(0,.01,-.073,.114,.016,.076,"15372E")
	k.b(0,.019,-.073,.106,.005,.066,"377256")
	k.b(0,.011,-.028,.033,.012,.028,"D9BC77",BRASS)
	_text(k,"404",0,-.074,.041,"FFF0B7",.023)
	k.flush()
	keys = k.root

func _props() -> void:
	var pad := _model("Ink")
	pad.root.position = Vector3(.325,0,-.181)
	pad.disk(0,.021,0,.093,.04,"381A16",BRASS,17)
	pad.disk(0,.044,0,.081,.008,"9E1D16",1,17)
	pad.disk(0,.048,0,.073,.005,"CB3223",1,17)
	pad.flush()
	var pencil := _model("Pen")
	pen = pencil.root
	pencil.root.position = Vector3(-.385,0,-.018)
	pencil.root.rotation.y = .31
	pencil.b(0,.011,0,.021,.021,.34,"132A3B",BRASS)
	pencil.b(0,.012,-.097,.024,.025,.013,"D9AC65",BRASS)
	pencil.b(.004,.025,-.121,.006,.008,.075,"D2B176",BRASS)
	pencil.b(0,.011,.181,.015,.015,.023,"E3A34D",BRASS)
	pencil.b(0,.011,.199,.006,.006,.014,INK)
	pencil.flush()

func pose(seconds: float) -> void:
	_write(seconds)
	var hit := 1.12
	var drop := clampf((seconds-.69)/.43,0,1)
	var lift := smoothstep(1.25,1.83,seconds)
	stamp.visible = seconds<1.83
	stamp.position = Vector3(-.043,.033,.085) + Vector3(.28,.79,-.1)*(1.-drop*drop+lift)
	stamp.rotation = Vector3(.40*lift,-.072,.11*(1.-drop))
	print_mark.visible = seconds>=hit
	var d := maxf(0.,seconds-2.22)
	keys.visible = seconds>1.78
	var entry := clampf((seconds-1.78)/.44,.0,1.)
	var bounce := absf(sin(d*27.))*exp(-d*8.)
	keys.position = Vector3(.217+.32*(1.-entry)+.022*exp(-12*d),.004+.46*(1.-entry*entry)+.048*bounce,.04-.07*(1.-entry))
	keys.rotation = Vector3(.26*bounce,-.075+2.3*(1.-entry)-.17*exp(-10*d),.35*bounce)

func _write(seconds: float) -> void:
	var s := clampf((seconds-.05)/.82,0.,1.)
	var down := smoothstep(.88,1.32,seconds)
	var tip := file.transform * Vector3(-.136+.083*s+.008*sin(65*s),.033,.136+.008*sin(s*51))
	var start := Basis.from_euler(Vector3(.99+.04*sin(44.*s),.57+.04*cos(27.*s),.0))
	var dest := Basis(Vector3.UP,.31)
	pen.basis = start.slerp(dest,down)
	pen.position = (tip-start.z*.205).lerp(Vector3(-.385,.011,-.018),down)
	pen.position.y += .122*sin(PI*down)
	for i in signature.size():
		signature[i].visible = s>(.2+i*.32)
