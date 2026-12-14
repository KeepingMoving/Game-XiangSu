extends "res://scripts/boss/voxel_set.gd"
## Moveable hazards, fake directives, and the three-seal tenancy contract.
const Hall = preload("res://scripts/boss/corridor_builder.gd")
var contract: Node3D
var warning: Node3D
var _stamp: Node3D
var _seals: Array[Node3D] = []
var _seal_text: Array[Label3D] = []
var _bell: Node3D
var _walnut: Node3D
var _gold: OmniLight3D
var _pointer: Label3D
var _hint: Label3D
var _rays: Array[Node3D] = []
var _gather := .0
var _refractor:Node3D
var _reflected:Node3D
var _zhou:Node3D
var _old_chen:=false


func code(parent: Node3D, tag: String, origin: Vector3) -> Node3D:
	var card := batch(parent,tag,origin)
	card.b(0,0,0,.516,.614,.055,SAFE,Model.NEON)
	for i in 9:
		for j in 9:
			if ((i*13+j*7+i*j)%9)<4:
				card.b((i-4)*.045,(j-4)*.045+.048,0,.042,.044,.067,BLACK)
	card.label("¥ 485",0,-.219,.031,.098,BLACK,true)
	target(card.root,tag,Vector3.ZERO,Vector3(.678,.78,.482))
	card.flush(false)
	return card.root


func stool(parent: Node3D, tag: String, origin: Vector3) -> Node3D:
	var body := batch(parent,tag,origin)
	body.b(0,.535,0,.62,.136,.62,RED)
	body.b(0,.45,.314,.39,.076,.045,ALERT,Model.NEON)
	for i in 5:
		var leg := batch(body.root,"Leg"+str(i),Vector3(0,.486,.0),i*72.)
		leg.post(Vector3(0,0,.187),Vector3(0,.101,.375),.084,RED)
		leg.post(Vector3(0,.101,.375),Vector3(0,-.475,.54),.082,RED)
		leg.flush()
	target(body.root,tag,Vector3(0,.317,0),Vector3(1.04,.76,.96),16)
	body.pool(Vector3(0,.014,0),Vector2(1.41,1.36),BLACK,.54)
	body.flush()
	return body.root


func notice(parent: Node3D, genuine: bool) -> Node3D:
	var board := batch(parent,"Notice")
	board.b(0,0,0,1.89,.657,.04,GOLD,Model.NEON)
	board.b(0,0,.033,1.798,.581,.035,RED)
	board.label("业委会督查" if genuine else "房 东 代 章",-.224,.118,.072,.157,LIME,true)
	board.label("停火 4 秒" if genuine else "严禁进入404室",-.221,-.123,.072,.142,WARM,true)
	var stamp := batch(board.root,"Stamp",Vector3(.608,0,.072))
	stamp.root.rotation.z = 0. if genuine else -.34
	stamp.b(0,0,0,.378,.392,.048,STEEL if genuine else ALERT)
	stamp.label("公章" if genuine else "代章",0,0,.03,.128,LIME,true)
	stamp.flush()
	target(board.root,"boss_clause",Vector3.ZERO,Vector3(1.97,.736,.095))
	board.flush(false)
	return board.root


func final_scene(parent:Node3D,has_zhou:bool=true,has_chen:bool=true)->void:
	_old_chen=has_chen
	var paper := batch(parent,"Contract",Hall.LEASE)
	contract = paper.root
	paper.b(0,0,0,3.5,2.69,.114,WOOD,Model.WOOD)
	paper.b(0,0,.059,3.36,2.58,.051,PAPER,Model.PAINT)
	for s: int in [-1,1]:
		paper.b(s*1.599,0,.092,.037,2.4,.021,RED)
		paper.b(0,s*1.184,.092,3.203,.034,.021,RED)
	paper.b(0,.608,.099,2.985,.036,.021,RED)
	paper.label("404室永久押金充公令",0,.862,.124,.265,RED,true)
	paper.label("甲方　房东王大妈",0,.42,.118,.132,TRIM,true)
	for i in 7:
		paper.b(0,.265-i*.152,.109,2.747,.026,.018,BOARD)
	paper.label("¥ 300",0,-.497,.122,.237,RED,true)
	paper.b(.827,-.786,.129,1.05,.296,.04,RED,0,9.)
	paper.label("押金充公",.827,-.786,.172,.19,LIME,true).rotation.z=.157
	_hint = paper.label("破除三道封印",0,-1.032,.197,.156,RED,true)
	target(contract,"boss_contract",Vector3.ZERO,Vector3(3.5,2.69,.196))
	paper.flush()
	_gold = glow(contract,Vector3(0,.314,1.27),WARM,2.,3.91)
	for i in 3:
		var pos: Vector3 = [Vector3(-.978,.0,.214),Vector3(.978,.0,.214),Vector3(0,.0,.214)][i]
		var seal := batch(contract,"Seal",pos)
		var tint: String = [PINK,WARM,ALERT][i]
		seal.b(0,0,0,.688,.688,.071,BLACK,0,45.)
		seal.b(0,0,.034,.618,.618,.075,tint,Model.NEON,45.)
		seal.b(0,0,.086,.541,.541,.051,TRIM,0,45.)
		seal.label(["暗影","镜面","天降"][i],0,.072,.136,.174,tint,true)
		_seal_text.append(seal.label("封",0,-.128,.14,.112,LIME,true))
		if i<2:
			target(seal.root,"boss_shadow" if i==0 else "boss_mirror",Vector3.ZERO,Vector3(1.026,1.122,.218))
		_seals.append(seal.root)
		seal.flush(false)
	var bell := batch(parent,"AlarmBell",Hall.RED_CROSS+Vector3.UP*2.983)
	bell.b(0,.24,0,.065,.427,.064,TRIM)
	bell.disk(0,.013,0,.264,.244,GOLD,Model.STEEL)
	bell.disk(0,-.127,0,.337,.066,WARM,Model.NEON)
	bell.b(0,-.194,0,.126,.123,.127,RED)
	bell.label("504" if has_chen else "警铃",0,.012,.274,.143,BLACK,true)
	target(bell.root,"boss_bell",Vector3.ZERO,Vector3(.825,.632,.832))
	bell.flush(false)
	_bell = bell.root
	var nut := batch(parent,"IronWalnut" if has_chen else "IronBell")
	for side: int in [-1,1]:
		nut.b(.128*side,0,0,.294,.48,.423,WOOD if has_chen else GOLD,Model.WOOD if has_chen else Model.STEEL)
		nut.b(.128*side,0,0,.237,.54,.33,BOARD,Model.WOOD)
		nut.b(.128*side,0,0,.198,.334,.493,TRIM)
	nut.flush()
	_walnut = nut.root
	_walnut.hide()
	var zone := batch(parent,"Warning")
	for s: int in [-1,1]:
		zone.b(1.32*s,.033,0,.082,.036,2.71,ALERT,Model.NEON)
		zone.b(0,.033,1.32*s,2.71,.036,.082,ALERT,Model.NEON)
	zone.pool(Vector3(0,.018,0),Vector2(3.6,3.6),RED,.78)
	zone.flush(false)
	warning = zone.root
	warning.hide()
	var hammer := batch(warning,"Stamp")
	hammer.b(0,.332,0,1.647,.64,1.643,WOOD,Model.WOOD)
	hammer.b(0,.023,0,1.743,.106,1.749,RED)
	hammer.b(0,.94,0,.762,.642,.748,GOLD)
	hammer.label("房东代章",0,.335,.828,.312,WARM,true)
	hammer.flush()
	_stamp = hammer.root
	var mirror:=batch(parent,"Refractor",Vector3(5.411,.0,-1.089),24.)
	_refractor=mirror.root
	mirror.b(0,1.012,0,.776,1.972,.106,WOOD,Model.WOOD)
	mirror.b(0,1.012,.056,.702,1.857,.059,STEEL,Model.GLASS)
	mirror.b(.0,1.92,.054,.723,.049,.07,BOARD,Model.WOOD)
	for k:int in [-1,1]:mirror.b(.297*k,.033,0,.089,.066,.306,TRIM,Model.STEEL)
	mirror.flush(false)
	if has_zhou:
		var zhou:=batch(_refractor,"Zhou",Vector3(-.531,.0,-.27),19.)
		_zhou=zhou.root
		preload("res://scripts/ui/visitor_cast.gd").make(zhou,5,false)
		target(_zhou,"boss_ally",Vector3(0,.85,.0),Vector3(.551,1.78,.388))
	var flash:=batch(parent,"ReflectedBeam")
	flash.b(0,0,0,.038,1.,.038,WARM,Model.NEON)
	flash.flush(false)
	_reflected=flash.root
	_reflected.hide()
	_refractor.hide()
	if _zhou:
		for child:Node in _zhou.get_children():
			if child is Area3D:child.collision_layer=0
	var pointer := batch(parent,"EastExit",Vector3(.128,2.144,6.53),180)
	_pointer = pointer.label("←　东楼梯间  504",0,0,.014,.228,WARM,true)
	pointer.flush(false)
	for i in 8:
		var ray := batch(parent,"Pledge")
		ray.b(0,0,0,.022,1.,.022,[WARM,SAFE,PINK,ALERT][i%4],Model.NEON)
		ray.flush(false)
		ray.root.hide()
		_rays.append(ray.root)


func reflect_light(active:bool,remaining:float,seal:int)->void:
	if not active or not is_instance_valid(_refractor):return
	if not _refractor.visible and _zhou:
		for child:Node in _zhou.get_children():
			if child is Area3D:child.collision_layer=8
	_refractor.show()
	var t:=1.-smoothstep(.0,.64,remaining)
	_refractor.position.x=lerpf(5.53,6.342,t)
	_refractor.rotation.y=lerpf(.62,1.84,t)
	_reflected.visible=t>.75 and seal>0
	if _reflected.visible:
		var origin:=_refractor.position+Vector3(0,1.42,0)
		var end:=Hall.LEASE+Vector3(.978,.0,.31)
		var span:=end-origin
		_reflected.transform=Transform3D(Basis(Quaternion(Vector3.UP,span.normalized())).scaled_local(Vector3.ONE+Vector3.UP*(span.length()-1.)),(origin+end)*.5)

func gather(dt: float, eye: Vector3, forward: Vector3) -> void:
	if _gather>1.15:
		return
	_gather += dt
	var end := eye+forward*.68+forward.cross(Vector3.UP)*.215-Vector3.UP*.189
	for i in _rays.size():
		var ray: Node3D = _rays[i]
		var t := clampf((_gather-.064*i)/.615,.0,1.)
		ray.visible = t>.0 and t<1.
		if ray.visible:
			var angle := i*TAU/8.
			var start := Hall.LEASE+Vector3(sin(angle)*2.46,1.45*cos(angle),.282)
			var tip := start.lerp(end,smoothstep(.0,1.,t))
			var tail := start.lerp(end,smoothstep(.0,.92,t-.182))
			var span := tip-tail
			if span.length_squared()>.000001:
				ray.transform = Transform3D(Basis(Quaternion(Vector3.UP,span.normalized())).scaled_local(Vector3(1.,span.length(),1.)),(tip+tail)*.5)


func update(stamp: float, nut: float, shadow: int, mirror: int, top: bool, dark: bool, gold: bool, charge: float) -> void:
	if not is_instance_valid(contract):
		return
	_stamp.position.y = 2.91*smoothstep(0.,.293,stamp)
	_walnut.visible = nut>0.
	_walnut.position = Hall.RED_CROSS+Vector3.UP*(1.86+nut*4.2)
	_walnut.rotation.z = nut*8.39
	_bell.visible = not top
	_seals[0].visible = shadow>0
	_seals[1].visible = mirror>0
	_seals[2].visible = not top
	for i in 2:
		if not _seals[i].visible and _seals[i].get_child_count()>0:
			for area: Node in _seals[i].get_children():
				if area is Area3D and area.collision_layer!=0:
					area.collision_layer = 0
	_seal_text[0].text = str(shadow)+" 次" if dark else "熄灯"
	_seal_text[1].text = "待折射" if shadow>0 else str(mirror)+" 次"
	_seal_text[2].text = "红叉引核桃" if _old_chen else "红叉引铁铃"
	_gold.light_energy = 3.2+charge*.291 if gold else 1.53
	_hint.text = ("封印解除　%d%%" % roundi(charge*40.)) if gold else "破除三道封印"
