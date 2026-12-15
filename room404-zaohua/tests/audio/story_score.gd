extends Node
## The director must follow the actual lease, including silent states. No sound
## hardware is needed for this test. story_score_mix records its audible result.
const Session:=preload("res://scripts/story/session.gd")
var checks:=0
var failed:=0
var g:Session
var policy:Script

func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:
		failed+=1
		push_error(why)

func cue()->String:
	g.sync()
	return policy.cue(g.s)

func asset(key:String,seconds:float=0.)->void:
	var path:="res://room404/audio/score/"+key+".ogg"
	check(ResourceLoader.exists(path),"missing recording "+key)
	if not ResourceLoader.exists(path):return
	var song:AudioStreamOggVorbis=load(path)
	check(song!=null and song.get_length()>6.,"unreadable "+key)
	if song and seconds>0.:
		check(absf(song.get_length()-seconds)<.035,"wrong picture length "+key)

func _ready()->void:
	GlobalState.initialize()
	g=Session.new(GlobalState.s)
	var path:="res://room404/audio/story_score.gd"
	check(ResourceLoader.exists(path),"no score policy for the seven nights")
	if ResourceLoader.exists(path):
		policy=load(path)
		rooms()
		cinema()
	print("STORY SCORE checks=",checks," errors=",failed)
	get_tree().quit(1 if failed else 0)

func rooms()->void:
	var nights:=[]
	for night:int in range(1,8):
		g.night(night)
		var home:=cue()
		check(home!="" and home not in nights,"missing or repeated room theme "+str(night))
		nights.append(home)
		asset(home)
		g.interact("table");g.choose("diary")
		check(cue()==home,"opening diary restarts the music")
		g.dismiss()
		g.tension(50)
		check(cue()=="","high vigilance must cut music")
		g.tension(-50)
		check(cue()==home,"room score returns after vigilance falls")
	g.night(1)
	g.done("floor")
	g.advance(3.)
	var threshold:=cue()
	check(g.s.event=="liu" and threshold!="" and threshold!=nights[0],"first knock")
	asset(threshold)
	g.interact("door")
	check(cue()==threshold,"lens restarts the phrase")
	g.s.hiding=true
	check(cue()=="","wardrobe breathing")
	g.s.hiding=false
	check(cue()==threshold,"leaving the wardrobe restores the same music")
	g.night(2)
	g.s.event_index=1
	g.done("bin")
	g.done("radio")
	g.advance(3.)
	check(g.s.event=="drama" and cue()=="opera","TV call needs erhu")
	asset("opera")
	g.choose("turn")
	g.take("hot")
	g.interact("tv")
	check(g.has("fed_tv") and g.s.supper_left>0. and cue()=="porcelain","warm voice after the bowl")
	g.advance(3.)
	check(cue()=="porcelain","never resume the cry after feeding")
	g.night(3)
	g.s.cover=false
	g.s.circuits.altar=true
	g.take("incense",3)
	g.use("altar",.6)
	check(g.s.incense==1 and cue()=="incense","first joss stick")
	asset("incense")
	g.use("altar",.6)
	check(cue()=="incense","second joss stick restarts the rite")
	g.use("altar",.6)
	check(cue()==nights[2],"incense release")
	g.s.ghosts.mirror="real"
	var reflection:=cue()
	check(reflection!="" and reflection!=nights[2],"mirror apparition")
	g.s.ghosts.mirror="fake"
	check(cue()==reflection,"music revealed the impostor")
	g.night(4)
	g.s.tape_left=4.
	check(cue()=="","tape hiss owns this passage")
	g.s.tape_left=0.
	check(cue()==nights[3],"score resumes after tape")
	g.night(5)
	g.s.queued="still"
	g.s.delay=1.
	check(cue()==nights[4],"a brief delayed reply must not kill the theme")
	g.night(6)
	g.s.event="lu"
	g.Door.arrive(g)
	check(cue()=="debt","the interior knock stays over the same score as the interview")
	g.interact("door")
	check(cue()!="","door interview returns")
	g.night(7)
	g.Court.begin(g)
	var desk:=cue()
	check(desk!="" and desk!=nights[6],"the deposit hearing")
	asset(desk)
	g.Court.split(g,"tear")
	var audit:=cue()
	check(audit!="" and audit!=desk,"split the carbon")
	asset(audit)
	g.mode("roll")
	g.Court.roll(g)
	check(cue()!="" and cue()!=audit,"calling names")
	asset(cue())
	g.s.roll=7
	g.Court.roll(g)
	g.choose("agent")
	g.choose("last")
	check(cue()=="names","no unexpected gap at the last roll call")
	for mode:String in ["shoes","sleep"]:
		g.mode(mode)
		check(cue()!="","music absent in "+mode)
	for mode:String in ["breach","receipt"]:
		g.mode(mode)
		check(cue()=="","must stop in "+mode)

func cinema()->void:
	g.home()
	check(cue()=="night","original lobby theme")
	g.replay(0)
	check(cue()!="night","intro must have its own edit")
	asset(cue(),65.)
	g.skip()
	check(cue()=="night","skip from album")
	var reels:=[]
	var lengths:=[15.,16.,15.,14.,15.,14.]
	for n:int in range(1,7):
		g.home()
		g.history.cases.append(n)
		g.replay(n)
		g.s.vigilance=80
		var key:=cue()
		check(key!="" and key not in reels,"missing ending "+str(n))
		asset(key,lengths[n-1])
		reels.append(key)
		if n==3:
			g.s.full=true
			for i:int in range(1,4):
				g.Court.next_panel(g)
				var ep:=cue()
				check(ep!="" and ep not in reels,"missing epilogue "+str(i))
				asset(ep,10.)
				reels.append(ep)
