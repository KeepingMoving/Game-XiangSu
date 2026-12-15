extends Node
## Check the same story commands against the physical controls and the player-facing screen.
const Session:=preload("res://scripts/story/session.gd")
const Print:=preload("res://room404/ui/print_shop.gd")
const Action:=preload("res://scripts/ui/action_label.gd")
var g:Session
var shell
var page:Control
var screen
var output:=""
var calls:=0
var errors:=0
var mobile:=false
var keys:Dictionary={}
var sounds:Array[String]=[]
var speech:Array[String]=[]

func check(ok:bool,context:String)->void:
	calls+=1
	if not ok:
		errors+=1
		if errors<24:push_error(context)

func _ready()->void:
	var args:=OS.get_cmdline_user_args()
	if args and DisplayServer.get_name()!="headless":
		output=args[0]
		DirAccess.make_dir_recursive_absolute(output)
	mobile=args.has("mobile")
	RuleNotebook.save_path=""
	GlobalState.initialize()
	g=Session.new(GlobalState.s)
	g.sound.connect(func(id:String,_anchor:String)->void:sounds.append(id))
	g.line.connect(func(actor:String,words:String,scope:String)->void:
		if scope in ["radio","phone","tv","tape"] and actor:
			check(g.sheet.duration(actor,words)>0.,"missing voice for "+scope+" "+words)
			speech.append(scope))
	if args.has("screen"):
		screen=load("res://scripts/story/story_screen.gd").new()
		add_child(screen)
		shell=screen.surfaces.appliance
		for tag:String in ["tv","breaker","phone","radio"]:
			g.night(5)
			g.interact(tag)
			await show_panel("screen_"+tag)
	else:
		shell=load("res://scripts/story/appliance_faces.gd").new(Print.new(g.choose))
	await grid()
	await television()
	await receiver()
	await telephone()
	classic()
	print("DEVICE CHECKS ",calls," ERRORS ",errors)
	get_tree().quit(1 if errors else 0)

func show_panel(tag:String="")->void:
	g.s.mobile=mobile
	if screen:
		var opening:bool=screen.surfaces.page!=g.s.page
		screen.refresh(g,{},.23)
		if opening:
			await get_tree().create_timer(.2).timeout
			screen.refresh(g,{},.016)
		page=screen
	else:
		if page:page.free()
		page=Control.new()
		page.size=get_viewport().get_visible_rect().size
		add_child(page)
		shell.mount(page,g,false)
		shell.tick(g,.23)
	await get_tree().process_frame
	await get_tree().process_frame
	keys.clear()
	for b:Button in page.find_children("*","Button",true,false):
		if not b.is_visible_in_tree() or not b is Action:continue
		var id:String=b.get_meta("story_id",str(b.name))
		check(id not in keys,"duplicate action "+id)
		check_glyphs(Action.SANS,b.caption)
		keys[id]=b
		var box:=b.get_global_rect()
		check(Rect2(Vector2.ZERO,page.size).encloses(box),"off-screen "+id)
		check(b.disabled or g.option(id)>=0 or id=="dismiss","inactive command enabled "+id)
		if screen:
			check(screen.hits.has(id)!=b.disabled,"wrong pointer availability "+id)
			if not b.disabled:
				var at:Vector2=screen.hits.get(id,Rect2()).get_center()*screen.u
				check(screen.hit(at)==id,"mapped press on "+id+" reaches "+screen.hit(at))
	for label:Label in page.find_children("*","Label",true,false):
		if not label.is_visible_in_tree() or not label.text:continue
		check(label.get_line_count()==label.get_visible_line_count(),"clipped "+label.text)
		var font:=label.get_theme_font("font")
		if label.autowrap_mode==TextServer.AUTOWRAP_OFF:
			var width:=font.get_string_size(label.text,0,-1,label.get_theme_font_size("font_size")).x
			check(width<=label.size.x+1.,"too wide "+label.text)
		check_glyphs(font,label.text)
	for row:Array in g.s.list:
		var id:String=row[0]
		check(id in keys,"missing physical "+g.s.page+" button "+id)
		if id in keys:check(keys[id].disabled==(g.option(id)<0),"wrong disabled state "+id)
	await snap(tag)

func snap(tag:String)->void:
	if tag and output:
		await RenderingServer.frame_post_draw
		var shot:=get_viewport().get_texture().get_image()
		check(shot.save_png(output+"/"+tag+".png")==OK,tag+" screenshot")

func check_glyphs(font:Font,caption:String)->void:
	for letter:String in caption:
		if letter.strip_edges() and not font.has_char(letter.unicode_at(0)):
			check(false,"unavailable glyph "+letter+" in "+caption)

func hit(id:String)->void:
	check(id in keys and not keys[id].disabled,"cannot press "+id)
	if id not in keys or keys[id].disabled:return
	if screen:
		var b:Control=keys[id]
		g.choose(screen.hit(b.get_global_transform_with_canvas()*(b.size*.5)))
	else:keys[id].pressed.emit()

func grid()->void:
	g.night(1)
	g.interact("breaker")
	await show_panel("covered")
	check(keys.power_altar.disabled,"sealed circuit stays blocked")
	hit("power_light")
	await show_panel()
	check(not g.s.circuits.light and "grid_toggle" in sounds,"lamp switch")
	hit("close")
	g.night(4)
	g.interact("breaker")
	await show_panel()
	hit("power_tv")
	await show_panel("tripped")
	check(g.s.warning and not g.s.circuits.tv and "grid_overload" in sounds,"two-circuit limit")
	check(shell.warning.text==g.s.warning,"overload warning on the meter")
	hit("power_light")
	await show_panel()
	hit("power_tv")
	await show_panel("grid")
	check(g.s.circuits.tv and not g.s.warning,"power restored after disconnecting lamp")

func television()->void:
	g.night(1)
	g.interact("tv")
	await show_panel("news")
	check(shell.voice.text==g.s.body,"the whole news item is on the tube")
	check("tv" in speech,"telecast speech routed")
	hit("ch3")
	await show_panel("locked")
	check(not shell.picture,"no early camera")
	hit("toggle_tv")
	await show_panel("off")
	check(not g.s.circuits.tv and g.s.body in shell.voice.text,"no power")
	hit("toggle_tv")
	g.night(2)
	g.interact("tv")
	await show_panel()
	hit("ch2")
	await show_panel("drama")
	check(g.s.channel==2 and "channel_cut" in sounds,"channel selection")
	hit("close")
	g.s.done=g.s.jobs.duplicate()
	g.s.event_index=1
	g.advance(3.)
	check(g.s.page=="tv" and g.option("turn")==0 and g.option("skip_ad")>0,"open the ad with a safe default")
	if g.s.page!="tv":return
	await show_panel("ad")
	check(not "ch1" in keys and not "toggle_tv" in keys and "我好饿" in shell.subtitle.text,"the guest interrupts the four channels")
	for clue:String in ["热面","暖水瓶","干面","冲泡","别按","递给","加餐"]:
		check(not clue in shell.voice.text+shell.source.text+shell.subtitle.text,"the CRT does not reveal "+clue)
	var start:String=shell.small_clock.text
	g.advance(5.)
	shell.tick(g,5.)
	check(shell.small_clock.text!=start and "114" in shell.small_clock.text,"advertisement countdown")
	await snap("ad_running")
	hit("turn")
	check(g.exploring(),"turn away from the ad")
	g.interact("tv")
	check(g.exploring() and g.s.ad_left==114.,"an empty-handed visit cannot reopen the CRT")
	g.interact("breaker")
	await show_panel()
	hit("power_tv")
	g.advance(1.)
	await show_panel("stuck")
	check(g.s.circuits.tv and shell.warning.text and g.s.ad_left==113.,"power cannot bypass the deadline")
	hit("close")
	# Compatibility with an older interrupted device panel. It must
	# remain dismissible even if presented without a live picture.
	g.s.circuits.tv=false
	g.Media.tv(g)
	await show_panel()
	check(keys.has("dismiss") and not shell.picture,"a powerless interruption can be put away")
	for n:int in [3,4,5]:
		g.night(n)
		g.s.circuits.tv=true
		g.interact("tv")
		await show_panel()
		hit("ch4")
		await show_panel("trial"+str(n))
	g.s.tv_after=true
	g.advance(2.36)
	shell.tick(g,2.36)
	check(shell.screen.get_shader_parameter("intrusion")>.7,"snow intrusion follows actual exposure")
	await show_panel("snow")
	hit("ch3")
	await show_panel("empty")
	check(shell.picture and shell.picture._feed_only and shell.picture._visitor_id==0,"empty stairwell")
	g.s.event="copy"
	g.Door.arrive(g)
	g.Media.tv(g,3)
	await show_panel("copy")
	check(shell.picture and shell.picture._visitor_id==g.s.visitor.id and g.has("seen"),"live visitor feed")
	hit("close")
	check(g.exploring(),"left the CRT")
	g.night(6)
	g.s.circuits.light=false
	g.s.circuits.tv=true
	g.interact("tv")
	await show_panel("roster")
	check(shell.voice.text==g.s.body,"sixth night roll")

func receiver()->void:
	g.night(2)
	g.interact("radio")
	await show_panel("radio")
	hit("fm988")
	g.advance(.92)
	await show_panel("committee")
	var start:String=shell.small_clock.text
	g.advance(.52)
	shell.tick(g,.52)
	check(start!=shell.small_clock.text and g.s.radio_left>0.,"live broadcast countdown")
	hit("fm875")
	await show_panel("station")
	check(g.s.radio==875 and "tuner" in sounds,"retune action")
	hit("fm0")
	await show_panel()
	check(g.s.radio==0,"power off the set")
	hit("close")
	for night:int in [3,4,5,6,7]:
		g.night(night)
		g.interact("radio")
		g.choose("fm988")
		await show_panel()
		check(shell.voice.text==g.s.station,"full notice on night "+str(night))
		if night in [3,4]:
			if night==4:g.mark("answered_copy")
			hit("fm875")
			await show_panel()
			check(shell.voice.text==g.s.station,"hospital or correction")
	g.night(6)
	g.mark("qing")
	g.s.proof.cassette=[]
	g.s.circuits.light=false
	g.interact("radio")
	await show_panel()
	hit("fm404")
	g.advance(6.25)
	await show_panel("tape")
	check(g.s.tape_left==7.75 and shell.voice.text==g.s.body,"tape transcript")
	var midway:float=shell._progress.size.x
	g.advance(7.75)
	shell.tick(g,7.75)
	check(g.has("tape") and "tape_end" in sounds,"heard to the end")
	check(midway>0. and shell._progress.size.x>midway*2.,"finished tape holds its full progress until retuned")
	check_glyphs(Action.SANS,shell.small_clock.text)
	await snap("tape_done")
	# A phone rotation, pause or window resize recreates the cabinet.
	if screen:
		g.pause()
		screen.refresh(g,{},0.)
		await get_tree().process_frame
		g.pause()
	await show_panel("tape_reopen")
	check(shell.small_clock.text=="收听结束" and is_equal_approx(shell._progress.size.x,shell._span),"finished tape persists across layout rebuild")
	hit("fm0")
	await show_panel()
	check(shell._progress.size.x==0.,"power switch clears completed program")
	check("radio" in speech and "tape" in speech,"broadcast and recorded voices routed")

func telephone()->void:
	g.night(1)
	g.interact("phone")
	await show_panel("repair")
	check(not g.s.off_hook and keys.has("close") and not keys.has("dial"),"repair order blocks early calls")
	g.night(5)
	g.s.event="double"
	g.interact("phone")
	await show_panel("incoming")
	hit("incoming")
	await show_panel("liu")
	hit("close")
	check(not g.has("check_liu") and "hang" in sounds,"hanging up interrupts a call")
	g.night(6)
	g.mark("qing")
	g.mark("tape")
	g.interact("phone")
	await show_panel("wall")
	hit("messages")
	await show_panel("messages")
	hit("message1")
	await show_panel("mother")
	g.advance(g.s.busy+.01)
	await show_panel("callback")
	hit("phone")
	await show_panel()
	hit("zero")
	await show_panel("desk")
	hit("dial03")
	await show_panel("nurse")
	check(g.s.page=="call" and g.s.busy>0.,"nurse connected")
	g.advance(g.s.busy+.01)
	await show_panel()
	hit("phone")
	await show_panel()
	hit("dial")
	await show_panel("dial")
	check(keys.call.disabled,"empty dial cannot call")
	for digit:String in ["1","2","3","4","0"]:
		hit("key"+digit)
		await show_panel()
	hit("erase")
	await show_panel()
	hit("key5")
	await show_panel("number")
	check(shell.digits.text=="12345" and "dial_contact" in sounds,"dial view reflects corrected number")
	hit("call")
	await show_panel("hotline")
	var remaining:String=shell.small_clock.text
	g.advance(.61)
	shell.tick(g,.61)
	check(remaining!=shell.small_clock.text and shell.voice.text==g.s.body,"live hotline transcript and countdown")
	await snap("call_running")
	check("phone" in speech,"telephone voice routed")
	hit("close")
	g.night(7)
	g.interact("phone")
	await show_panel("seven")
	hit("extensions")
	await show_panel("extensions")
	hit("dial406")
	await show_panel("guard")
	check("phone_guard" in sounds and not g.s.confirmed,"chalk before completion")
	g.advance(g.s.busy+.01)
	await show_panel("ended")
	hit("extensions")
	await show_panel("confirmed")
	check(g.s.confirmed==["406"] and "已通话" in keys.dial406.caption,"confirmed line marked")

func classic()->void:
	# Shared hardware must still emit each old action into the original lease.
	GlobalState.begin_night(1)
	var s:=GlobalState.s
	var art:=Print.new(GlobalState.action)
	var routes:={"tv":"channel_3","radio":"tune_right","phone":"dial_2","power":"switch_light"}
	for id:String in routes:
		var old:=preload("res://scripts/ui/electrics.gd").new(art)
		var stage:=Control.new()
		stage.size=Vector2(1920,1080)
		add_child(stage)
		s.overlay=id
		old.build(stage,s,id,false)
		var button:=stage.find_child(routes[id],true,false) as Button
		check(button!=null and not button.disabled,"classic control "+id)
		if button:button.pressed.emit()
		old.refresh(s,.3)
		match id:
			"tv":check(s.channel==3 and old.picture.visible,"classic CCTV")
			"radio":check(s.radio==404,"classic tuner")
			"phone":check(s.dial=="2" and old.digits.text=="2","classic dial")
			"power":check(not s.circuits.light,"classic light")
		stage.find_child("back",true,false).pressed.emit()
		check(not s.overlay,"close classic "+id)
		stage.free()
