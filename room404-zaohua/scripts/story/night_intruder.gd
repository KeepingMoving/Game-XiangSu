extends RefCounted
## A face without the caller's identifying clothes. Local forward is -Z.
## This set has no physics bodies, save data, or independent timers.
const M:=preload("res://room404/world/model.gd")
const Rest:=preload("res://scripts/story/night_rest.gd")
const COAT:="10171b"
const CREASE:="222d30"
const HOLLOW:="070a0d"
const CHALK:="8c9386"
var figure:Node3D
var skull:Node3D
var sleeves:Array[Node3D]=[]
var knees:Array[Node3D]=[]
var spill:OmniLight3D
var bounce:OmniLight3D
var hall:Node3D

func build(room)->void:
	var door:M=room._model("threshold_spill",Vector3(0.,0.,4.04))
	hall=door.root
	# A short continuation of the existing landing beyond the missing grille.
	door.b(0.,1.8,1.95,5.,3.6,.14,"526e6a",M.PAINT)
	door.b(0.,.55,1.85,5.,1.1,.07,"294b47",M.PAINT)
	door.b(0.,.015,1.,4.8,.03,2.1,"747264",M.FLOOR_TILE)
	door.b(-.47,2.55,.76,1.24,.062,.1,"c0ffe6",M.NEON)
	for x:float in [-.89,-.81,1.26]:
		door.b(x,1.55,1.72,.058,3.15,.065,"263634",M.STEEL)
	door.flush(false)
	spill=OmniLight3D.new()
	spill.light_color=Color("acefdc")
	spill.omni_range=4.8
	spill.position=Vector3(.05,1.95,.19)
	hall.add_child(spill)
	bounce=OmniLight3D.new()
	bounce.light_color=Color("a0b5cc")
	bounce.omni_range=2.4
	bounce.position=Vector3(-3.57,1.19,-4.13)
	hall.add_child(bounce)
	var body:M=room._model("visitor_shadow")
	figure=body.root
	body.b(0,1.19,0,.46,.83,.31,COAT,M.PLAID)
	body.b(0,1.48,-.01,.57,.26,.33,COAT)
	body.b(0,1.56,-.01,.49,.17,.32,HOLLOW)
	body.b(0,1.65,-.04,.19,.26,.18,HOLLOW)
	for side:int in [-1,1]:
		body.b(.09*side,1.47,-.186,.072,.27,.035,CREASE,0,30.*side)
		body.b(.22*side,.97,.003,.075,.46,.34,HOLLOW,0,5.*side)
	for y:float in [.96,1.1,1.24,1.38]:body.b(.006,y,-.166,.026,.026,.014,"4e5047",M.STEEL)
	body.flush()
	var face:M=body.joint("Tilt",Vector3(0.,1.61,-.055))
	skull=face.root
	face.b(0,1.81,-.1,.338,.316,.297,HOLLOW)
	face.b(0,1.985,-.099,.273,.071,.26,HOLLOW)
	face.b(0,1.68,-.112,.235,.14,.235,"111416")
	face.b(0,1.728,-.237,.226,.153,.051,"393933")
	face.b(0,1.758,-.275,.048,.061,.047,"48473e")
	face.b(0,1.694,-.274,.15,.023,.028,"100f0e")
	for side:int in [-1,1]:
		face.b(.084*side,1.709,-.276,.044,.022,.026,HOLLOW,0,28.*side)
		face.b(.078*side,1.82,-.25,.119,.065,.05,"030506")
		face.b(.07*side,1.824,-.281,.026,.024,.018,"fbd39d",M.NEON)
		face.b(.144*side,1.764,-.216,.045,.253,.128,HOLLOW)
		for j:int in 3:
			face.b(side*(.035+.04*j),1.915-.009*j,-.248,.043,.102+.017*j,.043,"0a0e11")
		var arm:M=body.joint("Sleeve"+str(side),Vector3(.301*side,1.5,-.022))
		sleeves.append(arm.root)
		arm.b(.322*side,1.32,-.025,.155,.434,.207,COAT)
		arm.b(.328*side,.925,-.088,.135,.436,.153,COAT,0,0.,0.,13.)
		arm.b(.33*side,.72,-.13,.144,.087,.151,CREASE)
		arm.b(.33*side,.62,-.14,.109,.135,.088,CHALK,M.SKIN)
		for digit:int in 4:
			arm.b(.33*side+(.042-.028*digit)*side,.474,-.179,.021,.133+.036*digit,.029,CHALK,M.SKIN,1.7*digit*side,0.,16.)
		arm.b(.257*side,.573,-.151,.043,.13,.042,CHALK,M.SKIN,-17.*side)
		arm.flush()
		var leg:M=body.joint("Step"+str(side),Vector3(.117*side,.82,.016))
		knees.append(leg.root)
		leg.b(.123*side,.465,0,.178,.81,.182,HOLLOW)
		leg.b(.123*side,.069,-.041,.19,.129,.31,HOLLOW)
		leg.b(.123*side,.037,-.049,.2,.046,.317,"353531")
		leg.flush()
	face.flush()
	figure.hide()
	hall.hide()

func present(room,s:Dictionary)->void:
	var appears:bool=s.mode=="sleep" and s.unfinished and s.age>=Rest.IMPACT
	if not figure:
		if not appears:return
		build(room)
	figure.visible=appears
	hall.visible=appears
	if not appears:return
	var t:float=s.age-Rest.IMPACT
	var rush:=smoothstep(.34,.968,t)
	var step:=TAU*1.76*t
	var f:=clampf(t/.98,0.,1.)
	var travel:=.48*f+.52*rush
	figure.position=Vector3(.05-.29*sin(f*PI),absf(sin(step))*.077,3.98).lerp(Vector3(-2.392,-.084,.198),travel)
	figure.rotation=Vector3(-.1-.096*rush,.58+.085*sin(step),.045*cos(step))
	skull.rotation=Vector3(-.09+.18*rush,.27*(1.-smoothstep(.08,.25,t)),.52*(1.-smoothstep(.28,.42,t))-.16)
	for i:int in 2:
		var signum:=1.-i*2.
		knees[i].rotation.x=.56*sin(step)*signum
		sleeves[i].rotation.x=lerpf(-.48*sin(step)*signum,1.64 if i==0 else 1.3,smoothstep(.44,.84,t))
		sleeves[i].rotation.z=-signum*(.25+.15*sin(step))
	bounce.light_energy=.85*rush
	spill.light_energy=3.2+3.2*(1.-smoothstep(.0,.21,t))
