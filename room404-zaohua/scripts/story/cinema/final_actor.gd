extends RefCounted
## A visual-only puppet. Feet, wrists and gaze are keyed in actor space in metres.
## +Z faces the audience, -X is the actor's right. Poles keep elbows outside
## the torso and knees in front of the hips, even after a backwards seek.
const M := preload("res://room404/world/model.gd")
const Tenant := preload("res://scripts/apartment/tenant_model.gd")
const Visitors := preload("res://scripts/ui/visitor_cast.gd")
const Family := preload("res://room404/world/cast.gd")
const HERO := -1
const NEWCOMER := -2
const FATHER := -3
const CHEN := 2
const SURVEYOR := 3
const WANG := 4
const LU := 8
const NURSE := 9
const COATS := {HERO:"244a50", NEWCOMER:"c58a41", FATHER:"42535a", CHEN:"e5deca",
	SURVEYOR:"285174", WANG:"a32e43", LU:"785043", NURSE:"d8e9df"}
const SIDES := [-1., 1.]
var root := Node3D.new()
var hip := Node3D.new()
var head: Node3D
var eyes: Node3D
var jaw: Node3D
var _face: Vector3
var _lip: Vector3
var _id: int
var _joints: Array[Node3D] = []
var _coat: String
var _tone: String

func _init(setup, id: int, location: Vector3, yaw := 0., size := 1.) -> void:
	_id = id
	_coat = COATS[id]
	_tone = "da9975" if id in [FATHER, CHEN, SURVEYOR] else "e5af87"
	root.name = str({HERO:"零四", NEWCOMER:"下一位房客", FATHER:"孙建国", CHEN:"陈福来",
		SURVEYOR:"检查员", WANG:"王桂兰", LU:"陆明", NURSE:"孙小满"}[id])
	setup.add_child(root)
	root.position = location
	root.rotation.y = deg_to_rad(yaw)
	root.scale = Vector3.ONE * size
	hip.name = "Spine"
	root.add_child(hip)
	hip.position.y = .86
	var body: M = setup.model("衣襟", Vector3(0,-.86,0), 0., hip)
	if id == HERO:
		# Retain the actual 04 portrait, blend shapes, throat and repaired
		# button. His fixed mirror limbs are replaced with articulated ones.
		var original := Tenant.build(body.root, setup.finish, setup.fade)
		for child in original.person.get_children():
			if child is MultiMeshInstance3D or child.name == "RightForearm":
				child.free()
		head = original.head
	else:
		_torso(body)
		if id == FATHER:
			var father: M = setup.model("父亲", Vector3(0,1.553,.014), 0., body.root)
			Family.face(father, _tone, "a39883", "elder")
			father.b(0, .238, -.058, .398, .08, .367, "77766a")
			father.b(.024,.134,.214,.21,.006,.009,"aa6755")
			father.b(-.167,-.12,.227,.013,.012,.009,"834d42")
			father.flush()
			head = father.root
			head.scale = Vector3.ONE * .625
			jaw = head.get_node("Mouth")
		else:
			# IDs agree with story_visits. 10 is Xu Qing, Lu is visitor 8.
			Visitors._head(body, 5 if id == NEWCOMER else id, false, _tone, 4)
			head = body.root.get_node("Head")
			head.scale = Vector3.ONE * (.90 if id != WANG else 1.)
			eyes = head.get_node("Eyes")
			jaw = head.get_node("Jaw")
		_lip = jaw.position
		body.flush()
	_face = head.position
	for side: float in SIDES:
		_limbs(setup, side)
	pose(0.)

func _torso(m: M) -> void:
	var pattern := M.FLORAL if _id == WANG else M.PLAID
	var w := .44 if _id in [WANG, FATHER] else .376
	var trim := Color(_coat).darkened(.32).to_html(false)
	m.b(0,1.067,0,w,.462,.248,_coat,pattern)
	m.b(0,1.29,0,w+.033,.174,.238,_coat,pattern)
	m.b(0,1.353,0,w-.037,.104,.214,_coat,pattern)
	m.b(0,.839,0,w+.012,.062,.253,trim,M.PLAID)
	m.b(.0,1.396,.0,.145,.16,.149,_tone,M.SKIN)
	m.b(0,1.12,.129,.061,.508,.016,"e4dbc4")
	for side: float in SIDES:
		m.b(side*.069,1.315,.127,.089,.173,.029,trim,pattern,side*-36.)
		m.b(side*.054,1.322,.145,.053,.153,.018,"f1e5c9",0,side*-36.)
		m.b(side*(w*.5-.012),1.335,0,.094,.104,.22,_coat,pattern,side*-23.)
		m.b(.119*side,1.013,.129,.098,.132,.02,trim,pattern,side*3.)
		m.b(.119*side,1.063,.146,.103,.038,.017,_coat,pattern)
	for i: int in 5:
		m.b(0,.922+.074*i,.144,.014,.015,.01,"7d573b",M.BRASS,45.)
	if _id == NURSE or _id == SURVEYOR:
		m.b(.122,1.214,.153,.127,.065,.008,"f4ebd2")
		m.b(.122,1.25,.159,.022,.014,.012,"797057",M.BRASS)
		m.b(.122,1.234,.159,.124,.008,.005,"2b666b")
		m.label("孙小满" if _id == NURSE else "检查组",.122,1.206,.162,.026,"21515e")
	if _id == NEWCOMER:
		for s: float in SIDES:
			m.b(.149*s,1.24,.157,.072,.37,.05,"354148",M.PLAID,-7.*s)
			m.b(.154*s,1.17,.19,.068,.047,.024,"bb9a69",M.STEEL)
		m.b(0,1.13,-.196,.42,.56,.25,"373e40",M.PLAID)
	if _id == LU:
		m.b(0,1.021,.151,.306,.358,.025,"38555a",M.PLAID)
		for s: float in SIDES:
			m.b(.123*s,1.286,.151,.041,.258,.027,"3a5454",M.PLAID,-9.*s)
			m.b(.107*s,1.17,.17,.023,.024,.012,"c19962",M.BRASS)
		m.label("快 印",0,1.097,.17,.064,"f0d7a1")

func _limbs(setup, side: float) -> void:
	var bare := _id == CHEN
	var trim := Color(_coat).darkened(.25).to_html(false)
	var sleeve := M.FLORAL if _id == WANG else M.PLAID
	var length := .29
	for upper: bool in [true, false]:
		var arm: M = setup.model("上臂" if upper else "前臂", Vector3.ZERO, 0., root)
		_joints.append(arm.root)
		var w := .116 if upper else .099
		var cloth := _tone if bare and not upper else _coat
		arm.b(0,-length*.50,0,w,length+.024,w*1.13,cloth,M.SKIN if bare and not upper else sleeve)
		if upper:
			arm.b(0,-.036,0,.123,.092,.148,_coat,sleeve,-side*9.)
			if _id == SURVEYOR:
				arm.b(0,-.17,0,.126,.044,.144,"e2c578",M.PLAID)
		elif not bare:
			arm.b(0,-.268,0,.107,.061,.125,trim,sleeve)
			arm.b(0,-.296,0,.098,.021,.108,"eee4d1")
		arm.flush()
	var hand: M = setup.model("手", Vector3.ZERO, 0., root)
	_joints.append(hand.root)
	hand.b(0,0,.018,.084,.053,.091,_tone,M.SKIN)
	for f: int in 4:
		var x := (.031-.021*f)*side
		var z := .068+.008*sin(f*1.6)
		hand.b(x,-.005,z,.020,.032,.048,_tone,M.SKIN,0,2.*(1-f)*side,18.)
		hand.b(x,-.022,z+.026,.019,.035,.026,_tone,M.SKIN,0,0,14.)
		hand.b(x,-.029,z+.039,.012,.014,.005,"efc1a0")
	hand.b(-.044*side,-.018,.017,.029,.043,.062,_tone,M.SKIN,side*28.,side*-19.)
	hand.flush()
	for upper: bool in [true, false]:
		var leg: M = setup.model("大腿" if upper else "小腿",Vector3.ZERO,0.,root)
		_joints.append(leg.root)
		var cloth := "c3d4cf" if _id == NURSE else "2b3844"
		leg.b(0,-.20,0,.142 if upper else .117,.434,.154 if upper else .133,cloth,M.PLAID)
		leg.b(0,-.384,0,.143 if upper else .129,.062,.159 if upper else .149,cloth,M.PLAID)
		leg.b(0,-.397,.075,.109,.011,.009,"8cabae" if _id == NURSE else "35434f")
		leg.flush()
	var shoe: M = setup.model("鞋底",Vector3.ZERO,0.,root)
	_joints.append(shoe.root)
	var leather := "ece8d8" if _id == NURSE else "3c312b"
	shoe.b(0,.012,.033,.124,.024,.259,"211e21")
	shoe.b(0,.032,.033,.125,.018,.26,"a59075")
	shoe.b(0,.057,.031,.122,.047,.248,leather,M.PLAID)
	shoe.b(0,.087,.006,.114,.066,.156,leather,M.PLAID)
	shoe.b(0,.075,.115,.109,.029,.065,leather,M.PLAID)
	shoe.b(0,.037,.166,.084,.041,.018,leather,M.PLAID)
	for i: int in 4:
		shoe.b(0,.114-.009*i,.037+.019*i,.076,.009,.009,"cab296",0,0,13.)
	shoe.flush()

func _bone(node: Node3D, start: Vector3, end: Vector3, rest: float) -> void:
	var delta := end - start
	var frame := Basis(Quaternion(Vector3.DOWN, delta.normalized()))
	node.transform = Transform3D(frame * Basis.from_scale(Vector3(1.,delta.length()/rest,1.)),start)

func _bend(a: Vector3, b: Vector3, pole: Vector3, reach: float) -> Vector3:
	var line := b - a
	var elbow := pole.slide(line.normalized()).normalized()
	return (a+b)*.5 + elbow*sqrt(maxf(.0002, reach*reach - .25*line.length_squared()))

func hand(left: bool) -> Node3D:
	return _joints[8 if left else 2]

func foot(left: bool) -> Node3D:
	return _joints[11 if left else 5]

func reach(left: bool, wrist: Vector3, tilt := Vector3.ZERO) -> void:
	var i := 6 if left else 0
	var side := 1. if left else -1.
	var a := hip.transform * Vector3(.214*side,.468,0)
	var forward := lerpf(-.43,.96,smoothstep(1.32,1.49,wrist.y))
	var b := _bend(a,wrist,Vector3(.41*side,-1.,forward),.296)
	_bone(_joints[i],a,b,.29)
	_bone(_joints[i+1],b,wrist,.29)
	hand(left).transform = Transform3D(Basis.from_euler(tilt), wrist)

func step(left: bool, sole: Vector3, pitch := .0) -> void:
	var i := 6 if left else 0
	var side := 1. if left else -1.
	var a := Vector3(.086*side,hip.position.y-.022,hip.position.z)
	var ankle := sole+Vector3.UP*.111
	var knee := _bend(a,ankle,Vector3(side*.12,0,1),.377)
	_bone(_joints[i+3],a,knee,.40)
	_bone(_joints[i+4],knee,ankle,.40)
	foot(left).transform = Transform3D(Basis.from_euler(Vector3(pitch,.065*side,0)),sole)

func pose(t: float, pitch := .0, yaw := .0, talk := .0, lean := .0, down := .0) -> void:
	hip.position = Vector3(0,.86-down+.0025*sin(t*1.73),-.42*down)
	hip.rotation = Vector3(lean,.026*sin(t*1.3),-.007*sin(2.41*t))
	head.position = _face
	if _id == HERO:
		head.idle(t,talk,smoothstep(.07,.36,pitch))
	else:
		var phase := absf(fposmod(t+.62*_id,3.78)-.31)
		var blink := smoothstep(.024,.139,phase)
		if eyes:
			eyes.scale.y = .085+.915*blink
			jaw.position = _lip - Vector3.UP*.022*talk
		else:
			Family.articulate(jaw,talk)
	head.rotation = Vector3(pitch+.012*sin(t*2.2)-.034*talk, yaw+.015*sin(t*1.4), -.019+.013*sin(t*1.8))
	for side: float in SIDES:
		step(side>0,Vector3(.104*side,0,.029*side))
		reach(side>0,Vector3(.269*side,.759-down,.103+lean*.41),Vector3(1.26,0,.09*side))
