extends RefCounted
## The same text and durations drive subtitles, decision windows and playback.
## A cue can span several actors. Action captions have no entries in this index.
const Mix:=preload("res://room404/audio/spatial_mix.gd")
const SOURCE:="res://data/story_cast.json"
const DIR:="res://room404/audio/carbon/"
const ROUTES:={"door":Mix.BEHIND,"phone":Mix.PHONE,"tv":Mix.TV,"radio":Mix.RADIO,"tape":Mix.TAPE,
	"announcer":Mix.RADIO}
const ACTORS:={"wang":"aunt","zhang":"rider"}
const PHONE:=["cc_office","cc_anszhang01","cc_ansdouble00","cc_ansdouble02","cc_breakfast","cc_norepair"]
const PHONE_LATENCY:=.21
const GAP:=.085
var lines:Dictionary
var voices:Dictionary
var lead_keys:Array=[]
var lead_text:=""
var aside_keys:Array=[]
var aside_text:=""

func _init()->void:
	var file:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(SOURCE))
	lines=file.lines
	voices=file.voices

func install(cache:RefCounted)->void:
	for key:String in voices:
		cache.files[key]=[voices[key][0],DIR+voices[key][0]+"-"+key+".wav"]

func uninstall(cache:RefCounted)->void:
	for key:String in voices:
		cache.files.erase(key)
		cache.cache.erase(key)

func lookup(who:String,words:String)->Array:
	var actor:String=ACTORS.get(who,who)
	return lines.get(actor,{}).get(words,[])

func duration(who:String,words:String)->float:
	return length_of(lookup(who,words))

func length_of(ids:Array)->float:
	var total:=0.
	for key:String in ids:
		if total>0.:total+=GAP
		total+=float(voices[key][1])
	return total

func route(key:String,scope:String)->String:
	if key in PHONE:return Mix.PHONE
	if key=="cc_announce":return Mix.RADIO
	if key=="cc_what":return Mix.VOICE
	if scope=="door" and voices[key][0]=="tenant" and key not in ["cc_echo","cc_lostanswer"]:return Mix.VOICE
	return ROUTES.get(scope,Mix.VOICE)

func deliver(audio:Node,role:String,words:String,scope:String,prefix:String="")->void:
	lead_text=prefix
	lead_keys=lookup("tenant",prefix) if prefix else []
	# A spoken line may precede an action even without a spoken response.
	# Assign the on-screen text to the live sample, not to the action timer.
	var answer:=lookup(role,words)
	aside_keys=answer if scope=="aside" and role=="landlady" else []
	aside_text=words if aside_keys else ""
	var ids:=lead_keys+answer
	if scope=="aside" and role=="tenant":
		lead_text=words
		lead_keys=answer
	if not audio.speakers:return
	# Replacing a conversation also cancels any word waiting behind the current sample.
	audio.speakers.clear()
	if ids.is_empty():
		audio.speech.end("",scope=="stop")
		return
	if scope in ["tv","radio","tape"]:
		audio.speech.end()
		audio.speakers.tune_series("tv" if scope=="tv" else "radio",ids,ROUTES[scope],.08)
		return
	var cues:Array=[]
	for key:String in ids:cues.append([key,route(key,scope)])
	if scope=="phone":audio.cancel_cues("ring")
	audio.speech.sequence("carbon",cues,96,PHONE_LATENCY if scope=="phone" else .0)
