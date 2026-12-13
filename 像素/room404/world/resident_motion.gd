extends RefCounted
## Joint poses are sampled in local model space. No actor motion modifies a hit body.
const HEAD := Vector3(0,2.349,.026)
const CRT := Vector3(0,1.217,.368)
const OFFER := Vector3(-.662,1.443,.18)


static func _beat(start: float, peak: float, end: float, t: float) -> float:
	return smoothstep(start,peak,t) * (1.-smoothstep(peak,end,t))


static func landlady(p: Dictionary, t: float, leasing: bool, round_number: int) -> void:
	var coat: Node3D = p.boss.get_node("Coat")
	var offer: Node3D = coat.get_node("Offer")
	var hand: Node3D = coat.get_node("Point")
	var face: Node3D = p.aunt
	offer.get_node("Lease").visible = leasing
	hand.get_node("Key").visible = leasing
	offer.get_node("Badge").visible = not leasing
	hand.get_node("Torch").visible = not leasing
	var lean := .0
	var surprise := .0
	if leasing:
		var lift := smoothstep(.04,.21,t)
		var extend := smoothstep(.32,.56,t)-.63*smoothstep(.82,.99,t)
		var nod := _beat(.445,.52,.68,t)
		var shake := _beat(.65,.716,.85,t)
		lean = .115*extend
		face.rotation = Vector3(.07+.206*nod,-.254*_beat(.08,.23,.41,t),-.143+.17*extend)
		offer.position = OFFER + Vector3(.095*lift,.072*lift-.23*(1.-lift),.195*extend)
		offer.rotation = Vector3(.43*(1.-lift)-.092*extend,.13*(1.-lift),-.193+.115*lift+.078*extend)
		hand.rotation = Vector3(.39-.7*shake,.051,-.11+.28*shake)
		hand.get_node("Key").rotation.z = .314*sin(t*32.1)*(.43+.57*shake)
		face.get_node("Mouth").scale.y = .41+.93*absf(sin(t*22.73))*(1.-smoothstep(.71,.825,t))
		face.get_node("Lids").visible = _beat(.292,.318,.352,t)>.25 or _beat(.691,.712,.732,t)>.18
		surprise = .89+nod*.35
	else:
		var accusation := _beat(.263,.483,.92,t)
		var recoil := smoothstep(.232,.368,t) if round_number==3 else 0.
		var sniff := _beat(.05,.43,1.12,t) if round_number==2 else 0.
		lean = .032*accusation+.17*sniff-.12*recoil
		offer.position = OFFER
		offer.rotation = Vector3(-.51*accusation,0,.132*accusation+.24*recoil)
		hand.rotation = Vector3(-.57*accusation+.44*sniff+.7*recoil,.355*sin(t*2.61),0)
		face.rotation = Vector3(.176*sniff-.28*recoil,.244*sin(t*1.55),.136*sin(t*2.8)-.296*recoil)
		face.get_node("Lids").visible = recoil>.2 or fmod(t,3.25)>3.145
		face.get_node("Mouth").scale.y = .69+.428*absf(sin(t*8.87))+.26*recoil
		surprise = recoil
	coat.rotation.x = lean
	face.position = coat.basis*HEAD
	face.get_node("BrowL").rotation.z = -.405+.337*surprise
	face.get_node("BrowR").rotation.z = .405-.405*surprise


## The television prop has a narrow picture tube. Hands emerge before the head,
## then both wrists fold over the cabinet edge as the counter drops in.
static func television(p: Dictionary, t: float, clock: float, withdraw: float, ending: bool) -> void:
	var body: Node3D = p.visitor.get_node("Torso")
	var page: Node3D = p.vip.get_node("Billboard")
	var lunge := smoothstep(.174,.421,t)
	var drag := smoothstep(.48,.612,t)
	var stutter := _beat(.413,.447,.484,t)
	var amount := (lunge-.09*stutter+.039*drag)*(1.-withdraw)
	var catch := _beat(.58,.628,.707,t)
	var settled := smoothstep(.69,.91,t)
	var strain := _beat(.08,.29,.67,fmod(clock,2.853))*settled
	var slump := .038*strain
	body.visible = amount>.004
	body.position = CRT+Vector3(.008*sin(5.*clock)*strain,.058*(1.-amount)-slump,-.537*(1.-amount))
	body.rotation.x = .086*catch-.075*strain
	body.get_node("Left").rotation.x = -1.06*(1.-smoothstep(.21,.642,t))-.226*strain-.96*withdraw
	body.get_node("Right").rotation.x = -.88*(1.-smoothstep(.3,.57,t))+.099*strain-.76*withdraw
	body.get_node("Head").rotation = Vector3(.349*strain+.192*catch+.23*withdraw,
			-.21*strain if not ending else .23,-.221*catch-.088*strain)
	page.visible = t>=.504 and withdraw<.94
	page.position.y = 2.37+.851*(1.-smoothstep(.504,.61,t))-.107*catch+.034*_beat(.651,.69,.745,t)
	page.rotation.z = .059*catch-.012*strain
	if ending:
		body.get_node("Left").rotation.x = -1.17-.55*sin(clock*4.)


static func noodles(p: Dictionary, t: float, salute: float, ending: bool) -> void:
	var bowl: Node3D = p.worker.get_node("Bowl")
	var sticks: Node3D = bowl.get_node("Sticks")
	var noodles_mesh: Node3D = bowl.get_node("Strands")
	var cycle := fmod(t,3.29)
	var lift := smoothstep(.22,.86,cycle)-smoothstep(1.41,1.963,cycle)
	var sip := _beat(.78,1.175,1.626,cycle)
	var raise_bowl := maxf(salute,1. if ending else .0)
	var slurp := lift*(1.-raise_bowl)
	bowl.position = Vector3(-.097-.114*raise_bowl,.934+.036*slurp+.16*raise_bowl,.254+.059*raise_bowl)
	bowl.rotation.z = .14*raise_bowl
	noodles_mesh.scale.y = .51+.537*slurp-.413*sip*(1.-raise_bowl)
	noodles_mesh.position.y = .124+.091*sip*(1.-raise_bowl)
	sticks.rotation.z = -.264+.218*slurp-.029*sin(t*17.9)
	sticks.position.y = .103+.092*slurp
	p.worker_head.position.y = 1.482-.06*sip*(1.-raise_bowl)
	p.worker_head.rotation = Vector3(.166*slurp-.265*raise_bowl,
		.125*slurp-.223*(1.-lift)*(1.-raise_bowl),-.086*raise_bowl)


static func impostor(actor: Node3D, t: float) -> void:
	# The head starts upright. The joints snap on the glass cue before the arms reach out.
	var head: Node3D = actor.get_node("Head")
	var arms: Node3D = actor.get_node("Arms")
	var turn := smoothstep(.242,.414,t)
	var grab := smoothstep(.527,.764,t)
	head.rotation.z = (1.-turn)*PI*.5-.089*_beat(.376,.412,.58,t)
	head.position.z = .172+.074*grab
	head.get_node("Smile").scale.y = .114+.886*smoothstep(.44,.678,t)
	arms.position.z = .147-.294*(1.-grab)
	arms.rotation.x = -.162*_beat(.54,.692,.94,t)


static func bed_guest(p: Dictionary, t: float, retract: float) -> void:
	if retract<.334:
		var progress := smoothstep(0.,.334,retract)
		p.withdraw.visible = true
		p.withdraw.position.x = -3.2-.934*progress
		p.withdraw.position.y = -.025*progress
	else:
		p.withdraw.visible = false
	if not p.bill.visible and not p.smoke.visible:
		return
	var fraud: bool = p.bill.visible
	var arm: Node3D = (p.bill if fraud else p.smoke).get_node("Reach")
	var present := smoothstep(.062,.394,t)
	var stop := _beat(.283,.407,.58,t)
	arm.position.x = -.422+.912*present+.048*stop
	arm.rotation.z = .042*stop+.006*sin(t*18.8)
	arm.get_node("Gift").rotation.z = (-1.42*(1.-smoothstep(.21,.405,t))+.061*stop) if fraud else .057*sin(t*6.8)


static func walnut(p: Dictionary, t: float, attack: bool, knocks: int, since_knock: float) -> void:
	if p.walnut.visible:
		var impact := .24 if attack else .52
		var floor_height := 2.93 if attack else .303
		var excess := .0
		if t<impact:
			excess=(3.41-floor_height)*(1.-pow(t/impact,2.))
		elif t < impact+.22:
			excess=.242*sin((t-impact)*PI/.22)
		elif t < impact+.355:
			excess=.082*sin((t-impact-.22)*PI/.135)
		if attack:
			var deflect := smoothstep(.24,.718,t)
			p.walnut.position = Vector3(1.265*deflect,2.93+excess-2.621*deflect,3.035-.147*deflect)
		else:
			p.walnut.position = Vector3(-.806-.334*smoothstep(.435,1.04,t),floor_height+excess,-1.22)
		p.walnut.rotation.y = minf(t,1.02)*7.58
	if p.ceiling.visible:
		var flinch := _beat(.0,.105,.383,since_knock)
		p.elder.position.y = 3.95-.654*smoothstep(.419,.883,t)+.166*flinch
		p.elder.rotation = Vector3(1.16-.33*flinch,.173*sin(t*2.21),-.239*knocks)
