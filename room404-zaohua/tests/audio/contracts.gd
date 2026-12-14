extends Node
## Exhaustive behaviour and import checks. No claim of audible sound in this suite.
const Belt:=preload("res://scripts/lease/inventory.gd")
const Sleep:=preload("res://scripts/bed_sleep_validator.gd")
const Door:=preload("res://scripts/peephole_dialog.gd")
const Lines:=preload("res://room404/audio/lines.gd")
const Media:=preload("res://scripts/lease/appliances.gd")
const Directions:=preload("res://scripts/threat_director.gd")
const Bank:=preload("res://room404/audio/field_bank.gd")
const Cuts:=preload("res://scripts/ui/lease_cinema.gd")
var checks:=0
var failures:=0
var traces:Array=[]
var phrases:Dictionary={}
var library:=Lines.new()
var s:Dictionary:
	get:return GlobalState.s

func expect(ok:bool,message:String)->void:
	checks+=1
	if not ok:
		failures+=1
		if failures<17:push_error("Lease sound: "+message)

func _log(kind:String,value:Variant)->void:
	if kind in ["program","interview","voice","sfx","hold_audio","cancel_audio"]:
		traces.append([kind,value])

func _keys(kind:String)->Array:
	var out:Array=[]
	for row:Array in traces:
		if row[0]==kind:out.append(row[1])
	return out

func _line(id:String,actor:String,caption:String)->void:
	expect(not id.is_empty(),"Unvoiced "+actor+" "+caption)
	if not id:return
	var data:Array=library.entries.get(id,[])
	expect(data.size()>=2 and data[0]==actor and data[1]==caption,"Cast or caption of "+id)
	phrases[id]=true

func _door(v:Dictionary,words:String)->void:
	var id:=library.reply(v.id,words)
	if v.id==6 and words!="开……门……我进去看看……":
		if words==v.opening:expect(id=="","silent patrol should never knock twice")
		else:expect(id.begins_with("@guard_") and AudioManager.field.groups.has(id.substr(1)),words)
		return
	_line(id,Lines.GUESTS[v.id],words)

func _matrix()->void:
	var total:=0
	for weather:String in ["大风","雨夜","无风无雨"]:
		for parity:int in 2:
			for rule:String in [Sleep.ONLY_ALTAR,Sleep.NONE,""]:
				var state:={"weather":weather,"meter":484+parity,"override_rule":rule,"spoken_rule":""}
				for fake:bool in [false,true]:
					for variant:int in 3:
						for wrong:bool in [false,true]:
							for number:int in range(1,9):
								var wave:={"id":number,"fake":fake,"variant":variant,"misled":wrong}
								var v:=Door.make(state,wave,RuleNotebook.visitors)
								_door(v,v.opening)
								for q:int in 3:
									_line(library.find("tenant",v.questions[q]),"tenant",v.questions[q])
									_door(v,v.replies[q])
								if fake and variant==2:expect(v.replies[1]==v.answers[1],"informed impostor")
								if not fake:
									for text:String in ["那不打扰了。","你有病吧？拿这个东西咒谁呢！","这玩意儿我用不上。你自个儿留着吧。"]:
										_door(v,text)
									var prefaces:={1:"谢啦！刚看了眼楼下的通知，",2:"借到了。楼顶五〇四有啥事喊我，",3:"尾数对了。今晚给你批三路，",5:"楼门口刚贴了张纸，",6:"（粉笔字）"}
									if number in prefaces and (number!=5 or wrong):
										var misled:=wrong and number in [1,5]
										var tip:=Sleep.label(Sleep.opposite(rule) if misled else rule)
										_door(v,prefaces[number]+"睡前"+tip+"。")
								total+=1
	expect(total==1728,"Visitor matrix changed")
	print("VISITOR MATRIX ",total," visits · ",phrases.size()," unique lines before resolutions")

func _resources()->void:
	var voices:=AudioManager.speech.library
	var original:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://room404/rules/dialogue.json"))
	expect(original.size()==22,"preserve 22 legacy recordings")
	expect(voices.files.size()==library.entries.size(),"unexpected voice files")
	for key:String in library.entries:
		var line:Array=library.entries[key]
		var entry:Dictionary=voices.fetch(key)
		expect(not entry.is_empty() and entry.actor==line[0],"import "+key)
		if entry.is_empty():continue
		var sample:AudioStreamWAV=entry.sample
		var samples:Array=Array(entry.levels)
		expect(samples.max()>.35 and samples.min()<.04,"mouth range "+key)
		if line.size()>2:expect(absf(sample.get_length()-float(line[2]))<.001,"duration "+key)
		var limit:=0.
		if key.begins_with("dv_tape"):limit=3.65
		elif key.begins_with("dv_news") or key.begins_with("dv_ad") or key.begins_with("dv_show"):limit=4.
		elif key.begins_with("st_close") or key.begins_with("st_fail"):limit=2.
		if limit:expect(sample.get_length()<limit-.09,"slot overrun "+key)
	expect(voices.cache.size()<=24,"bounded PCM cache")
	for shot:Array in GlobalState.SHOTS:
		var key:String=shot[0] if shot[0] else "st_"+shot[3]
		var wav:AudioStreamWAV=voices.fetch(key).sample
		expect(wav.get_length()<shot[1]-.08,"shot overrun "+key)
	var field:=Bank.new()
	var count:=0
	for key:String in field.groups:
		var seen:Dictionary={}
		var last:AudioStreamWAV
		var spec:Dictionary=field.groups[key]
		for i:int in int(spec.count):
			var wav:=field.pick(key)
			expect(wav!=null and wav.mix_rate==48000 and wav.get_length()>.09,"import "+key)
			if not wav:continue
			expect(not seen.has(wav),"shuffle "+key)
			seen[wav]=true
			last=wav
			expect((wav.loop_mode==AudioStreamWAV.LOOP_FORWARD)==spec.loop,"loop "+key)
			count+=1
		if spec.count>1:expect(field.pick(key)!=last,"immediate repeat "+key)
	expect(field.cached.size()<=Bank.CAPACITY,"bounded Foley cache")
	print("VOICE PCM ",voices.files.size()," · FIELD ",count," · peak load us ",voices.worst_usec)

func _devices()->void:
	GlobalState.new_run()
	for i:int in range(1,9):
		var words:String=Directions.NEWS[i]
		var key:=library.program("tv",words)
		expect(key=="dv_news_%02d"%i and key==library.program("radio",words),"news "+str(i))
	for k:int in Media.CALLS:expect(library.program("phone",Media.CALLS[k])=="dv_call_"+str(k),"caller")
	for i:int in 4:
		expect(library.program("tv",Media.CHIME[i])=="dv_show_"+str(i),"drama")
		expect(library.program("radio",Media.TAPE[i])=="dv_tape_"+str(i),"tape")
	traces.clear()
	for i:int in 613:GlobalState.appliances.tick(1./60.)
	expect(_keys("program").size()==1,"identical background news repeated without a channel change")
	traces.clear()
	GlobalState.interact("tv")
	GlobalState.action("channel_2")
	for i:int in 5:GlobalState.action("channel_2")
	expect(_keys("program").filter(func(v:Array)->bool:return v[1]=="dv_show_0").size()==1,"single slot")
	# Friendship can change a few ticks before a slot boundary. Don't start
	# a 2.4s cameo for only the remaining 20ms of the announcer's slot.
	GlobalState.appliances.tick(3.965)
	GlobalState.befriend("tv")
	traces.clear()
	GlobalState.appliances.tick(.015)
	expect(_keys("program").is_empty() and s.broadcast==Media.CHIME[0],"late friendship held until next slot")
	GlobalState.appliances.tick(.04)
	expect(s.broadcast==Media.CHIME[1],"unchanged drama next speaker")
	GlobalState.appliances.tick(3.90)
	PowerGridManager.toggle("tv")
	PowerGridManager.toggle("tv")
	traces.clear()
	GlobalState.appliances.tick(3.72)
	expect(s.broadcast==Media.CHIME[1] and _keys("program").is_empty(),"powered receiver gets a full slot")
	expect(s.drama>3.71 and s.drama<3.73,"drama reveal timer is independent")
	GlobalState.appliances.tick(.32)
	expect(s.broadcast.begins_with("晓雪") and _keys("program").back()[1]=="dv_xiaoxue","full cameo slot")
	GlobalState.action("back")
	PowerGridManager.toggle("tv")
	expect(_keys("program").back()[1]=="","power off")
	GlobalState.interact("radio")
	GlobalState.action("tune_right")
	PowerGridManager.toggle("light")
	traces.clear()
	for i:int in 879:GlobalState.appliances.tick(1./60.)
	expect(s.tape_heard and _keys("program").size()==3 and "T10" in RuleNotebook.truth_ids,"4 tape lines and T10")
	GlobalState.action("back")
	GlobalState.begin_night(4)
	GlobalState.knock({"id":5,"fake":true,"phone":true})
	traces.clear()
	for i:int in 4:GlobalState.appliances.tick(.25)
	expect(not _keys("program").any(func(v:Array)->bool:return v[0]=="phone"),"late answering")
	GlobalState.interact("phone")
	expect(s.at_phone and s.alibi and _keys("program").back()[1]=="dv_call_5","answered Liu")
	GlobalState.action("hang_up")
	expect(not s.at_phone and _keys("program").back()[1]=="","hang-up")
	expect(not s.get("off_hook",true),"receiver idles on hook after hang-up")
	GlobalState.action("back")
	expect(_keys("sfx").count("hang")==1,"back after explicit hang-up is silent")
	GlobalState.interact("phone")
	traces.clear()
	GlobalState.action("dial_4")
	GlobalState.action("hang_up")
	expect(s.dial=="" and s.get("off_hook",false) and "hang" not in _keys("sfx"),"clear is distinct from hang-up")
	GlobalState.action("back")
	expect(_keys("sfx").count("hang")==1,"one final receiver drop")
	GlobalState.begin_night(4)
	GlobalState.knock({"id":5,"fake":true,"phone":true})
	GlobalState.appliances.tick(12.2)
	GlobalState.interact("phone")
	expect(not s.at_phone and not s.alibi and s.call_text=="嘟……","missed call alibi")
	GlobalState.action("back")

func _holds()->void:
	for pair:Array in [["thermos","packet"],["mop","stain"],["driver","vent"],["hot","window"],["smoke","altar"]]:
		GlobalState.begin_night(4)
		s.stain=true
		s.curtain=true
		GlobalState.take(pair[0])
		traces.clear()
		var duration:float=GlobalState.labor.hold_seconds(pair[1])
		for i:int in 4:GlobalState.labor.charge(pair[1],duration*.1)
		GlobalState.labor.cancel()
		var events:=_keys("hold_audio")
		expect(events.size()==2 and events[0][0]=="start" and events[1][0]=="cancel" and events[0][1]==events[1][1],"hold cancel "+pair[0])
		traces.clear()
		GlobalState.labor.charge(pair[1],duration*.3)
		GlobalState.action("slot_0")
		expect(_keys("hold_audio").size()==2 and s.hold==0.,"change item "+pair[0])
		GlobalState.action("slot_1")
		traces.clear()
		GlobalState.labor.charge(pair[1],duration*.4)
		GlobalState.labor.charge(pair[1],duration*.61)
		events=_keys("hold_audio")
		expect(events.size()==2 and events[1][0]=="finish","hold complete "+pair[0])

func _detail()->void:
	for cut:Dictionary in RuleNotebook.endings:
		var code:=str(cut.id).get_slice("~",0).get_slice("/",0)
		expect(AudioManager.RECEIPT_FX.has(code) and AudioManager.field.groups.has(AudioManager.RECEIPT_FX[code]),"receipt "+code)
	GlobalState.begin_night(1)
	expect(RuleNotebook.options.get("quick",true)==false,"spoken questions are the default")
	RuleNotebook.options.quick=true
	traces.clear()
	GlobalState.guest_line(1,RuleNotebook.visitors[0].opening,RuleNotebook.visitors[0].questions[0])
	var q:=_keys("interview")
	expect(q.size()==1 and not q[0][0] and q[0][1],"short interview keeps the reply")
	RuleNotebook.options.quick=false
	var surfaces:Dictionary={}
	for item:String in Belt.EMPTY:
		GlobalState.begin_night(1)
		GlobalState.take(item)
		traces.clear()
		GlobalState.interact("desk")
		GlobalState.action("store_"+str(s.selected))
		var land:=_keys("sfx").filter(func(key:String)->bool:return key.begins_with("desk_"))
		expect(land.size()==1 and AudioManager.field.groups.has(land[0]),"one desk contact "+item)
		if land:surfaces[item]=land[0]
	expect(surfaces.get("money")!=surfaces.get("driver") and surfaces.get("tape")!=surfaces.get("hot"),"match material to inventory")
	expect(AudioManager.field.groups.has("wet_step"),"wet footprint contact")

func _ready()->void:
	RuleNotebook.save_path=""
	GlobalState.initialize()
	DeviceAdapter.select(false)
	GlobalState.effect.connect(_log)
	_matrix()
	_resources()
	_devices()
	_holds()
	_detail()
	GlobalState.effect.disconnect(_log)
	print("AUDIO CONTRACTS · ",checks," checks · ",failures," failures")
	get_tree().quit(int(failures>0))
