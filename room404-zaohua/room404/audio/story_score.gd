extends RefCounted
## Only visible events and public lease facts select the score. No check of
## a visitor's true identity, correct answer, evidence or prospective ending.
const ROOMS:=["","rain","cistern","glass","porcelain","blackout","carbon","daybreak"]
const ENDINGS:=["","handover","stairs","witness","keeper","forfeit","renewal"]
const EPILOGUES:=["","hospital","station","street"]

static func cue(s:Dictionary)->String:
	# Vigilance can remain high in the saved final frame of the hearing.
	# Once the film starts, the cut is timed to the film's printed tail.
	match s.mode:
		"menu":return "night"
		"intro":return "prologue"
		"film":return EPILOGUES[s.ep] if s.ep else ENDINGS[s.end_no]
		"shoes","sleep","breach","receipt":return ""
	if s.void_audio or s.hiding or s.tape_left>0. or s.delay>0.:return ""
	match s.mode:
		"table":return "debt"
		"audit":return "summons"
		"roll":return "" if s.page=="last" else "names"
	if s.mode not in ["room","peek"]:return ""
	# The knock inside the room and the reply from the hallway need air.
	if s.event=="lu" and not s.visited:return ""
	if s.visitor:return "threshold" if s.night<5 else "debt"
	if s.night==2:
		if s.get("supper_left",0.)>0. or s.f.get("fed_tv",false):return "porcelain"
		if s.event=="drama":return "opera"
	if s.event=="sun":return "cistern"
	if not s.cover and s.circuits.altar and s.incense in [1,2]:return "incense"
	if s.ghosts.has("mirror"):return "carbon"
	return ROOMS[s.night]

static func level(s:Dictionary,key:String)->float:
	if not key:return 0.
	match s.mode:
		"menu":return .43
		"intro":return .31
		"film":return .41
		"peek","table","roll":return .215
		"audit":return .32
	if s.off_hook or s.ringing>0. or s.overload>0.:return .14
	if key=="opera" or key=="incense":return .23
	if s.visitor or not s.circuits.light:return .22
	return .29
