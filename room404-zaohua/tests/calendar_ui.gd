extends "res://tests/physical_ui.gd"
## Drive the shipping scene with real pointer/touch events. Only explicit page turns
## may put a resident's writing into the binder, even after finding the letter.
func _ready()->void:
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():
		out=args[0]
		DirAccess.make_dir_recursive_absolute(out)
	RuleNotebook.save_path=""
	touch=args.has("mobile")
	stage=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	stage.ledger.path="user://test_calendar_"+str(Time.get_ticks_usec())+".json"
	add_child(stage)
	stage.ui.inspect=true
	get_window().focus_exited.disconnect(stage._lost_focus)
	stage._set_option("mobile",touch)
	stage._set_option("low",touch)
	game=stage.story
	await wait_frames(16)
	await _clean_room()
	await _postcard()
	await _other_papers()
	await _altar_cut()
	for n:int in range(1,8):await _turn(n)
	await _archives()
	await _interrupt()
	check(stage.ui.bounds_errors.is_empty(),"outside safe area "+str(stage.ui.bounds_errors))
	print("CALENDAR UI ",count," failures=",errors," ",get_window().size)
	await _finish_layout()
	get_tree().quit(1 if errors else 0)

func _printed()->String:
	var words:=PackedStringArray()
	for node:Node in stage.ui.find_children("*","Control",true,false):
		if not node.is_visible_in_tree():continue
		if node is Label:words.append(node.text)
		elif node is InkLabel:words.append(node.caption)
	return "\n".join(words)

func _clean_room()->void:
	game.night(1)
	await wait_frames(18)
	await shot("00_empty")
	check(game.s.slots[0]=="" and game.s.hand=="","an empty hand on arrival")
	check("jobs" not in stage.ui.hits and "jobs" not in _field().buttons,"no invisible tap target under the clock")
	await key(KEY_R)
	check(game.exploring(),"R never brings up a chore sheet")
	game.dismiss()
	stage.command("pause")
	await wait_frames(4)
	await press("options")
	await press("controls")
	await _snapshot_page("00_controls")
	check("杂活" not in _printed() and "查房单" not in _printed(),"pause help omits both checklists")
	await press("return")
	await press("return")
	await press("pause")
	game.interact("bed")
	await _snapshot_page("00_bed")
	check("jobs" not in stage.ui.hits and "杂活" not in _printed(),"no task sheet at the bedside")
	game.dismiss()
	game.journal("book")
	await _snapshot_page("00_book")
	check("contract" not in stage.ui.hits and "jobs" not in stage.ui.hits and "awards" not in stage.ui.hits,"only found papers belong in a new binder")
	check("蓝色圆凹章" not in _printed() and "替人签字" not in _printed(),"the binder does not give instructions")
	check("06:55" not in _printed(),"the unsigned binder does not announce the appointment from an unread contract")
	await key(KEY_R)
	check(game.s.page=="book","R cannot close an open notebook")
	game.dismiss()
	for id:String in ["awards","folio:awards:0:-1","folio:journal:0:1","folio:history:0:0","folio:papers:0:0","folio:journal:-1:2"]:
		game.journal(id)
		check(game.exploring(),"cannot open a private or unavailable page from the room: "+id)
		game.dismiss()
	game.interact("cabinet")
	await _snapshot_page("00_cabinet")
	if "take_tool" in stage.ui.hits:
		await press("take_tool")
		await wait_frames(22)
		await shot("00_found")
		check(game.s.slots[0]=="tool","tool occupies the first pocket when acquired")
		var uses:int=game.s.f.get("tool_uses",0)
		game.journal("book")
		await _snapshot_page("00_found_book")
		check(uses>0 and str(uses)+"次" in _printed(),"binder shows remaining tool uses")
		game.dismiss()
		game.s.f.tool_uses=0
		await wait_frames(5)
		await shot("00_spent")
		game.journal("book")
		await wait_frames(15)
		check("0次" in _printed(),"the last use is visible, even when depleted")
	else:check(false,"the tool is available from its cabinet")
	game.dismiss()

func _postcard()->void:
	game.night(1)
	game.mark("draft")
	game.s.trash="ads"
	game.interact("trash")
	await _snapshot_page("00_letter")
	check(game.s.page=="draft" and game.s.body in _printed() and game.s.title in _printed() and game.s.label in _printed(),"complete paper letter and sender")
	_readable_choices()
	_actions(["keep_ticket","cross_ticket","close"])
	if touch and "keep_ticket" in stage.ui.hits:
		await press("keep_ticket",true)
		check(game.s.page=="draft" and stage.ui.armed=="keep_ticket" and not game.has("proofread"),"one touch only previews a decision")
	if "close" in stage.ui.hits:await press("close")
	else:game.dismiss()
	game.night(2)
	game.s.event_index=1
	game.interact("shoes")
	game.choose("right")
	game.dismiss()
	game.interact("cup")
	await _snapshot_page("00_bottles")
	_actions(["pair","void_pair","close"])
	_readable_choices()
	if touch and "pair" in stage.ui.hits:
		await press("pair",true)
		check(game.s.page=="draft" and stage.ui.armed=="pair" and not game.has("returned"),"preview before returning bottles")
		await press("pair",true)
		check("return_stub" in game.s.proof,"second touch returns both bottles")
	game.dismiss()

func _readable_choices()->void:
	for node:Node in stage.ui.find_children("*","Button",true,false):
		if not (node is InkLabel and node.is_visible_in_tree()) or node.name=="close":continue
		var needed:float=InkLabel.SONG.get_string_size(node.caption,0,-1,36).x
		check(node.size.x-12.>=needed,"letter choices should retain legible type on phones: "+node.caption)

func _other_papers()->void:
	game.night(3)
	game.mark("unsorted")
	game.s.trash="ads"
	game.interact("trash")
	await _snapshot_page("00_bills")
	_actions(["res_bill","biz_bill","close"])
	_readable_choices()
	await press("res_bill")
	check("meter" in game.s.proof,"collecting the retained bill")
	game.dismiss()
	game.night(5)
	game.interact("window")
	await _snapshot_page("00_towel")
	_actions(["curtain","cloth","close"])
	_readable_choices()
	await press("cloth")
	check(game.has("towel"),"collecting the cloth")
	game.night(4)
	game.interact("notice")
	await wait_frames(20)
	await press("keep_notice")
	game.journal("book")
	await press("papers")
	await press("folio:papers:0:0")
	await _snapshot_page("00_transcript")
	check(game.Book.RED_NOTICE in _printed() and "coupon4" in game.s.proof,"a copied notice keeps the words on the wall")
	check("原件" not in _printed() and "blue407" not in game.s.proof,"the binder cannot certify a handwritten copy as an original")
	await press("dismiss")

func _altar_cut()->void:
	game.night(4)
	game.interact("table")
	await press("diary")
	await wait_frames(24)
	var original:String=game.book.diary[4]
	var annotation:String=game.book.ink[4]
	check(original in _printed() and annotation in _printed(),"the fourth leaf already has both hands before the cut")
	await press("close")
	game.journal("book")
	await wait_frames(16)
	var before:=_printed()
	await press("close")
	game.interact("breaker")
	await wait_frames(12)
	check(game.s.page=="grid" and game.s.circuits.altar and game.s.incense==3,"the fourth night starts with three sticks on a live circuit")
	await press("power_altar")
	await _snapshot_page("10_cut_meter")
	check(not game.s.circuits.altar and game.s.veil and game.s.incense==0,"the meter switch extinguishes the incense")
	for rod:Node3D in stage.room._rods:check(not rod.visible,"no incense remains in the room")
	var warning:String=game.s.warning
	check(warning in _printed() and "香炉" in warning and "手账" not in warning and "蓝墨" not in warning,
		"the meter must describe the censer, not an invented binder change: "+warning)
	await press("close")
	game.journal("book")
	await _snapshot_page("10_cut_book")
	check(before==_printed(),"cutting power changes no visible notebook entries")
	await press("journal")
	await press("folio:journal:0:4")
	await _snapshot_page("10_cut_leaf")
	check(original in _printed() and annotation in _printed(),"the same dated text and annotation survive the cut")
	await press("dismiss")

func _turn(n:int)->void:
	game.night(n,game.pack() if n>1 else {})
	if n==6:game.proof("red","红票","票据")
	game.interact("table")
	await _snapshot_page("%02d_front"%n)
	check(not game.has("read"+str(n)),"opening the table does not record a reading")
	check("calendar" not in stage.ui.hits and _buttons("list")==0,"no duplicate date option or numbered list")
	check(("align" in stage.ui.hits)==(n==6) and ("letter" in stage.ui.hits)==(n==7),"story objects follow their availability")
	_actions(["diary","cup","handover","close"])
	if "diary" not in stage.ui.hits:
		game.dismiss()
		return
	var leaf:Rect2=stage.ui.hits.diary
	check(leaf.size.x>stage.ui.w*.32 and leaf.size.y>stage.ui.h*.60,"the physical leaf turns, not a small caption")
	var daily:Array=game.book.get("daily",[])
	if n<daily.size() and daily[n]:check(daily[n] in _printed(),"today's printed line")
	if n==1:
		var edge:Vector2=(leaf.position+leaf.size*Vector2(.20,.21))*stage.ui.u
		button(edge,true)
		await wait_frames(1)
		button(stage.ui.size*.015,false)
		await wait_frames(3)
		check(game.s.page=="table" and not game.has("read1"),"release outside the page cancels the turn")
		button(edge,true)
		await wait_frames(2)
		button(edge,false)
		await wait_frames(3)
	elif n==3 and not touch:
		stage.ui.hover=""
		await key(KEY_E)
	else:await press("diary")
	if n==2:await shot("02_turn")
	await _snapshot_page("%02d_back"%n)
	check(game.s.page=="diary" and game.has("read"+str(n)),"one page turn records only today")
	_actions(["table","close"])
	if game.s.page=="diary":
		check(game.s.body in _printed(),"unaltered diary body")
		var ink:Array=game.book.get("ink",[])
		if n<ink.size() and ink[n]:check(ink[n] in _printed(),"the other handwriting is visible")
	var check_roll:=n==2 and not out.is_empty() and DisplayServer.get_name()!="headless"
	var back:Image=get_viewport().get_texture().get_image() if check_roll else null
	await press("table")
	if check_roll:
		await shot("02_return")
		var turning:Image=get_viewport().get_texture().get_image()
		await wait_frames(20)
		var front:Image=get_viewport().get_texture().get_image()
		check(_distance(leaf,turning,front,.14)<_distance(leaf,turning,back,.14),"return restores the top, by the rings, first")
		check(_distance(leaf,turning,back,.80)<_distance(leaf,turning,front,.80),"the lower edge follows the returning sheet")
	await wait_frames(25)
	check(game.s.page=="table" and "diary" in stage.ui.hits,"one turn back to the same date")
	if n==6 or n==7:
		await press("align" if n==6 else "letter")
		check(("aligned" if n==6 else "letter") in game.s.proof,"paper action applies exactly once")
		await press("table")
		await wait_frames(22)
	if n==1:
		await press("handover")
		check(game.has("handover") and game.s.page=="read","lift glass to see the original")
		await press("table")
		await wait_frames(22)
		await press("cup")
		check(game.exploring(),"tap cup and return to room")
	else:await press("close")

func _distance(leaf:Rect2,x:Image,y:Image,offset:float)->float:
	# Compare broad areas of the actual printed page, independent of typeface,
	# renderer and DPI. A second upward wipe cannot pass as unfolding the leaf.
	var delta:=.0
	for i:int in 36:
		for j:int in 6:
			var uv:=Vector2(.11+i*.021,offset+j*.014)
			var pixel:=Vector2i(get_viewport().get_final_transform()*((leaf.position+leaf.size*uv)*stage.ui.u))
			delta+=absf(x.get_pixelv(pixel).get_luminance()-y.get_pixelv(pixel).get_luminance())
	return delta

func _archives()->void:
	game.night(7)
	game.proof("letter","裁口夹信","夹信")
	game.mark("read2")
	game.mark("read7")
	game.s.veil=true
	game.journal("book")
	await _snapshot_page("08_book")
	check("查房单" not in _printed() and "值夜补记" not in _printed(),"no new instructions when the veil changes")
	await press("journal")
	await _snapshot_page("08_only_opened")
	_actions(["folio:journal:0:2","folio:journal:0:7"])
	for n:int in [1,3,4,5,6]:check("folio:journal:0:"+str(n) not in stage.ui.hits,"the letter cannot unlock unread day "+str(n))
	await press("folio:journal:0:2")
	await _snapshot_page("08_reread")
	check(game.book.diary[2] in _printed(),"previous date remains readable on night seven")
	var ink:Array=game.book.get("ink",[])
	if ink.size()>2 and ink[2]:check(ink[2] in _printed(),"annotations follow the date being reread")
	check(not game.has("read1"),"looking back never changes an unrelated reading flag")
	await press("folio:journal:0:-1")
	await press("book")
	await press("close")
	for n:int in range(1,8):game.mark("read"+str(n))
	game.journal("book")
	await press("journal")
	await _snapshot_page("09_first_six")
	await press("folio:journal:1:-1")
	await _snapshot_page("09_last")
	_actions(["folio:journal:1:7"])
	await press("dismiss")

func _interrupt()->void:
	var daily:Variant=game.book.get("daily")
	var ink:Variant=game.book.get("ink")
	game.book.erase("daily")
	game.book.erase("ink")
	game.night(7)
	game.interact("table")
	check(game.s.page=="table" and not game.s.calendar,"incomplete imprint cannot block opening the calendar")
	await wait_frames(6)
	check("letter" not in stage.ui.hits,"no loose letter when the other pages were never read")
	await press("diary")
	check(game.s.page=="diary" and game.has("read7"),"a page without a print or a second hand still turns")
	stage.command("pause")
	await wait_frames(3)
	check(game.s.paused and "table" not in stage.ui.hits,"paused turn cannot be activated again")
	stage.command("pause")
	await wait_frames(6)
	check(game.book.diary[7] in _printed() and "table" in stage.ui.hits,"resuming restores the same writing")
	game.book.daily=daily
	game.book.ink=ink
	await press("table")
	await press("close")
	await wait_frames(24)
	check(game.exploring() and "diary" not in stage.ui.hits,"a departing roll cannot recreate the paper")
