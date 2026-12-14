extends RefCounted
## Scene-local clocks. New nights and tour cuts discard the previous cues.
## Every action samples the actual state, so no late callbacks can change a result.
const Cast := preload("res://room404/world/resident_motion.gd")
const FINISHED := 30.0
const TV_DURATION := 1.694

var p: Dictionary
var lamps: Dictionary
var _state := {}
var _tour := ""
var _arrival := 0.
var _round := 0.
var _panel := 0.
var _clock := 0.
var _since_power := FINISHED
var _since_incense := FINISHED
var _since_knock := FINISHED
var _since_hit := FINISHED
var _since_bed := FINISHED
var _since_thanks := FINISHED
var _thanks := ""
var _exit := ""
var _exit_t := 0.
var _normal_light := {}


func _init(parts: Dictionary, lights: Dictionary) -> void:
	p = parts
	lamps = lights


func sync(now: Dictionary, reset: bool) -> void:
	var panel: String = now.get("panel","play")
	var previous: String = _state.get("panel","")
	for key in ["red","green","altar","tv"]:
		_normal_light[key] = lamps[key].light_energy
	if reset or panel=="tour" or previous=="tour":
		_arrival = 0.
		_round = 0.
		_panel = 0.
		_since_power = FINISHED
		_since_incense = FINISHED
		_since_knock = FINISHED
		_since_bed = FINISHED
		_since_hit = FINISHED
		_since_thanks = FINISHED
		_thanks = ""
		_exit = ""
		_exit_t = 0.
		_tour = ""
		_door("green",0.,0.)
		_door("red",0.,0.)
		p.withdraw.visible = false
	else:
		if now.get("power",true)!=_state.get("power",true):
			_since_power = 0.
		if now.get("knocks",0)>_state.get("knocks",0):
			_since_knock = 0.
		if now.get("incense",0)>_state.get("incense",0):
			_since_incense = 0.
		if now.get("hits",0)>_state.get("hits",0):
			_since_hit = 0.
		for id in [6,8]:
			if id in now.get("resolved",[]) and id not in _state.get("resolved",[]):
				_since_bed = 0.
		if now.get("boss",0)!=_state.get("boss",0):
			_round = 0.
		if panel!=previous:
			_panel = 0.
	_state = now
	if panel=="tour":
		Cast.landlady(p,0.,false,0)
		p.handle.rotation.x = 0.
		_wardrobe(0.)
		_incense(0,false)
		_papers(1.)
	else:
		advance(0.)


func acknowledge(tag: String) -> void:
	_since_thanks = 0.
	_thanks = tag


func tour_pose(shot: String, progress: float) -> void:
	var t := clampf(progress,0.,1.)
	if _tour!=shot:
		if _tour in ["green","red"]:
			_door(_tour,0.,0.)
		_tour=shot
	# The host owns visibility of gameplay props including destroyed evidence.
	# Only display the landlord here, leaving her disabled collision body untouched.
	p.boss.visible = shot=="landlady"
	match shot:
		"landlady":
			Cast.landlady(p,t,true,0)
		"tv":
			Cast.television(p,t,t*3.7,0.,false)
			lamps.tv.light_energy = float(_normal_light.tv)+.637*_pulse(.16,.39,.54,t)
		"red","green":
			var blink := _pulse(.035,.119,.412,t)
			var latch := _pulse(.192,.295,.541,t)
			var swing := smoothstep(.351,.78,t)
			if shot=="red":
				swing = .362*_pulse(.339,.576,.891,t)
			_door(shot,swing,latch)
			lamps[shot].light_energy = float(_normal_light[shot])+1.85*blink+.638*swing
		"evidence":
			_papers(t*3.4)


func end_tour() -> void:
	_tour = ""
	_door("red",0.,0.)
	_door("green",0.,0.)
	p.boss.visible = false
	Cast.landlady(p,0.,false,0)
	Cast.television(p,1.,0.,0.,false)
	_papers(1.)
	if _normal_light.has("tv"):
		lamps.tv.light_energy = _normal_light.tv


func open_exit(tag: String, progress: float) -> void:
	if tag not in ["green","red"]:
		return
	_exit = tag
	_exit_t = clampf(progress,0.,1.)
	_door(tag,smoothstep(.197,1.,_exit_t),_pulse(.0,.204,.713,_exit_t))
	lamps[tag].light_energy = float(_normal_light[tag])+1.2*smoothstep(.0,.857,_exit_t)


func _door(tag: String, swing: float, latch: float) -> void:
	var leaf: Node3D = p[tag].get_node("Leaf")
	leaf.rotation.y = 1.313*swing
	leaf.get_node("Lever").rotation.z = -.678*latch
	lamps.landing.light_energy = 1.27*swing
	lamps.landing.position = Vector3(0,2.,5.32) if tag=="green" else Vector3(-2.5,1.82,-4.87)
	if _normal_light.has(tag):
		lamps[tag].light_energy = _normal_light[tag]


func _wardrobe(open: float) -> void:
	p.wardrobe.get_node("Left").rotation.y = -open*1.18
	p.wardrobe.get_node("Right").rotation.y = open*1.18


func _incense(number: int, active: bool) -> void:
	for i in 3:
		var rod: Node3D = p.altar.get_node("Stick"+str(i))
		rod.visible = not active or i<number
		var current := active and i==number-1
		var drop := 1.-smoothstep(.0,.17,_since_incense) if current else .0
		rod.position.y = 1.144+.246*drop
		rod.rotation.z = .177*drop
		var spark: Node3D = rod.get_node("Spark")
		spark.visible = current and _since_incense>.11 and _since_incense<1.19
		if spark.visible:
			spark.position.y = .273+.153*_since_incense
			spark.rotation.y = _since_incense*5.15
			spark.scale = Vector3.ONE*maxf(.002,1.-smoothstep(.3,1.19,_since_incense))
	if active and number>0:
		lamps.altar.light_energy = float(_normal_light.altar)+.95*_pulse(.116,.215,.612,_since_incense)
	if p.general.visible:
		var recovery := 1.-smoothstep(.0,.27,_since_incense) if number==3 else .0
		p.general.position.y = -.405*recovery+.033*_pulse(.237,.312,.46,_since_incense)
		p.general.scale = Vector3.ONE*(1.-.12*recovery)
	if p.mosaic.visible:
		p.mosaic.rotation.z = .096*_pulse(.08,.137,.319,_since_incense)
		p.mosaic.position.y = .063*_pulse(.09,.204,.375,_since_incense)


func _papers(t: float) -> void:
	if p.flyer.visible:
		for j in 6:
			var u := smoothstep(.051*j,.347+.049*j,t)
			var bundle: Node3D = p.flyer.get_node("Bundle"+str(j))
			bundle.position = Vector3(.081*sin(3.14*u+j)*(1.-u),.1*sin(PI*u),-1.41*(1.-u))
			bundle.rotation.y = .43*(1.-u)
		var last := smoothstep(.21,.709,t)
		var top: Node3D = p.flyer.get_node("Sheet")
		top.position = Vector3(0,-.193*(1.-last)+.093*sin(PI*last),-.974*(1.-last))
		top.rotation.y = -.479*(1.-last)
	if p.pink.visible:
		var slide := smoothstep(.022,.485,t)
		var sheet: Node3D = p.pink.get_node("Sheet")
		sheet.position.z = -1.097*(1.-slide)
		sheet.rotation.y = -.24*(1.-slide)


func advance(delta: float) -> void:
	if _state.get("panel","")=="tour":
		return
	_clock += delta
	_arrival += delta
	_round += delta
	_panel += delta
	_since_power += delta
	_since_incense += delta
	_since_knock += delta
	_since_hit += delta
	_since_bed += delta
	_since_thanks += delta
	var panel: String = _state.get("panel","play")
	var boss: int = _state.get("boss",0)
	var ending := panel=="win"
	var guests := panel in ["menu","win","betrayal"] or boss>0
	var t := _arrival
	var hiding := panel=="hiding"
	_wardrobe(_pulse(0.,.154,.357,_panel) if hiding else 0.)
	var cut: bool = not _state.get("power",true) and not ending and boss!=3
	var snap := smoothstep(.0,.121,_since_power)+.072*_pulse(.11,.143,.23,_since_power)
	p.handle.rotation.x = 2.08*snap if cut else 0.
	_incense(_state.get("incense",0),boss==2 or 4 in _state.get("events",[]))
	if p.visitor.visible:
		var shrink := .0
		if _thanks=="tv":
			shrink = .432*_pulse(.021,.412,1.124,_since_thanks)
		if _exit:
			shrink = maxf(shrink,smoothstep(.0,.88,_exit_t))
		Cast.television(p,1. if guests else t/TV_DURATION,_clock,shrink,ending)
	if p.worker.visible:
		var salute := _pulse(.031,.31,1.105,_since_thanks) if _thanks=="mirror" else 0.
		Cast.noodles(p,t,salute,ending)
	if p.demon.visible:
		Cast.impostor(p.demon,t)
	Cast.bed_guest(p,_round if boss==2 else t,_since_bed)
	Cast.walnut(p,_round if boss==3 else t,boss==3,_state.get("knocks",0),_since_knock)
	if p.boss.visible:
		Cast.landlady(p,_round,false,boss)
	if p.contract.visible:
		_contract()
	if p.flyer.visible or p.pink.visible:
		_papers(t)
	if ending:
		p.tenant_head.rotation.x = -.22+.26*_pulse(.3,.652,1.28,_panel)
		p.tenant_head.rotation.y = -.371*_pulse(.036,.48,1.37,_panel)
		p.wave.rotation.z = .448*sin(_clock*4.419)
		p.okay.rotation.z = .041*_pulse(.2,.53,1.17,_panel)


func _contract() -> void:
	var page: Node3D = p.contract.get_node("Page")
	var stamp: Node3D = page.get_node("Stamp")
	var kick := _pulse(.0,.025,.104,_since_hit)
	var direction := 1. if int(_state.get("hits",0))%2==0 else -1.
	page.position.z = -.104*kick
	page.rotation.x = .042*kick
	page.rotation.z = .035*direction*kick
	# The seal lands after the walnut impact and peels back on the last hits.
	stamp.position.z = .166+.389*(1.-smoothstep(.161,.326,_round))+.028*kick
	var peel := maxf(0.,float(_state.get("hits",0))-8.)
	stamp.rotation.z = -.181*peel
	stamp.rotation.y = .147*peel
	stamp.position.y = -.391-.055*peel


static func _pulse(a: float, b: float, c: float, t: float) -> float:
	return smoothstep(a,b,t)*(1.-smoothstep(b,c,t))
