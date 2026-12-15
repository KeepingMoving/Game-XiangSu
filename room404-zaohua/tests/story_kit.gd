extends Node
## Exercise the story and the original lease with the same three ordinary slots.
const Game:=preload("res://scripts/story/session.gd")
const Kit:=preload("res://scripts/story/story_kit.gd")
const Bag:=preload("res://scripts/lease/inventory.gd")
const File:=preload("res://scripts/story/lease_file.gd")
var checks:=0
var failures:=0

func check(value:bool,why:String)->void:
	checks+=1
	if not value:
		failures+=1
		push_error(why)

func _ready()->void:
	GlobalState.initialize()
	_preparation()
	_empty_belt()
	_first_save()
	_cabinet()
	_storage_contract()
	_old_lease()
	_old_supper()
	_old_receipts()
	_parcel_integrity()
	_round_trip()
	_finite_supply()
	print("STORY KIT ",checks," failures=",failures)
	get_tree().quit(1 if failures else 0)

func _preparation()->void:
	var s:Dictionary={"slots":Bag.START.duplicate(),"f":{},"opened":[],"selected":0,"hand":"tool"}
	check(not Kit.available(s) and not Kit.discover(s),"menu template is not an active lease")
	Kit.prepare(s,{})
	check(s.hand=="" and s.slots[0]=="","no stale hand before the room respawns")
	var old:Dictionary={"slots":["tool","mop","",""],"f":{"loan":true},"opened":["brick1"],"selected":1}
	s.merge(old.duplicate(true),true)
	Kit.prepare(s,old)
	check(s.hand=="mop" and s.f.tool_found and s.f.tool_uses==3 and s.f.loan,"old in-memory carry keeps its selected item and history")
	check(not old.f.has("tool_found"),"preparing a lease leaves its source untouched")

func _empty_belt()->void:
	var g:=Game.new(GlobalState.s)
	g.start(false)
	check(g.s.hand=="" and g.s.slots==["","","",""],"new tenant starts empty-handed")
	check(g.s.f.get("tool_found")==false and g.s.f.get("tool_uses")==0,"no uses before discovery")
	check(GlobalState.s.slots==["tool","","",""],"old lease still owns its first slot")
	# Even before the cabinet is opened, the other slots must fill before any swap.
	var s:Dictionary={"items":Bag.EMPTY.duplicate(),"slots":["","","",""],"selected":0}
	for name:String in ["driver","tape","mop"]:
		check(Bag.take(s,name)=="","free slot available for "+name)
	check(s.slots==["","driver","tape","mop"] and Bag.stowed(s).is_empty(),"reserved blank is not free space")
	Bag.select(s,2)
	check(Bag.take(s,"incense")=="tape" and Bag.stowed(s)==["tape"],"swap sends selected item to desk")
	check(Bag.put_away(s,2) and Bag.take(s,"tape",0)=="" and s.items.tape==1,"retrieve original without a duplicate")
	check(s.slots==["","driver","tape","mop"] and not Bag.put_away(s,0),"slot zero stays reserved")
	g.take("driver")
	g.take("tape")
	g.take("noodles")
	g.take("thermos")
	check(g.s.slots[0]=="" and Bag.has(g.s,"thermos") and Bag.has(g.s,"noodles"),"full hands keep the brewing pair together")

func _first_save()->void:
	var path:="user://kit-first-%s.json"%Time.get_ticks_usec()
	var g:=Game.new(GlobalState.s)
	g.start(false)
	var ledger:=File.new(path)
	ledger.snapshot(g)
	check(ledger.save(g),"save before opening the cabinet")
	var loaded:=Game.new(GlobalState.s)
	check(ledger.load_into(loaded),"load before discovery")
	ledger.resume(loaded)
	check(loaded.s.hand=="" and not Kit.available(loaded.s) and not loaded.s.stock.packet,"no tool or meal appeared while loading")
	if Kit.discover(loaded.s):
		Kit.spend(loaded.s)
		ledger.snapshot(loaded)
		check(ledger.save(loaded) and ledger.load_into(g),"first discovery can be saved mid-night")
		ledger.resume(g)
		check(g.s.hand=="tool" and g.s.f.tool_uses==3 and not Kit.discover(g.s),"resume the first discovery without reissuing")
		g.retry()
		check(g.s.hand=="" and not g.s.f.tool_found,"rolling the entire first night back also undoes discovery")
	else:check(false,"first pickup after loading")
	_cleanup(path)

func _finite_supply()->void:
	var g:=Game.new(GlobalState.s)
	g.start(false)
	check(not Kit.available(g.s) and not Kit.spend(g.s),"empty slot cannot be spent")
	g.take("tape")
	check(Kit.discover(g.s) and g.s.selected==0 and g.s.hand=="tool","cabinet selects its first discovery")
	check(g.s.f.tool_uses==4 and g.s.slots==["tool","tape","",""],"four uses without displacing another item")
	g.select(1)
	check(Kit.available(g.s) and g.s.hand=="tape","carried tool is still available for a contract")
	check(not Kit.discover(g.s) and g.s.selected==1,"cannot pick up the tool twice or steal focus")
	g.select(0)
	check(Kit.spend(g.s) and g.s.f.tool_uses==3,"one use for one accepted action")
	g.night(g.s.night+1,g.next_carry())
	check(Kit.available(g.s) and g.s.f.tool_uses==3 and not Kit.discover(g.s),"next night keeps the actual balance")
	Kit.spend(g.s)
	g.retry()
	check(g.s.f.tool_uses==3,"retry restores night-entry balance, not four")
	for remaining:int in [2,1,0]:
		check(Kit.spend(g.s) and g.s.f.tool_uses==remaining,"spend to "+str(remaining))
	g.night(g.s.night+1,g.next_carry())
	check(g.s.slots[0]=="tool" and not Bag.put_away(g.s,0),"exhausted tool stays on the belt")
	check(not Kit.available(g.s) and not Kit.spend(g.s) and not Kit.discover(g.s) and g.s.f.tool_uses==0,"nothing replenishes an exhausted tool")
	g.start(false)
	g.night(g.s.night+1,g.next_carry())
	check(g.s.slots[0]=="" and not Kit.available(g.s) and Kit.discover(g.s),"late first discovery works in a new lease")

func _cabinet()->void:
	var g:=Game.new(GlobalState.s)
	g.night(4)
	var effects:Array=[]
	g.sound.connect(func(id:String,_anchor:String)->void:effects.append(id))
	g.interact("cabinet")
	check(g.option("take_tool")>=0 and not Kit.available(g.s),"looking inside does not grant the tool")
	g.choose("close")
	g.choose("take_tool")
	check(not Kit.available(g.s),"the pickup needs an open cabinet")
	g.interact("cabinet")
	g.choose("take_tool")
	check(g.s.hand=="tool" and g.s.f.tool_uses==4,"select the cabinet item through the normal action")
	g.interact("cabinet")
	check(g.option("take_tool")==-1,"the cabinet has no second copy")
	g.choose("close")
	g.use("brick1",1.)
	g.interact("breaker")
	g.choose("power_light")
	g.choose("close")
	g.select(1)
	g.interact("brick1")
	g.select(0)
	g.use("",1.)
	g.use("brick2",1.)
	check(g.s.opened.is_empty() and g.s.f.tool_uses==4 and "brick_chip" not in effects,"light, empty hand, miss and absent brick cost nothing")
	g.use("brick1",1.)
	g.choose("close")
	g.interact("brick1")
	g.use("brick1",1.)
	check(g.s.opened==["brick1"] and "slip" in g.s.proof and g.s.f.tool_uses==3,"one accepted brick has one cost and one piece of evidence")
	check(effects.count("brick_chip")==1,"a duplicate action gives no second impact")

func _storage_contract()->void:
	var g:=Game.new(GlobalState.s)
	g.start(false)
	var ledger:=File.new()
	var cp:=g.checkpoint.duplicate(true)
	cp.carry.slots[0]=""
	cp.carry.f["tool_found"]=false
	cp.carry.f["tool_uses"]=0
	check(ledger.safe_checkpoint(cp),"empty first slot is a valid story checkpoint")
	cp.carry.f.tool_uses=2
	check(not ledger.safe_checkpoint(cp),"no charge without discovery")
	cp.carry.f.tool_uses=0
	cp.carry.slots[0]="tool"
	check(not ledger.safe_checkpoint(cp),"undiscovered tool cannot occupy the first slot")
	cp.carry.f.tool_found=true
	cp.carry.f.tool_uses=4
	check(ledger.safe_checkpoint(cp),"a newly found tool can be saved")
	for slot:Variant in [null,&"tool","driver",1]:
		cp.carry.slots[0]=slot
		check(not ledger.safe_checkpoint(cp),"invalid first slot type or item "+str(slot))
	cp.carry.slots[0]="tool"
	for value:Variant in [-1,5,2.5,"2",true,null]:
		cp.carry.f.tool_uses=value
		check(not ledger.safe_checkpoint(cp),"invalid remaining uses "+str(value))
	cp.carry.f.tool_uses=4
	cp.carry.opened=["brick1"]
	check(not ledger.safe_checkpoint(cp),"opened brick rules out full capacity")
	cp.carry.f.tool_uses=3
	check(ledger.safe_checkpoint(cp),"three uses after one brick")
	cp.carry.f.tool_found=1
	check(not ledger.safe_checkpoint(cp),"discovery must be a boolean")
	cp.carry.f.tool_found=true
	cp.carry.items["tool"]=1
	check(not ledger.safe_checkpoint(cp),"a second tool cannot appear on the desk")
	cp.carry.items.erase("tool")
	cp.carry.f.erase("tool_found")
	check(not ledger.safe_checkpoint(cp),"partial tool flags are not a legacy save")

func _write(path:String,payload:Dictionary)->void:
	var encoded:=Marshalls.raw_to_base64(var_to_bytes(payload))
	var file:=FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify({"data":encoded,"sha":encoded.sha256_text()}))
	file.close()

func _cleanup(path:String)->void:
	for suffix:String in ["",".bak",".next"]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))

func _old_lease()->void:
	var path:="user://kit-old-%s.json"%Time.get_ticks_usec()
	var g:=Game.new(GlobalState.s)
	g.night(5)
	var ledger:=File.new(path)
	ledger.snapshot(g)
	var cp:=g.checkpoint.duplicate(true)
	var room:=ledger.pending.duplicate(true)
	for state:Dictionary in [cp.carry,room]:
		state.f.erase("tool_found")
		state.f.erase("tool_uses")
		state.slots[0]="tool"
		state.opened=["brick1"]
		state.proof["slip"]=["旧信","给零四"]
	room.opened.append("brick2")
	room.stock.packet=true
	Bag.take(room,"driver")
	_write(path,{"version":1,"checkpoint":cp,"resume":room,"history":g.history})
	check(ledger.load_into(g) and not ledger.loaded_backup,"open the previous story format")
	ledger.resume(g)
	check(g.s.f.get("tool_found")==true and g.s.f.get("tool_uses")==2,"charge the two known old bricks")
	check(g.s.hand=="driver" and g.s.proof.get("slip")==["旧信","给零四"],"keep evidence and selected ordinary item")
	check(g.s.stock.packet and g.has("parcel_5") and not g.has("collected_5"),"old unclaimed packet remains available outside an ad")
	ledger.snapshot(g)
	check(ledger.save(g),"upgrade on normal save")
	g.retry()
	check(g.s.f.get("tool_uses")==3 and g.s.opened==["brick1"],"retry restores the older night boundary")
	_write(path,{})
	check(ledger.load_into(g) and ledger.loaded_backup,"old backup remains recoverable")
	ledger.resume(g)
	check(g.s.f.get("tool_uses")==2 and g.s.hand=="driver","old backup does not refill the tool")
	_cleanup(path)

func _old_supper()->void:
	var path:="user://kit-supper-%s.json"%Time.get_ticks_usec()
	var g:=Game.new(GlobalState.s)
	g.night(2)
	g.s.event_index=1
	g.s.event="drama"
	g.Supper.start(g)
	g.s.ad_left=31.5
	var ledger:=File.new(path)
	ledger.snapshot(g)
	var cp:=g.checkpoint.duplicate(true)
	var base:=ledger.pending.duplicate(true)
	# A V2 save from before the 30-second change can still be mid-ad.
	for seconds:float in [119.,30.,8.25,0.,119.001,-.01,INF,NAN]:
		var room:=base.duplicate(true)
		room.ad_left=seconds
		_write(path,{"version":2,"checkpoint":cp,"resume":room,"history":g.history})
		var loaded:=Game.new(GlobalState.s)
		if not is_finite(seconds) or seconds<0. or seconds>119.:
			check(not ledger.load_into(loaded),"reject impossible old deadline "+str(seconds))
			continue
		check(ledger.load_into(loaded),"read active V2 ad "+str(seconds))
		ledger.resume(loaded)
		if seconds==0.:
			check(loaded.s.mode=="breach","an expired V2 ad still kills on load")
		else:
			check(loaded.s.event=="drama" and loaded.s.ad_left==minf(seconds,30.),"never add time to a V2 ad "+str(seconds))
	for state:Dictionary in [cp.carry,base]:
		state.f.erase("tool_found")
		state.f.erase("tool_uses")
		state.slots[0]="tool"
	# A stale old shelf bit must never duplicate a bowl or a packet on the desk.
	for row:Array in [[true,"",true],[false,"",false],[true,"noodles",false],[true,"hot",false]]:
		var room:=base.duplicate(true)
		room.stock.packet=row[0]
		if row[1]:Bag.take(room,row[1])
		if row[1]=="noodles":Bag.put_away(room,room.selected)
		_write(path,{"version":1,"checkpoint":cp,"resume":room,"history":g.history})
		var loaded:=Game.new(GlobalState.s)
		check(ledger.load_into(loaded) and not ledger.loaded_backup,"old running ad is readable "+str(row))
		ledger.resume(loaded)
		check(loaded.s.event=="drama" and loaded.s.ad_left==30.,"cap the V1 timer at the new deadline "+str(row))
		check(loaded.s.stock.packet==row[2] and loaded.has("parcel_2")==row[2],"one old supply at most "+str(row))
		check(loaded.s.items==room.items and loaded.s.slots==room.slots,"retain the original bowl or desk item "+str(row))
		if row[2]:
			loaded.take("noodles")
			ledger.snapshot(loaded)
			check(ledger.save(loaded) and ledger.load_into(g),"upgrade after collecting the old packet")
			ledger.resume(g)
			check(not g.s.stock.packet and g.has("collected_2") and g.s.items.noodles==1,"an upgraded ad cannot replenish the parcel")
	base.f["collected_2"]=true
	base.stock.packet=false
	_write(path,{"version":1,"checkpoint":cp,"resume":base,"history":g.history})
	check(ledger.load_into(g) and not ledger.loaded_backup,"keep a V1 collection recorded before gift markers")
	ledger.resume(g)
	check(g.has("collected_2") and not g.s.stock.packet and not g.s.items.noodles,"no replacement for a consumed V1 meal")
	ledger.snapshot(g)
	check(ledger.save(g) and ledger.load_into(g) and not ledger.loaded_backup,"a legacy collection is a valid upgraded save")
	_cleanup(path)

func _round_trip()->void:
	var path:="user://kit-current-%s.json"%Time.get_ticks_usec()
	var g:=Game.new(GlobalState.s)
	g.night(5)
	var ledger:=File.new(path)
	var cp:Dictionary=g.checkpoint.carry
	for state:Dictionary in [cp,g.s]:
		state.f["tool_found"]=true
		state.f["tool_uses"]=2
		state.slots[0]="tool"
		state.opened=["brick1"]
	g.s.opened.append("brick2")
	g.s.f.tool_uses=1
	g.s.trash="parcel"
	g.s.f["parcel_5"]=true
	g.Supper.provisions(g.s)
	ledger.snapshot(g)
	check(ledger.save(g),"save a partially used tool")
	g.s.f.tool_uses=0
	ledger.snapshot(g)
	check(ledger.save(g),"save an exhausted tool")
	var loaded:=Game.new(GlobalState.s)
	check(ledger.load_into(loaded),"read exhausted tool")
	ledger.resume(loaded)
	check(loaded.s.hand=="tool" and loaded.s.f.get("tool_uses")==0,"zero remains visible")
	check(loaded.s.trash=="parcel" and loaded.has("parcel_5") and loaded.s.stock.packet,"preserve the outstanding gift and its flag")
	var actual:=ledger.pending.duplicate(true)
	ledger.pending.opened=["brick2"]
	check(not ledger.save(loaded),"cannot drop an earlier brick and keep the remaining progress")
	ledger.pending=actual
	for count:Variant in [-1,2,3,5,1.5,"1"]:
		ledger.pending.f.tool_uses=count
		check(not ledger.save(loaded),"reject inconsistent resume uses "+str(count))
	if FileAccess.file_exists(path):
		var doc:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
		var data:Dictionary=bytes_to_var(Marshalls.base64_to_raw(doc.data))
		check(data.version==2,"current saves distinguish lost fields from a legacy file")
		for state:Dictionary in [data.checkpoint.carry,data.resume]:
			state.f.erase("tool_uses")
			state.f.erase("tool_found")
		_write(path,data)
		check(ledger.load_into(loaded) and ledger.loaded_backup,"a rechecked but incomplete current save falls back")
		ledger.resume(loaded)
		check(loaded.s.f.get("tool_uses")==1 and loaded.s.opened==["brick1","brick2"],"backup restores its own matching progress")
	_cleanup(path)

func _parcel_integrity()->void:
	var path:="user://kit-gift-%s.json"%Time.get_ticks_usec()
	var g:=Game.new(GlobalState.s)
	g.night(2)
	var ledger:=File.new(path)
	ledger.snapshot(g)
	check(ledger.save(g) and ledger.save(g),"two ordinary saves before the second-night visit")
	var valid:Dictionary=ledger.pending.duplicate(true)
	var doc:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
	var data:Dictionary=bytes_to_var(Marshalls.base64_to_raw(doc.data))
	data.resume.f["parcel_2"]=true
	_write(path,data)
	var loaded:=Game.new(GlobalState.s)
	check(ledger.load_into(loaded) and ledger.loaded_backup,"a rehashed gift flag without a parcel falls back")
	ledger.resume(loaded)
	check(not loaded.s.stock.packet and not loaded.has("parcel_2"),"loading cannot invent an unearned parcel")
	var entry:=g.checkpoint.duplicate(true)
	entry.carry.f["parcel_2"]=true
	check(not ledger.safe_checkpoint(entry),"a retry cannot invent a gift before the first visit of the night")
	ledger.pending=valid.duplicate(true)
	ledger.pending.f["parcel_3"]=true
	check(not ledger.save(g),"cannot pre-authorize tomorrow's parcel")
	for field:String in ["parcel_2","collected_2"]:
		for value:Variant in [1,"yes",null]:
			var cp:=g.checkpoint.duplicate(true)
			cp.carry.f[field]=value
			check(not ledger.safe_checkpoint(cp),"reject malformed checkpoint flag "+field+"="+str(value))
			ledger.pending=valid.duplicate(true)
			ledger.pending.f[field]=value
			check(not ledger.save(g),"reject malformed live flag "+field+"="+str(value))
	ledger.pending=valid.duplicate(true)
	ledger.pending.stock.packet=true
	check(not ledger.save(g),"a parcel on the mat requires a matching gift")
	ledger.pending=valid.duplicate(true)
	ledger.pending.f["collected_2"]=true
	check(not ledger.save(g),"a collection requires a gift on the same night")
	check(preload("res://tests/story_parcel.gd").earn(g),"an actual neighbour can still give the parcel")
	ledger.snapshot(g)
	check(ledger.save(g),"uncollected earned parcel is valid")
	var gift:Dictionary=ledger.pending.duplicate(true)
	for item:String in ["noodles","hot"]:
		ledger.pending=gift.duplicate(true)
		Bag.take(ledger.pending,item)
		Bag.put_away(ledger.pending,ledger.pending.selected)
		check(not ledger.save(g),"no duplicate on the mat when the desk holds "+item)
		ledger.pending.stock.packet=false
		check(not ledger.save(g),"cannot hide a conflicting unclaimed gift alongside "+item)
	g.interact("packet")
	ledger.snapshot(g)
	check(ledger.save(g),"a real pickup moves the meal off the mat")
	ledger.pending.stock.packet=true
	check(not ledger.save(g),"collected packet cannot reappear")
	g.night(g.s.night+1,g.next_carry())
	ledger.snapshot(g)
	check(ledger.save(g) and ledger.load_into(loaded),"a previous night's parcel can travel in inventory")
	ledger.resume(loaded)
	check(loaded.s.items.noodles==1 and not loaded.s.stock.packet,"the same packet survives exactly once")
	_cleanup(path)

func _old_receipts()->void:
	var path:="user://kit-receipt-%s.json"%Time.get_ticks_usec()
	var g:=Game.new(GlobalState.s)
	g.night(6)
	var ledger:=File.new(path)
	ledger.snapshot(g)
	for source:String in ["cigarette","reported","loan","no_receipt","old_collection"]:
		var cp:=g.checkpoint.duplicate(true)
		var room:=ledger.pending.duplicate(true)
		for state:Dictionary in [cp.carry,room]:
			state.f.erase("tool_found")
			state.f.erase("tool_uses")
			state.slots[0]="tool"
			Bag.take(state,"money")
			state.f["cigarette"]=true
			state.friends=["elder"]
			state.proof={"aligned":["错行红票","原件"],"blue407":["蓝章","原件"]}
			if source!="no_receipt":state.proof["loan"]=["五〇四借条","明早归还"]
			if source=="loan":state.f["loan"]=true
			if source=="reported":
				state.f["report"]=true
				state.proof["report"]=["热线回执","已受理"]
			if source=="old_collection":state.f["collected_2"]=true
		_write(path,{"version":1,"checkpoint":cp,"resume":room,"history":g.history})
		var reader:=File.new(path)
		var loaded:=Game.new(GlobalState.s)
		if not reader.load_into(loaded):
			check(false,"legacy receipt is readable "+source)
			continue
		for stage:String in ["resume","retry"]:
			if stage=="resume":reader.resume(loaded)
			else:loaded.retry()
			var proof:Dictionary=loaded.s.proof
			var label:=stage+" "+source
			check("陈福来" in loaded.Court.witnesses(loaded),"keep the original witness "+label)
			check(loaded.Media.ready(loaded)==(source=="loan") and loaded.Court.can_take(loaded)==(source=="loan"),"only a real loan supports a new claim "+label)
			if source in ["loan","no_receipt"]:
				check(not "cigarette" in proof and ("loan" in proof)==(source=="loan"),"no invented receipt "+label)
			else:
				check(not "loan" in proof and "cigarette" in proof and "烟" in proof.cigarette[0] and "面" not in proof.cigarette[1],"replace only the mistaken note "+label)
			if source=="reported":check(loaded.Court.result(loaded)==3 and "report" in proof,"keep an already accepted report "+label)
			if source=="old_collection":check(loaded.has("collected_2") and not loaded.s.stock.packet,"preserve a past collection without a new gift "+label)
	_cleanup(path)
