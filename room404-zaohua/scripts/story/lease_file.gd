extends RefCounted
## Separate from room404_meta.json: old and new IDs describe different people and outcomes.
const PATH:="user://room404_carbon_v1.json"
const VERSION:=2
const PREVIOUS_AD_SECONDS:=119.
const Kit:=preload("res://scripts/story/story_kit.gd")
const Book:=preload("res://scripts/story/almanac.gd")
const Door:=preload("res://scripts/story/visitors.gd")
const Inventory:=preload("res://scripts/lease/inventory.gd")
const Supper:=preload("res://scripts/story/supper.gd")
const Favors:=preload("res://scripts/story/favors.gd")
const RETAIN:=["night","f","proof","friends","opened","selected","slots","items","vigilance","echoes","balance","deposit","seal","log"]
const SAVE_ON_EXIT:=["jobs","done","clock","event","event_index","visited","visitor","turn","visit_time","dialogue","reply","alarm","since",
	"ghosts","dirt","stain","wet","wiped","taps","ink_floor","hiding","locked","taped","veil","cover","incense","altar_level",
	"stock","offering","bagged","notice","notice_text","ad_left","hunger_wait","hunger_line","ad_on_air","tv_after","channel","radio","ringing","fines",
	"fifth","moved","anomaly","altar_last","circuits","ready","trash","curtain","spared","confirmed","vent_open","mutter","speaker","caption"]
var path:=PATH
var pending:Dictionary={}
var loaded_backup:=false
var dirty:=false

func _init(filename:String=PATH)->void:
	path=filename

func safe_checkpoint(cp:Dictionary)->bool:
	if cp.is_empty():return true
	if not cp.get("night") is int or cp.night<1 or cp.night>7 or not cp.get("carry") is Dictionary:return false
	# At the start of a night no one has delivered this night's parcel yet.
	return _valid_carry(cp.carry,cp.night-1)

func _valid_carry(src:Dictionary,through_night:int)->bool:
	for k:String in RETAIN:
		if k!="night" and not k in src:return false
	if not src.items is Dictionary or src.items.size()!=Inventory.EMPTY.size():return false
	if not src.slots is Array or src.slots.size()!=4:return false
	if not src.selected is int or src.selected<0 or src.selected>3:return false
	for key:String in Inventory.EMPTY:
		if not src.items.get(key) is int or src.items[key]<0 or src.items[key]>99:return false
	for i:int in [1,2,3]:
		var key:Variant=src.slots[i]
		if not key is String or (key and (not key in Inventory.EMPTY or src.items[key]==0 or src.slots.count(key)>1)):return false
	for k:String in ["friends","opened","echoes","log"]:
		if not src[k] is Array:return false
	if not src.proof is Dictionary or not src.f is Dictionary:return false
	for v:Variant in src.proof.values()+src.log:
		if not v is Array or v.size()!=2 or not v[0] is String or not v[1] is String:return false
	for k:String in ["vigilance","balance","deposit","seal"]:
		if not src[k] is int:return false
	if src.vigilance<0 or src.vigilance>100 or src.seal<0 or src.seal>2:return false
	if not _subset(src.opened,["brick1","brick2","brick3"]):return false
	if not Kit.valid(src):return false
	for word:Variant in src.friends+src.echoes+src.proof.keys()+src.f.keys():
		if not word is String:return false
	for key:String in src.f:
		if not key.begins_with("parcel_") and not key.begins_with("collected_"):continue
		var day:=key.get_slice("_",1)
		if key.count("_")!=1 or day.length()!=1 or not day.is_valid_int() or int(day)<1 or int(day)>through_night:return false
		if not src.f[key] is bool:return false
	return src.balance==240 and src.deposit==90000

func _subset(values:Variant,options:Array)->bool:
	if not values is Array or values.size()>options.size():return false
	for v:Variant in values:
		if v not in options or values.count(v)>1:return false
	return true

func _switches(field:Variant,names:Array)->bool:
	if not field is Dictionary:return false
	for key:String in names:
		if not field.get(key) is bool:return false
	return field.size()==names.size()

func _valid_history(h:Variant)->bool:
	if not h is Dictionary or not h.get("watched") is bool:return false
	if not _subset(h.get("awards"),range(1,21)) or not _subset(h.get("cases"),range(1,7)):return false
	if not h.get("failures") is Array:return false
	for title:Variant in h.failures:
		if not title is String:return false
	return true

# The checksum protects the bytes. A new build may still encounter a valid
# file with a stale job, incompatible flag or visitor from the wrong night.
func _valid_resume(r:Variant,cp:Dictionary,dialogs:Dictionary)->bool:
	if not r is Dictionary:return false
	if r.is_empty():return true
	if cp.is_empty() or not r.get("night") is int or r.night!=cp.night:return false
	if not _valid_carry(r,r.night):return false
	var entry:Dictionary=cp.carry
	if not _subset(entry.opened,r.opened) or entry.f.tool_found and not r.f.tool_found:return false
	var budget:int=entry.f.tool_uses if entry.f.tool_found else Kit.CAPACITY
	if r.f.tool_uses+r.opened.size()-entry.opened.size()>budget:return false
	if r.get("jobs")!=Book.JOBS[r.night] or not _subset(r.get("done"),r.jobs):return false
	if not _switches(r.get("circuits"),["light","altar","tv"]):return false
	if not _switches(r.get("stock"),["thermos","packet","mop"]):return false
	var day:=str(r.night)
	var gift:bool=r.f.get("parcel_"+day,false)
	var collected:bool=r.f.get("collected_"+day,false)
	# Historical collections may predate parcel flags. Only today's transaction
	# can put a parcel on the mat, and the desk counts as owned inventory.
	if collected and not gift:return false
	if r.stock.packet!=(gift and not collected):return false
	if r.stock.packet and (r.items.noodles or r.items.hot):return false
	var extensions:Array=[]
	if r.night==7:
		for i:int in range(401,409):extensions.append(str(i))
	if not _subset(r.get("confirmed"),extensions):return false
	if not r.get("ghosts") is Dictionary or not r.get("visitor") is Dictionary:return false
	for obj:Variant in r.ghosts:
		if obj not in ["bed","tv","mirror"] or r.ghosts[obj] not in ["real","fake"]:return false
	var rows:Array=Book.EVENTS[r.night]
	if not r.get("event_index") is int or r.event_index<0 or r.event_index>rows.size():return false
	if not r.get("event") is String:return false
	if r.event and (r.event_index>=rows.size() or r.event!=rows[r.event_index][0]):return false
	if r.night==2:
		var cleared:bool=r.f.get("fed_tv")==true or r.f.get("ad_watched")==true
		if cleared!=(r.event_index==rows.size()) or r.get("ready")==true and not cleared:return false
		if r.event!="drama" and (r.get("ad_on_air")==true or "tv" in r.ghosts or r.get("ad_left",0.)!=0.):return false
	if r.event=="drama":
		if not r.get("ad_left") is float or not is_finite(r.ad_left) or r.ad_left<0. or r.ad_left>Supper.LIMIT:return false
		if r.get("ad_on_air")!=true or r.ghosts.get("tv")!="real" or not r.circuits.tv or r.get("channel")!=2:return false
		if r.get("ready")!=false:return false
		if "hunger_line" in r and (not r.hunger_line is int or r.hunger_line not in range(Supper.HUNGER.size())):return false
		if "hunger_wait" in r and (not r.hunger_wait is float or not is_finite(r.hunger_wait) or r.hunger_wait<0.):return false
	if r.event in ["","drama","sun"]:return r.visitor.is_empty()
	if not r.visitor.get("name") is String or not r.visitor.get("id") is int or not r.visitor.get("fake") is bool:return false
	# Files from before the bell stored 0.0 while no one had looked through the lens.
	var left:Variant=r.get("visit_time",0.)
	if not left is float or not is_finite(left) or left<0. or left>Door.ANSWER_SECONDS:return false
	return r.visitor==Door.identity(dialogs,r.event) and r.get("turn")==0 and r.get("visited")==false

func _read(file:String,dialogs:Dictionary)->Dictionary:
	if not FileAccess.file_exists(file):return {}
	var f:=FileAccess.open(file,FileAccess.READ)
	if not f or f.get_length()>4000000:return {}
	var doc:Variant=JSON.parse_string(f.get_as_text())
	f.close()
	if not doc is Dictionary or not doc.get("data") is String or doc.get("sha")!=doc.data.sha256_text():return {}
	# Store real integers and string keys without JSON's number conversion. No Objects allowed.
	var payload:Variant=bytes_to_var(Marshalls.base64_to_raw(doc.data))
	if not payload is Dictionary or not payload.get("version") is int or payload.version not in [1,VERSION]:return {}
	if not payload.get("checkpoint") is Dictionary or not payload.get("resume") is Dictionary:return {}
	if payload.version==1:
		# Upgrade the two snapshots independently. A retry rolls back the entire night.
		if not payload.checkpoint.is_empty() and not Kit.restore(payload.checkpoint.get("carry")):return {}
		var room:Dictionary=payload.resume
		if not room.is_empty():
			if not Kit.restore(room) or not room.get("night") is int or not room.get("items") is Dictionary:return {}
			if not room.get("stock") is Dictionary or not room.stock.get("packet") is bool:return {}
			# V1 tracked a shelf bit even after the meal moved to the desk.
			# Normalize it before applying the same consistency checks as V2.
			var day:=str(room.night)
			if is_same(room.f.get("collected_"+day),true):
				# A recorded pickup is a completed transaction, never another gift.
				room.f["parcel_"+day]=true
				room.stock.packet=false
			elif room.items.get("noodles") or room.items.get("hot"):room.stock.packet=false
			elif room.stock.packet:room.f["parcel_"+day]=true
	# Both V1 and V2 may contain an interruption from the longer broadcast.
	# Only migrate valid old times on disk. Live snapshots use today's limit.
	var resume_data:Dictionary=payload.resume
	var left:Variant=resume_data.get("ad_left")
	if resume_data.get("event")=="drama" and left is float and left>Supper.LIMIT and left<=PREVIOUS_AD_SECONDS:
		resume_data.ad_left=Supper.LIMIT
	if not safe_checkpoint(payload.checkpoint):return {}
	if not _valid_history(payload.get("history")):return {}
	if not _valid_resume(payload.get("resume"),payload.checkpoint,dialogs):return {}
	if payload.version==1:
		if not payload.checkpoint.is_empty():_repair_receipt(payload.checkpoint.carry)
		if not payload.resume.is_empty():_repair_receipt(payload.resume)
	return payload

func _repair_receipt(state:Dictionary)->void:
	# V1 used the same note for a cigarette and a loan. An old shelf bit
	# proves neither a delivery by this guest nor a new loan.
	if not is_same(state.f.get("cigarette"),true) or state.f.get("loan",false) or not state.proof.has("loan"):return
	state.proof.erase("loan")
	if not state.proof.has("cigarette"):state.proof["cigarette"]=Favors.cigarette_receipt(false)

func load_into(game)->bool:
	for file:String in [path,path+".bak"]:
		var payload:=_read(file,game.dialogs)
		if payload.is_empty():continue
		game.history=payload.history
		game.checkpoint=payload.checkpoint
		pending=payload.resume
		loaded_backup=file!=path
		return true
	return false

func snapshot(game)->void:
	var s:Dictionary=game.s
	if s.mode!="room" or s.delay>0. or (s.visitor and s.visited):return
	var recent:Dictionary={}
	for k:String in RETAIN+SAVE_ON_EXIT:
		if s.has(k):recent[k]=s[k]
	pending=recent.duplicate(true)
	dirty=true

func resume(game)->void:
	game.retry()
	if pending.is_empty() or not _valid_resume(pending,game.checkpoint,game.dialogs):return
	var s:Dictionary=game.s
	for k:String in RETAIN+SAVE_ON_EXIT:
		if k in pending and (k not in s or typeof(pending[k])==typeof(s[k])):
			var val:Variant=pending[k]
			s[k]=val.duplicate(true) if val is Array or val is Dictionary else val
	if s.visitor and not s.visited and s.visit_time==0.:s.visit_time=Door.ANSWER_SECONDS
	s.broken=s.opened.duplicate()
	s.report=game.has("report")
	s.tape_heard=game.has("tape")
	s.hiding=false
	# The spatial voice stopped on exit. Preserve the interval before her
	# next request, without replaying an orphaned subtitle from this or an older lease.
	if s.night==2 and s.speaker in ["林晓雪","电视二台"]:
		s.caption=""
		s.mutter=0.
	Supper.provisions(s)
	if s.event=="drama":
		# A pre-update save could be waiting with zero seconds left.
		if s.ad_left<=0.:
			Supper.fail(game,false)
			game.sync()
			return
	s.toast_left=0.
	game.sync()

func save(game)->bool:
	if not safe_checkpoint(game.checkpoint) or not _valid_history(game.history):return false
	if not _valid_resume(pending,game.checkpoint,game.dialogs):return false
	var root_path:=ProjectSettings.globalize_path(path)
	var tmp:=root_path+".next"
	var encoded:=Marshalls.raw_to_base64(var_to_bytes({"version":VERSION,"history":game.history,"checkpoint":game.checkpoint,"resume":pending}))
	var f:=FileAccess.open(tmp,FileAccess.WRITE)
	if not f:return false
	f.store_string(JSON.stringify({"data":encoded,"sha":encoded.sha256_text()}))
	f.flush()
	var ok:=f.get_error()==OK
	f.close()
	if not ok or _read(tmp,game.dialogs).is_empty():return false
	if not loaded_backup and FileAccess.file_exists(path) and not _read(path,game.dialogs).is_empty():
		if DirAccess.copy_absolute(root_path,root_path+".bak")!=OK:return false
	if DirAccess.rename_absolute(tmp,root_path)!=OK:return false
	dirty=false
	loaded_backup=false
	return true
