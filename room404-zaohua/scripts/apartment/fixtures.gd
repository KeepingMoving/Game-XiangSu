extends RefCounted
## Authored in metres. Local +Z is the face of every wall-mounted fixture.
const M=preload("res://room404/world/model.gd")
const Props=preload("res://scripts/apartment/item_models.gd")
const DARK:="30292a"
const RUST:="78251e"
const OXIDE:="c72c23"
const BONE:="e9debd"
const TEAL:="376268"
const BRASS:="c39b50"
const INK:="252727"
const IMPRESSIONS:=[Vector3(-1.66,.0,1.451),Vector3(2.23,.0,.34),Vector3(-.476,.0,-2.21)]
const SMALL:=["thermos","packet","mop","offering","coat","altar_drawer","cabinet","pillow","stain","strip","vent","window","phone"]
const LOCATIONS:={
	"thermos":[Vector3(-.344,.777,-.137),-7.,Vector3(.03,.27,0),Vector3(.284,.575,.241)],
	"packet":[Vector3(.928,1.012,-3.466),-11.,Vector3(0,.09,0),Vector3(.32,.205,.32)],
	"mop":[Vector3(2.729,0,3.675),-145.,Vector3(0,.86,0),Vector3(.356,1.72,.32)],
	"offering":[Vector3(-.635,.019,3.316),-150.,Vector3(0,.138,0),Vector3(.406,.282,.386)],
	"radio":[Vector3(-3.438,.0,-2.108),71.,Vector3(0,.924,0),Vector3(.737,.405,.321)],
	"bin":[Vector3(-1.871,.0,3.416),156.,Vector3(0,.298,0),Vector3(.51,.602,.528)],
	"phone":[Vector3(1.872,1.452,3.875),180.,Vector3(0,.025,.093),Vector3(.467,.676,.21)],
	"vent":[Vector3(3.912,2.147,1.032),-90.,Vector3(0,0,0),Vector3(.662,.438,.144)],
	"desk":[Vector3(3.59,.0,1.072),-90.,Vector3(0,.424,0),Vector3(1.041,.85,.756)],
	"strip":[Vector3(-.828,.026,-2.872),-24.,Vector3(0,.052,0),Vector3(.443,.114,.184)],
	"coat":[Vector3(-2.68,1.33,3.132),90.,Vector3(0,-.042,.137),Vector3(.478,.98,.178)],
	"altar_drawer":[Vector3(3.3,0,-3.4),-45.,Vector3(0,.81,.456),Vector3(.787,.325,.232)],
	"cabinet":[Vector3(.2,0,-3.55),0.,Vector3(.685,.396,.395),Vector3(.44,.517,.224)],
	"pillow":[Vector3(-3.2,.838,-1.226),0.,Vector3(.09,0,0),Vector3(.937,.181,.51)]
}
const VAPOR=preload("res://scripts/apartment/vapor.gdshader")
var room:Node3D
var parts:Dictionary
var sights:Dictionary={}
var print_sets:Array[Node3D]=[]
var dial:Label3D
var panel:Label3D
var glass:ShaderMaterial
var bead:Node3D
var handset:Node3D
var steam_spots:Dictionary={}
var curtains:Array[Node3D]=[]
var shine:=0.
var moisture:=0.
var _clock:=0.
var _tv_key:=""
var _on_desk:Node3D
var _needle:Node3D
var _wire:Node3D
var _page:Node3D
var _lamp:OmniLight3D
var _time_key:=""

func create(builder:Node3D)->void:
	room=builder
	parts=room._parts
	for key:String in LOCATIONS:
		var def:Array=LOCATIONS[key]
		var m:M=room._model(key,def[0],def[1])
		var p:Vector3=def[2]
		var dims:Vector3=def[3]
		match key:
			"thermos","packet","offering","mop":
				Props.build(m,{"packet":"noodles","offering":"dumpling"}.get(key,key))
				m.pool(Vector3(0,.006,0),Vector2(.63,.49),DARK,.77)
			"phone":_phone(m)
			"desk":_desk(m)
			"coat":_coat(m)
			"bin":_bin(m)
			"radio":_radio(m)
			"vent":_vent(m)
			"strip":_outlet(m)
			"pillow":
				_page=m.root
				m.b(.29,-.098,.114,.347,.009,.212,BONE,0,0,23.)
			"altar_drawer":
				m.b(0,.815,.44,.722,.169,.071,"912f23",M.WOOD)
				m.b(0,.818,.48,.628,.123,.028,"6a2c22",M.WOOD)
				m.b(0,.812,.51,.15,.04,.054,BRASS,M.BRASS)
				m.label("香",-.246,.812,.509,.064,BONE)
			"cabinet":
				m.b(.69,.537,.372,.13,.09,.013,BONE,M.PAINT)
				m.label("杂 物",.69,.537,.381,.042,"593b22",true)
		m.collider(key,p.x,p.y,p.z,dims.x,dims.y,dims.z)
		m.flush()
		sights[key]=m.root.position+m.root.basis*p
	for j:int in 3:
		var stain:M=room._model("mud"+str(j),IMPRESSIONS[j],32. if j==0 else -19.)
		_mud(stain,j==2)
		print_sets.append(stain.root)
	_floor_words(room._model("writing"))
	_window()
	_screens()
	_steam("mirror",Vector3(3.714,1.189,-.4),-90.,Vector2(.902,1.67),"有面别管\n空碗就砸")
	_steam("window",Vector3(-3.671,1.971,-.389),90.,Vector2(1.664,1.388),"三台看脚\n阿姨不带手机")
	contact()

func _floor_words(m:M)->void:
	var text:=m.label("床尾  ·  电视右  ·  供桌左",0,.018,0,.066,"dbc18a",true)
	text.rotation.x=-PI*.5
	for i:int in 11:
		m.b(.115*(i-5),.016,.093,.094,.003,.012,"c1b994")
	m.flush(false)

func _phone(m:M)->void:
	m.b(0,.0,0,.409,.626,.115,RUST,M.ENAMEL)
	m.b(0,.0,.061,.375,.586,.056,OXIDE,M.ENAMEL)
	m.b(.061,.002,.104,.209,.248,.041,"ccad75",M.BRASS)
	m.b(.061,.002,.133,.245,.169,.029,BRASS,M.BRASS)
	for i:int in 10:
		var a:=TAU*i/10.
		m.b(.061+.092*sin(a),.004+.097*cos(a),.159,.043,.043,.022,DARK,0,-i*36.)
	m.b(.061,.004,.156,.104,.104,.021,BONE)
	m.label("404",.062,.004,.178,.044,RUST,true)
	m.b(.054,.205,.103,.238,.084,.019,BONE)
	m.label("楼道公用",.054,.206,.114,.042,DARK)
	for i:int in 4:m.b(.06,-.165-i*.02,.092,.166,.009,.012,RUST)
	var ear:M=m.joint("Receiver",Vector3(-.136,.012,.136)) as M
	handset=ear.root
	ear.b(-.136,.012,.156,.079,.336,.071,INK,M.ENAMEL)
	for sign_y:int in [-1,1]:
		ear.b(-.135,sign_y*.198,.131,.111,.101,.131,DARK,M.ENAMEL)
		ear.b(-.133,sign_y*.217,.111,.134,.088,.097,INK,M.ENAMEL)
	ear.flush()
	for i:int in 23:
		var a:=PI*i/22.
		m.b(-.083-.052*cos(a)+.009*(i%2),-.242-.196*sin(a),.093,.027,.038,.033,DARK)
	var led:M=m.joint("Ringer",Vector3(.122,.293,.078)) as M
	bead=led.root
	led.b(.122,.293,.1,.063,.049,.06,"ff3b30",M.NEON)
	led.pool(Vector3(.122,.298,.154),Vector2(.49,.4),"ff6938",.5,true)
	led.flush(false)

func _bin(m:M)->void:
	m.disk(0,.058,0,.183,.077,"284a49",M.ENAMEL)
	for i:int in 5: m.disk(0,.106+.081*i,0,.182+.011*i,.089,"4e8377",M.ENAMEL)
	for j:int in 19:
		var t:=TAU*j/19.
		m.b(.215*sin(t),.296,.215*cos(t),.029,.31,.033,TEAL,M.ENAMEL,-5.*cos(t),j*360./19.)
	m.disk(0,.481,0,.243,.052,TEAL,M.ENAMEL)
	m.disk(0,.517,0,.227,.026,"252222")
	m.b(0,.30,.225,.161,.121,.019,BONE,M.PAINT,-6.)
	m.label("废 纸",0,.303,.241,.056,TEAL)
	var papers:M=room._model("scraps",Vector3.ZERO,.0,"bin")
	for j:int in 9:
		var a:=j*2.399
		papers.b(.144*sin(a),.55+.041*cos(a*3.),.137*cos(a),.145,.062,.093,BONE if j!=3 else RUST,0,j*28.,j*73.,23.)
	papers.flush()

func _radio(m:M)->void:
	m.b(0,.376,0,.769,.695,.482,"633c29",M.WOOD)
	m.b(0,.734,0,.806,.066,.524,"935c39",M.WOOD)
	m.b(0,.543,.254,.646,.242,.035,"774d34",M.WOOD)
	m.b(0,.593,.287,.139,.043,.044,BRASS,M.BRASS)
	m.b(0,.326,.251,.703,.042,.026,"462819",M.WOOD)
	m.b(0,.927,.0,.624,.31,.212,"544035",M.WOOD)
	m.b(0,.932,.021,.588,.27,.202,BONE,M.ENAMEL)
	for i:int in 12:
		m.b(-.255+.022*i,.929,.13,.011,.209,.01,DARK,M.STEEL)
	m.b(.127,.994,.124,.242,.083,.011,"293938")
	for i:int in 16:
		m.b(.027+.0131*i,1.006,.131,.004,.013+.012*float(i%4==0),.009,BRASS)
	var needle:M=m.joint("Needle",Vector3(.025,1.00,.141)) as M
	needle.b(.025,1.,.141,.008,.079,.004,OXIDE)
	needle.flush(false)
	_needle=needle.root
	for x:float in [.057,.192]:
		m.b(x,.874,.151,.081,.081,.069,"564030",M.STEEL)
		m.b(x,.874,.193,.056,.056,.023,BRASS,M.BRASS,18.)
	m.post(Vector3(-.191,1.064,0.),Vector3(-.431,1.668,-.097),.012,"a09486",M.STEEL)
	m.b(-.431,1.669,-.098,.026,.044,.026,"68584a")
	dial=m.label("FM",.127,.97,.135,.026,BONE,true)

func _desk(m:M)->void:
	m.b(0,.799,0,1.03,.073,.696,"77482f",M.WOOD)
	for sign_x:int in [-1,1]:
		m.b(.418*sign_x,.425,-.021,.071,.759,.522,"734734",M.WOOD)
		m.b(.418*sign_x,.065,-.021,.081,.129,.538,DARK,M.WOOD)
	m.b(0,.617,-.02,.862,.241,.59,"613520",M.WOOD)
	m.b(0,.623,.295,.741,.184,.021,"ac6942",M.WOOD)
	m.b(0,.559,.327,.21,.042,.049,BRASS,M.BRASS)
	m.label("寄 存",0,.655,.315,.066,BONE)
	m.b(0,.212,.006,.819,.042,.56,"6a3d2b",M.WOOD)
	for j:int in 3:
		m.b(-.118,.26+.058*j,.071,.377,.055,.28,["714839",RUST,"293d5b"][j],0,0,-4.+j*7.)
	m.b(.184,.255,.041,.164,.045,.21,"a07949",M.WOOD)
	# A tray with retaining edges makes desk storage visible from across the room.
	m.b(.107,.848,-.024,.656,.036,.47,"714124",M.WOOD)
	for k:int in [-1,1]:
		m.b(.107,.887,-.024+k*.229,.66,.061,.019,"98542c",M.WOOD)
		m.b(.107+k*.318,.887,-.024,.024,.061,.459,"98542c",M.WOOD)
	m.disk(-.324,.864,-.094,.112,.059,TEAL,M.STEEL)
	m.b(-.325,1.012,-.095,.032,.273,.033,BRASS,M.BRASS)
	m.post(Vector3(-.325,1.137,-.094),Vector3(-.222,1.289,.04),.036,TEAL,M.STEEL)
	for i:int in 5:m.disk(-.213,1.218+.031*i,.048,.176-.022*i,.034,TEAL,M.ENAMEL)
	m.disk(-.213,1.20,.048,.158,.016,"ffd27d",M.BULB)
	var kept:M=room._model("stored",Vector3.ZERO,0.,"desk")
	_on_desk=kept.root
	kept.b(.031,.942,0,.312,.145,.296,"b87d4b",M.WOOD)
	kept.b(.034,.942,.001,.045,.151,.301,"e3b169")
	kept.b(.162,.987,.126,.106,.172,.083,OXIDE,M.ENAMEL)
	kept.flush()

func _coat(m:M)->void:
	m.b(0,.545,.017,.046,.103,.021,BRASS,M.BRASS)
	m.b(0,.496,.038,.345,.043,.072,"775736",M.WOOD)
	m.b(0,.0,.116,.378,.936,.13,"80513a",M.PLAID)
	for dx:int in [-1,1]:
		m.b(.176*dx,.126,.137,.115,.652,.142,"a17649",M.PLAID,dx*7.)
		m.b(.078*dx,.334,.215,.121,.283,.04,"c38a53",M.PLAID,-dx*29.)
	m.b(0,-.131,.198,.213,.173,.032,"644432",M.PLAID)
	m.b(0,-.044,.227,.231,.022,.025,"be9d68",M.PLAID)
	m.b(0,-.023,.199,.168,.063,.023,BONE,0,13.)
	for i:int in 4:m.b(-.011,.224-.073*i,.213,.024,.024,.019,BRASS)

func _outlet(m:M)->void:
	m.b(0,.02,0,.405,.061,.136,BONE,M.ENAMEL)
	for i:int in 3:
		for side:float in [-1.,1.]:
			m.b(-.149+.103*i+side*.022,.056,0,.012,.009,.036,INK,0,0,16.*side)
	m.b(.15,.065,0,.047,.027,.082,OXIDE)
	m.b(-.149,.09,0,.077,.076,.061,DARK)
	m.post(Vector3(-.148,.12,0),Vector3(-.328,.016,-.13),.018,DARK)
	m.post(Vector3(-.328,.016,-.13),Vector3(.415,.015,-.839),.018,DARK)
	m.pool(Vector3(0,-.004,0),Vector2(.76,.35),INK,.68)

func _vent(m:M)->void:
	m.b(0,0,-.016,.674,.438,.051,"62452a",M.STEEL)
	m.b(0,0,.015,.574,.354,.029,DARK)
	m.b(0,0,.047,.329,.211,.015,BONE,0,9.)
	m.label("检 修 单",0,.013,.061,.052,RUST)
	var face:M=room._model("grate",Vector3.ZERO,0.,"vent")
	_wire=face.root
	for i:int in 10: face.b(0,-.146+.033*i,.071,.602,.018,.049,"a7a196",M.STEEL,0,0,27.)
	for i:int in [-1,1]:
		for j:int in [-1,1]:
			face.b(.303*i,.178*j,.066,.043,.043,.036,"777772",M.STEEL)
			face.b(.303*i,.178*j,.087,.033,.006,.005,DARK,0,31.)
			face.b(.303*i,.178*j,.087,.033,.006,.006,DARK,0,-59.)
	face.flush()

func _mud(m:M,wet:bool)->void:
	if wet:
		for i:int in 8:
			m.b(.107*sin(i*4.),.008+i*.001,.241*cos(i*3.),.579,.009,.443,"5f6865",M.WATER,0,18.*i)
	for i:int in 4:
		var x:=.123 if i%2 else -.123
		var z:float=(i-1.5)*.247
		var y:=.027
		m.b(x,y,z,.125,.007,.193,"362724",0,0,6.)
		m.b(x+.008,y,z-.098,.092,.007,.075,"3b2923",0,0,6.)
		m.b(x-.012,y,z+.135,.113,.008,.072,"2d2221",0,0,6.)
		for k:int in 11:
			m.b(x+.091*cos(k*2.9),y+.002,z+.16*sin(k*3.7),.022,.004,.032,"502e21",0,0,13.*k)
		for k:int in 4:
			m.b(x,y+.006,z-.072+.043*k,.086,.003,.009,"614332",0,0,11.)
	m.collider("stain",0,.03,0,.699,.071,1.231)
	m.flush(false)

func _film(node:Node3D,dims:Vector2)->ShaderMaterial:
	var quad:=QuadMesh.new()
	quad.size=dims
	var plane:=MeshInstance3D.new()
	plane.mesh=quad
	plane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat:=ShaderMaterial.new()
	mat.shader=VAPOR
	plane.material_override=mat
	node.add_child(plane)
	return mat

func _window()->void:
	var film:M=room._model("rainglass",Vector3(-3.852,1.993,-.413),90.)
	glass=_film(film.root,Vector2(2.15,1.43))
	glass.set_shader_parameter("pane",true)
	film.collider("window",0,.0,.113,2.242,1.55,.174)
	sights.window=Vector3(-3.652,2.031,-.4)
	for sign_x:int in [-1,1]:
		var leaf:M=room._model("shade"+str(sign_x),Vector3(0,0,0),0,"window")
		curtains.append(leaf.root)
		for i:int in 11:
			var x:=sign_x*(.039+.087*i)
			var z:=.236+.052*(i%2)
			var h:=1.731+.027*sin(i)
			leaf.b(x,2.85-h*.5,z,.094,h,.031,"915744" if i%2 else "be714b",M.FLORAL)
			leaf.b(x,2.875,z-.017,.043,.083,.071,"a17a50",M.BRASS)
			leaf.b(x,2.92-h,z+.016,.094,.057,.013,RUST,M.PLAID)
		leaf.flush()
	_lamp=OmniLight3D.new()
	_lamp.name="ColdGlass"
	_lamp.light_color=Color("89bfff")
	_lamp.omni_range=4.25
	_lamp.omni_attenuation=1.11
	_lamp.position=Vector3(-3.521,1.94,-.376)
	room.add_child(_lamp)

func _steam(key:String,at:Vector3,yaw:float,dims:Vector2,letters:String)->void:
	var m:M=room._model("steam_"+key,at,yaw)
	var mat:=_film(m.root,dims)
	var text:=m.label(letters,0,.014,.026,.138 if key=="mirror" else .151,"503b2b",true)
	text.rotation.z=.064
	text.outline_size=3
	text.outline_modulate=Color("e9ecda")
	steam_spots[key]=[m.root,mat,text]

func _screens()->void:
	var tv:M=room._model("programme",Vector3(.138,1.22,-3.171),0.)
	panel=tv.label("幸福小区\n晚间播报",0,.0,.023,.073,"e6f8de",true)
	panel.outline_size=7
	panel.outline_modulate=Color("162f45")
	var sign_board:M=room._model("house_plate",Vector3(-1.563,1.666,-3.832))
	sign_board.b(0,0,0,.201,.142,.024,"d2b894")
	sign_board.label("水 电",0,0,.02,.039,DARK)
	sign_board.flush()

func contact()->void:
	var m:M=room._model("contact_occlusion")
	for spot:Array in [
		[Vector3(.22,.006,-3.54),Vector2(3.15,1.74)],[Vector3(3.31,.009,-3.39),Vector2(2.35,2.14)],
		[Vector3(-1.854,.009,3.418),Vector2(1.02,.85)],[Vector3(3.557,.008,1.05),Vector2(1.68,2.05)],
		[Vector3(-3.412,.006,-2.09),Vector2(1.42,1.49)],[Vector3(-.094,.778,-.408),Vector2(.63,.42)],
		[Vector3(.249,.778,-.143),Vector2(.41,.36)],[Vector3(-.022,.779,.113),Vector2(.43,.34)]]:
		m.pool(spot[0],spot[1],"1b0e0a",.86)
	var a:=m.pool(Vector3(3.963,1.573,2.267),Vector2(1.65,1.87),"1e1616",.34)
	a.rotation=Vector3(0,-PI*.5,0)
	var b:=m.pool(Vector3(.407,.828,-3.936),Vector2(3.46,3.14),"1d1413",.34)
	b.rotation=Vector3.ZERO


func layout(s:Dictionary,preview:bool,phase:int)->void:
	var field:bool=phase==0 and not s.get("panel","") in ["betrayal","escape"]
	var interactive:bool=field and not preview and s.get("night",1)!=7
	for key:String in LOCATIONS:
		var show:=field
		if key in ["thermos","packet","mop"]:show=field and (preview or s.get("stock",{}).get(key,true))
		if key=="offering":show=interactive and s.get("offering",false)
		if key=="thermos" and "table" in s.get("broken",[]):show=false
		if key in ["phone","mop","desk","vent"]:show=show and not preview
		room._show(key,show)
		var can_use:bool=interactive or (key in ["desk","phone"] and s.get("night")==7 and s.get("panel")=="play")
		if show and can_use:room.targets[key]=sights[key]
		if show and not can_use:
			for body:StaticBody3D in room._bodies.get(key,[]): body.collision_layer=0
		elif show:
			for body:StaticBody3D in room._bodies.get(key,[]): body.collision_layer=body.get_meta("live_layers")
	room._show("rainglass",phase<2)
	room._show("house_plate",phase<2)
	room._show("contact_occlusion",field)
	if interactive:room.targets.window=sights.window
	room._show("scraps",s.get("bagged",false) or "bin" not in s.get("jobs",[]))
	_on_desk.visible=s.has("slots") and not preload("res://scripts/lease/inventory.gd").stowed(s).is_empty()
	_wire.visible=not s.get("vent_open",false)
	var index:int=clampi(s.get("dirt",0),0,2)
	for j:int in 3:
		var active:bool=interactive and s.get("stain",false) and j==index
		room._show("mud"+str(j),active)
		if active: room.targets.stain=IMPRESSIONS[j]+Vector3.UP*.044
	parts.writing.position=IMPRESSIONS[index]
	room._show("writing",s.get("wiped",false) and interactive)
	var weather:String=s.get("weather","")
	glass.set_shader_parameter("condition",1 if weather=="雨夜" else (2 if weather=="大风" else 0))

func animate(s:Dictionary,dt:float,preview:bool,phase:int)->void:
	_clock+=dt
	var show_window:bool=s.get("curtain",false) or preview or s.get("panel","") in ["intro","morning","finale"]
	var prev:=shine
	shine=move_toward(shine,1. if show_window else 0.,dt*1.87)
	glass.set_shader_parameter("elapsed",_clock)
	if prev!=shine:room._surface.set_shader_parameter("curtain_open",shine)
	for j:int in 2:
		var leaf:Node3D=curtains[j]
		leaf.visible=phase<2
		leaf.position.x=(-1. if j==0 else 1.)*.856*smoothstep(.0,1.,shine)
		leaf.scale.x=1.-.635*shine
		leaf.rotation.z=.013*sin(_clock*3.+PI*j)*shine if s.get("weather","")=="大风" else 0.
	_lamp.light_energy=0. if phase>=2 else .1+.5*shine
	var incoming:bool=s.get("ringing",0)>0
	bead.visible=incoming and fmod(_clock,.47)<.24
	handset.position.z=.224 if s.get("overlay","")=="phone" else .136
	handset.rotation.z=.044*sin(_clock*67.) if incoming else .0
	var freq:int=s.get("radio",0)
	_needle.position.x=.025+.212*maxf(0.,float(freq-404)/658.)
	var frequency:String="FM" if freq==0 else "%04.1f"%(freq*.1)
	if dial.text!=frequency:dial.text=frequency
	var key:String=s.get("steam","")
	moisture=move_toward(moisture,1. if key else 0.,dt*1.4)
	for zone:String in steam_spots:
		var v:Array=steam_spots[zone]
		v[0].visible=zone==key and s.steam_left>0.
		if v[0].visible:
			var strength:=moisture*minf(1.,s.steam_left)
			v[1].set_shader_parameter("elapsed",_clock)
			v[1].set_shader_parameter("mist",strength)
			v[2].modulate.a=strength
			v[2].outline_modulate.a=strength
	panel.visible=not preview and s.get("circuits",{}).get("tv",true) and not s.get("ghosts",{}).has("tv")
	if panel.visible:
		var word:String=["","幸福小区\n晚间播报","第 814 集\n大结局","三台  监控","无信号"][s.get("channel",1)]
		if s.get("ad_on_air",false):word="王姐公寓\n月租三百"
		if _tv_key!=word:
			_tv_key=word
			panel.text=word
