extends "res://tests/story_stage.gd"
## Read the rendered reply in the actual game, including the hit map used
## by mouse, touch and keyboard. Seed a night, caller and carried items.

func _ready()->void:
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():
		out=args[0]
		DirAccess.make_dir_recursive_absolute(out)
	touch=args.has("mobile")
	RuleNotebook.save_path=""
	stage=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	stage.ledger.path="user://story_replies_"+str(Time.get_ticks_usec())+".json"
	add_child(stage)
	get_window().focus_exited.disconnect(stage._lost_focus)
	stage.ui.inspect=true
	stage._set_option("mobile",touch)
	game=stage.story
	await wait_frames(9)
	await direct_captions()
	await return_cost()
	await loan()
	await impressions()
	await follow_up()
	await other_papers()
	await broadcast()
	await waiting()
	await court()
	await roll_call()
	await taboo()
	for issue in stage.ui.bounds_errors:check(false,issue)
	for path:String in [stage.ledger.path,stage.ledger.path+".bak"]:
		if FileAccess.file_exists(path):DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("REPLIES checks=",count," errors=",errors," touch=",touch)
	await preload("res://tests/scene_teardown.gd").release(stage)
	get_tree().quit(int(errors>0))

func arrive(n:int,caller:String,turn:int=0,items:Array=[])->void:
	game.night(n)
	for item:String in items:game.take(item)
	var index:=0
	for entry:Array in game.Book.EVENTS[n]:
		if entry[0]==caller:break
		index+=1
	game.s.event_index=index
	game.s.event=caller
	game.Door.arrive(game)
	game.s.turn=turn
	game.interact("door")
	await wait_frames(6)

func direct_captions()->void:
	for row:Array in [[3,"nurse",2,"pick0","cc_asknurse20"],[4,"copy",3,"pick1","cc_askcopy31"],[4,"copy",3,"pick0","cc_askcopy30"]]:
		await arrive(row[0],row[1],row[2])
		if row[4]=="cc_askcopy30":
			game.mark("seen")
			game.Door.round_at(game,false)
			await wait_frames(3)
		await direct_line(row[3],row[4],true)
	for entry:Array in [["half",true],["hotline",true],["seal",true],["half",false]]:
		game.night(7)
		if entry[1]:game.bond("guard")
		game.mark("report")
		game.proof("half","半张合同","纸角重叠。")
		game.s.seal=1
		game.Court.begin(game)
		game.s.trial=4
		game.Court.talk(game)
		await wait_frames(6)
		await direct_line(entry[0],"cc_table"+entry[0],false)

func direct_line(action:String,clip:String,door:bool)->void:
	var index:int=game.option(action)
	check(index>=0,"missing spoken choice "+clip)
	if index<0:return
	var words:String=game.s.list[index][2]
	var assisted:bool="guard" in game.s.friends
	var has_reply:=not door and not assisted
	var tag:=clip+"_unguarded" if has_reply else clip
	await press(action)
	await wait_frames(7)
	check(game.s.delay>0. if door else game.s.mode=="audit" and (game.s.aid_time>0.)==assisted,"missing scene transition "+tag)
	check(AudioManager.speech.key_id==clip,"recording never started "+clip+" got "+AudioManager.speech.key_id)
	check(stage.ui.answering==words and not stage.ui.aside,"spoken line obscured by stage direction "+tag+" / "+game.s.body)
	await shot(tag)
	if clip not in ["cc_asknurse20","cc_tablehalf"]:return
	# Keep the visual wait in step with the real mixer on a fixed-fps run.
	var deadline:=Time.get_ticks_msec()+6500
	while AudioManager.speech.key_id==clip and Time.get_ticks_msec()<deadline:
		OS.delay_usec(18000)
		await get_tree().process_frame
	await wait_frames(10 if has_reply else 2)
	check(AudioManager.speech.key_id!=clip and not stage.ui.answering,"stale personal caption "+tag)
	check(game.s.delay>0. if door else game.s.page=="audit","explanation lost after "+tag)
	if has_reply:
		check(AudioManager.speech.key_id=="cc_resign" and "cc_resign" in game.sheet.lookup("landlady",stage.ui.aside),
			"the landlady's spoken reply was covered by the meter")
	else:check(not stage.ui.aside and game.s.body!=words,"stale aside after "+tag)
	await shot(tag+"_after")

func return_cost()->void:
	for row:Array in [[1,true,"印签",0,4],[0,true,"清障工具",0,3],[0,false,"",0,0]]:
		await arrive(6,"lu",4)
		game.s.seal=row[0]
		if row[1]:game.Kit.discover(game.s)
		game.Door.round_at(game,false)
		await wait_frames(5)
		var at:int=game.option("pick1")
		var item:String=row[2]
		if not item:
			check(at<0 and not "pick1" in stage.ui.hits,"return offered without a stamp or tool")
			await shot("return_empty")
			continue
		var other:="清障工具" if row[0] else "印签"
		check(at>=0 and item in game.s.list[at][2] and other not in game.s.list[at][2],"return hides cost "+item)
		if at<0:continue
		var tag:="return_seal" if row[0] else "return_tool"
		await shot(tag)
		if touch:
			await press("pick1",true)
			check(stage.ui.armed=="pick1" and game.s.seal==row[0] and game.s.f.tool_uses==4,"preview charged "+item)
		await press("pick1",true)
		await wait_frames(16)
		check(game.s.seal==row[3] and game.s.f.tool_uses==row[4],"wrong payment "+item)
		var remaining:="0" if row[0] else "3"
		check(item in game.s.impression and remaining in game.s.impression,"missing payment feedback "+item)
		readable(game.s.impression)
		await shot(tag+"_paid")

func after_lead()->void:
	# The dummy device still runs on a real mixer clock, independently of
	# the fixed simulation rate. Wait for the actual change of caption.
	var deadline:=Time.get_ticks_msec()+7500
	while stage.ui.answering and Time.get_ticks_msec()<deadline:
		# An uncapped GPU can otherwise exhaust the graphics harness's frame budget.
		OS.delay_usec(8000)
		await get_tree().process_frame
	check(stage.ui.answering=="","the reply did not replace the tenant's line")

func printed(copy:String)->Label:
	for line:Label in stage.ui.find_children("*","Label",true,false):
		if line.is_visible_in_tree() and line.text.replace("\n","")==copy.replace("\n",""):return line
	return null

func readable(copy:String)->void:
	var line:=printed(copy)
	check(line!=null,"missing from the response: "+copy)
	if not line:return
	var box:=line.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,line.size)
	check(box.position.x>stage.ui.size.x*.58 and Rect2(Vector2.ZERO,stage.ui.size).encloses(box),"right margin: "+copy)
	check(line.get_visible_line_count()==line.get_line_count(),"incomplete: "+copy)
	if line.get_line_count()>1:
		var end:=line.text.length()-1
		check(line.get_character_bounds(end).position.y==line.get_character_bounds(end-2).position.y,
			"orphaned ending: "+copy)
	var transform:Transform2D=get_viewport().get_final_transform()*line.get_global_transform_with_canvas()
	check(line.get_theme_font_size("font_size")*transform.y.length()>=11.,"illegible at current resolution: "+copy)
	for id:String in stage.ui.hits:
		var hit:Rect2=stage.ui.hits[id]
		check(not box.intersects(Rect2(hit.position*stage.ui.u,hit.size*stage.ui.u)),"printed over "+id)

func check_reading(id:String)->void:
	var area:Rect2=stage.ui.hits.get(id,Rect2())
	check(area.has_area() and id in stage.ui.nav and area.size.y>=74.,"inaccessible reading action "+id)
	check(area.size.x<stage.ui.w*.23 and area.position.y>stage.ui.top+630.,"reading action still occupies a dialogue choice: "+id)

func choices(n:int)->void:
	check(game.s.list.size()==n,"wrong number of alternatives")
	var previous:=Rect2()
	for row:Array in game.s.list:
		var id:String=row[0]
		if game.option(id)<0:
			check(not id in stage.ui.hits,"disabled alternative still active "+id)
			continue
		var area:Rect2=stage.ui.hits.get(id,Rect2())
		check(area.has_area() and id in stage.ui.nav and area.size.y>=90.,"missing alternative "+id)
		check(not area.intersects(previous) and stage.ui.hit(area.get_center()*stage.ui.u)==id,"overlapping alternatives "+id)
		previous=area

func loan()->void:
	await arrive(2,"chen",2,["driver","smoke"])
	choices(5)
	var sec:float=game.s.visit_time
	var original:String=game.s.dialogue
	await press("hear")
	check(game.s.visit_time<=sec and game.s.body==original and game.s.toast_left<=0.,"replay keeps the spoken sentence without a second floating copy or a time bonus")
	await shot("five")
	var start:Vector2=stage.ui.hits.pick0.get_center()*stage.ui.u
	var finish:Vector2=stage.ui.hits.pick1.get_center()*stage.ui.u
	button(start,true)
	await wait_frames(2)
	button(finish,false)
	await wait_frames(2)
	check(game.s.page=="talk" and not stage.ui.armed,"sliding off a row cannot confirm it")
	if touch:
		await press("pick0",true)
		check(stage.ui.armed=="pick0" and not game.s.proof and game.s.items.driver==1,"preview must not lend the tool")
		await shot("preview")
		stage.command("pause")
		await wait_frames(2)
		stage.command("pause")
		await wait_frames(3)
		check(not stage.ui.armed,"pause clears the preview")
		await press("pick0",true)
		check(stage.ui.armed=="pick0" and game.s.page=="talk","resume still needs a second tap")
	await press("pick0",true)
	await wait_frames(17)
	check(game.s.page=="response" and "loan" in game.s.proof,"loan selected")
	if "loan" not in game.s.proof:return
	var slip:Array=game.s.proof.loan.duplicate()
	check_reading("next")
	for copy:String in slip:readable(copy)
	await shot("loan")
	stage.command("pause")
	await wait_frames()
	check(game.s.paused and not "next" in stage.ui.hits and not printed(slip[0]),"paper covered by pause")
	await shot("paused")
	stage.command("pause")
	await wait_frames(16)
	readable(slip[1])
	await press("leave")
	check(game.exploring() and not printed(slip[0]),"leave hides the slip")
	game.interact("door")
	await wait_frames(16)
	readable(slip[1])
	check(game.s.proof.loan==slip and game.s.items.driver==0,"reentry must not reissue the slip")
	await shot("reopen")
	await press("next")
	check(game.exploring() and not game.s.event and not printed(slip[0]),"stow ends the encounter")
	await key(KEY_TAB)
	check(game.s.page=="book","the folio is still accessible")
	await key(KEY_TAB)
	check(game.exploring(),"the folio closes")

func impressions()->void:
	await arrive(1,"liu")
	await shot("question")
	await press("pick0")
	await wait_frames(16)
	check_reading("next")
	var note:String=game.s.impression
	check(note!="" and game.s.exchange.is_empty() and game.s.change_from>game.s.vigilance,"a quieter reply without paper")
	readable(note)
	await shot("lead")
	await after_lead()
	readable(note)
	await shot("observation")
	await key(KEY_ENTER)
	check(game.s.turn==1 and game.s.page=="talk" and not printed(note),"keyboard advances once and clears reaction")
	await arrive(2,"chen",2)
	await press("pick2")
	await wait_frames(16)
	check(game.s.exchange.is_empty() and not game.s.proof,"no gift when declined")
	readable(game.s.impression)
	await after_lead()
	await shot("declined")

func follow_up()->void:
	await arrive(6,"qing")
	await press("pencil")
	await wait_frames(16)
	if "teeth" not in game.s.proof:
		check(false,"pencil is missing")
		return
	var title:String=game.s.proof.teeth[0]
	readable(title)
	await shot("pencil")
	if game.s.list.size()==1:await press("next")
	check(game.s.list.size()>1 and game.option("fetch")>=0,"a reply can open another decision")
	choices(game.s.list.size())
	await shot("follow")
	await press("fetch")
	check(game.exploring() and not printed(title),"fetching hides the pencil imprint")

func other_papers()->void:
	for event:Array in [[3,"nurse",1,"pick3","badge"],[5,"zhang",3,"pick2","dispatch"],[5,"repair",0,"repair","electric"]]:
		await arrive(event[0],event[1],event[2])
		await press(event[3])
		await wait_frames(15)
		check(event[4] in game.s.proof,"missing evidence "+event[4])
		if event[4] in game.s.proof:
			for copy:String in game.s.proof[event[4]]:readable(copy)
			await shot(event[4])

func broadcast()->void:
	await arrive(4,"copy",3)
	game.s.circuits.tv=true
	await press("monitor")
	await press("zoom")
	check(stage.eye.enlarged,"CCTV zoom retained")
	await shot("zoom")
	await press("zoom")
	await press("pick3")
	await wait_frames(18)
	check(game.s.radio_left>0. and "erase" in game.s.proof,"radio and receipt arrive together")
	if "erase" in game.s.proof:readable(game.s.proof.erase[1])
	check_reading("next")
	await shot("radio")

func waiting()->void:
	await arrive(6,"lu",3)
	await press("pick0")
	check(game.s.delay>0. and not "next" in stage.ui.hits,"waiting is not a decision")
	await shot("silence")
	game.advance(game.s.delay+.02)
	await wait_frames(12)
	check_reading("next")
	await shot("empty")
	await press("next")
	check(game.s.turn==4 and game.s.page=="talk","resume from silence")

func court()->void:
	game.night(7)
	game.Court.begin(game)
	await wait_frames(5)
	await press("surname")
	await wait_frames(13)
	check(game.s.page=="answer" and game.s.change_from>game.s.vigilance,"table reply")
	check_reading("continue")
	await shot("table")
	await press("continue")
	check(game.s.page=="talk" and game.s.trial==1,"next hearing")
	game.mark("report")
	game.proof("half","半张合同","纸角重叠。")
	game.s.seal=1
	game.s.trial=4
	game.Court.talk(game)
	await wait_frames(8)
	choices(5)
	await shot("table_five")

func roll_call()->void:
	await press("tear")
	await press("lights")
	await press("residential")
	await press("hand"+str(game.s.left_slot))
	await press("pull")
	check(game.s.mode=="roll","reached the register")
	await press("name0")
	check_reading("next_name")
	await press("next_name")
	check(game.s.roll==1,"read and stow the first entry")
	game.s.roll=7
	game.Court.roll(game)
	await wait_frames()
	await press("ask_owner")
	check_reading("ask_again")
	await press("ask_again")
	await press("agent")
	check_reading("last")
	await shot("keeper")
	await press("last")
	check_reading("settle")

func taboo()->void:
	await arrive(1,"liu",2)
	choices(4)
	if touch:
		await press("pick3",true)
		check(not game.s.cut and game.s.page=="talk","the preview cannot announce the taboo")
		await shot("before_cut")
	await press("pick3",true)
	check(game.s.mode=="breach" and not stage.ui.hits,"no actions during the interruption")
	await wait_frames(11)
	await shot("cut")
