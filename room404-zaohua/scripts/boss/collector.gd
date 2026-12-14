extends "res://scripts/boss/voxel_set.gd"
## Articulated inspection party. The left hand and back pack are independent
## hit volumes, attached to the same joints as the visible weak points.
const Faces = preload("res://room404/world/cast.gd")

var root: Node3D
var _head: Node3D
var _chest: Node3D
var _arm: Node3D
var _torch: Node3D
var _flash: OmniLight3D
var _feet: Array[Node3D] = []
var _stars: Node3D
var _lids: Node3D
var _mouth: Node3D
var _vip: Node3D
var _halo: OmniLight3D
var _step := .0
var box: Node3D
var ledger: Node3D


func build(parent: Node3D) -> void:
	var base := batch(parent,"Landlord")
	root = base.root
	target(root,"boss_body",Vector3(0,1.44,0),Vector3(1.01,2.69,.628),16)
	base.pool(Vector3(0,.012,0),Vector2(2.04,1.53),BLACK,.75)
	var coat := batch(root,"Coat",Vector3(0,1,0))
	_chest = coat.root
	for dir: int in [-1,1]:
		var leg := batch(root,"Hip",Vector3(.227*dir,1.12,0))
		leg.b(0,-.495,0,.338,1.,.36,BLACK,Model.PLAID)
		leg.b(0,-.97,.061,.355,.221,.488,TRIM)
		leg.b(0,-1.076,.061,.38,.075,.524,BLACK)
		leg.flush()
		_feet.append(leg.root)
		coat.b(.54*dir,.804,0,.299,.35,.412,RED,Model.PLAID,10.*dir)
		coat.post(Vector3(.525*dir,.779,0),Vector3(.659*dir,.374,.115),.253,RED)
		var hand := batch(coat.root,"Wrist",Vector3(.659*dir,.374,.115))
		hand.post(Vector3.ZERO,Vector3(-.067*dir,.235,.395),.221,RED)
		hand.b(-.067*dir,.251,.411,.198,.213,.197,"d18d6e",Model.SKIN)
		hand.b(-.047*dir,.18,.302,.262,.224,.171,"8d273a",Model.PLAID,.0,.0,-31.)
		for k:int in 4:
			hand.b(-.073*dir,.328-.052*k,.502,.188,.045,.051,"eaa97e",Model.SKIN)
			hand.b(-.147*dir,.331-.052*k,.532,.033,.022,.008,"f3ccac",Model.SKIN)
		hand.b(-.16*dir,.283,.468,.069,.128,.096,"e4a47f",Model.SKIN,dir*29.)
		hand.flush()
		if dir<0:
			_arm = hand.root
			_abacus()
		else:
			_torch = hand.root
			_flashlight()
	coat.b(0,.531,0,1.02,.962,.632,RED,Model.PLAID)
	coat.b(0,.192,0,1.074,.355,.695,RED,Model.PLAID)
	coat.b(0,.911,0,.855,.202,.528,RED)
	for k:float in [-1.,1.]:
		coat.b(k*.122,.987,.284,.167,.348,.103,"872138",Model.PLAID,-k*49.)
		coat.b(k*.494,.312,.327,.054,.37,.021,"a0252a",Model.PLAID,-k*6.)
		coat.b(k*.204,.273,.339,.244,.041,.037,"922431",Model.PLAID,k*6.)
	coat.b(0,.5,.326,.046,.774,.068,TRIM)
	for i in 5:
		coat.b(0,.164+.177*i,.363,.062,.046,.038,GOLD)
	for i in 11:
		var x := .176+.214*(i%2)
		var y := .149+.143*floori(i*.5)
		for side in [-1,1]:
			var z := .347 if y<.38 else .314
			coat.b(side*x,y,z,.098,.036,.017,PAPER)
			coat.b(side*x,y,z,.039,.098,.024,PAPER)
			coat.b(side*x,y,z+.014,.037,.042,.024,GOLD)
			coat.b(side*(x+.058),y-.044,z,.073,.032,.024,LEAF,0,23.)
	for i in 5:
		var x := .392+.059*i
		var y := .26-.031*i
		coat.b(x,y,.396,.086,.082,.036,GOLD,Model.STEEL)
		coat.b(x,y-.151,.393,.044,.259,.029,GOLD,Model.STEEL)
		coat.b(x+.02,y-.252,.393,.085,.051,.036,GOLD,Model.STEEL)
	coat.flush()
	var head := batch(coat.root,"Head",Vector3(0,1.354,0))
	_head = head.root
	Faces.face(head,"eeb28b","593657","landlord")
	glow(_head,Vector3(-.174,.489,.043),PINK,1.04,1.09)
	_head.scale = Vector3.ONE*1.141
	_head.get_node("BrowL").rotation.z = -.39
	_head.get_node("BrowR").rotation.z = .39
	_lids = _head.get_node("Lids")
	_mouth = _head.get_node("Mouth")
	head.flush()
	var meter := batch(coat.root,"Meter",Vector3(0,.624,-.458),180.)
	box = meter.root
	meter.b(0,0,0,.866,1.034,.324,STEEL,Model.STEEL)
	meter.b(0,0,.177,.765,.9,.068,TRIM)
	meter.b(0,.067,.217,.675,.3,.031,BLACK)
	meter.label("¥ 9800",0,.074,.241,.157,ALERT,true)
	meter.label("商业用电",0,.299,.25,.129,WARM,true)
	for i in 5:
		meter.b(.128*(i-2),-.201,.217,.055,.129,.04,ALERT,Model.NEON)
	meter.flush()
	target(box,"boss_meter",Vector3.ZERO,Vector3(1.,1.18,.56))
	_halo = glow(box,Vector3(0,.1,.43),ALERT,2.5,1.7)
	var stars := batch(_head,"Stars",Vector3(0,.452,0))
	_stars = stars.root
	for i in 3:
		var x := .44*sin(i*TAU/3.)
		var z := .44*cos(i*TAU/3.)
		stars.b(x,0,z,.189,.051,.057,WARM,Model.NEON)
		stars.b(x,0,z,.057,.171,.057,WARM,Model.NEON)
	stars.flush(false)
	var vip := batch(_head,"VIP",Vector3(0,0,.4))
	_vip = vip.root
	vip.b(0,0,0,1.042,.476,.048,GOLD,Model.NEON)
	vip.b(0,0,.029,.973,.404,.035,BLACK)
	vip.label("VIP 119秒",0,0,.059,.174,WARM,true)
	vip.flush(false)


func _abacus() -> void:
	var frame := batch(_arm,"Abacus",Vector3(-.063,.302,.588))
	ledger = frame.root
	frame.b(0,0,-.032,.831,.715,.115,WOOD,Model.WOOD)
	frame.b(0,0,.03,.766,.64,.054,BLACK)
	frame.b(0,.185,.094,.742,.169,.071,RED)
	frame.label("欠租名单",0,.185,.136,.119,WARM,true)
	for i in 7:
		var x := (i-3)*.095
		frame.b(x,-.084,.071,.027,.334,.034,GOLD)
		for j in 4:
			frame.b(x,-.24+j*.068+(.053 if j>=i%4 else 0.),.108,.077,.049,.055,WARM if i%2 else BOARD,Model.NEON)
	frame.flush()
	target(ledger,"boss_abacus",Vector3(0,0,.049),Vector3(.96,.83,.252))


func _flashlight() -> void:
	var torch := batch(_torch,"Torch",Vector3(-.06,.34,.54))
	torch.b(0,0,0,.194,.224,.521,BLACK)
	torch.b(0,0,.235,.284,.287,.16,TRIM)
	torch.b(0,0,.336,.235,.232,.068,ALERT,Model.BULB)
	torch.pool(Vector3(0,0,.389),Vector2(1.15,1.15),ALERT,.63,true)
	torch.b(0,-.374,0,.114,.64,.125,WOOD)
	torch.b(0,-.646,0,.422,.221,.456,RED)
	torch.b(0,-.77,0,.478,.073,.476,GOLD)
	torch.flush()
	_flash = glow(_torch,Vector3(0,.341,.96),ALERT,2.28,3.39)


func animate(dt: float, time: float, phase: int, running: bool, exposed: bool, stun: float, vip: float) -> void:
	_step += dt*(9.68 if running else 2.1)
	var step := sin(_step)*(.52 if running else .035)
	var down := stun>0.
	_feet[0].rotation.x = step
	_feet[1].rotation.x = -step
	_chest.position.y = .987 + absf(step)*.14
	_chest.rotation.z = step*.138 + (sin(time*10.8)*.127 if down else .0)
	_chest.rotation.x = .075 if running else ((.56 if phase==3 else .31) if down else .0)
	_arm.rotation.x = -.26*step-.125
	_torch.rotation.x = .17*step+.112*sin(time*3.26) + (.63 if down else .0)
	_head.rotation.y = sin(time*2.2)*.119
	_lids.visible = down or fmod(time+1.73,3.7)<.124
	Faces.articulate(_mouth,.34+.2*sin(time*13.5))
	_stars.visible = down
	_stars.rotation.y = time*5.28
	_vip.visible = vip>0.
	if is_instance_valid(box):
		if phase>1:
			box.queue_free()
			box = null
		else:
			_halo.light_color = Color(PINK if exposed else ALERT)
			_halo.light_energy = 2.+.65*sin(7.*time)
	if is_instance_valid(ledger) and phase==3:
		ledger.queue_free()
		ledger = null
	_flash.light_energy = 1.54 if not down else .0
	root.scale = Vector3.ONE*(3.2/2.8 if phase==3 else 1.)
