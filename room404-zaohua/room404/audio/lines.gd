extends RefCounted
## Line IDs are selected from the final authored text, never from an impostor flag.
const GUESTS:=["","rider","elder","meter","aunt","liu","guard","repair","former"]
const NAMES:={"我":"tenant","王大妈":"landlady","周明":"mirror","老周":"mirror",
	"404 室友群":"group","街道办":"committee","物业":"committee"}
const DEVICES:={"tv":["committee","station","dramam","dramaf","landlady","tv"],
	"radio":["committee","bed"],"phone":["landlady","rider","elder","meter","aunt","liu","repair","hotline","operator"]}
const SUPPORT:={"老弟，算盘在她左手！":"st_left","小刘：阿姨！先帮我看看这段报错！":"st_liu",
	"卡顿姐：老太太，看广告吧你！":"st_tv","王姨：再来几个饺子？押金 +100":"st_dumpling",
	"吃我一记盘了三十年的老核桃！":"st_nut","好哇！敢砸老娘的商业电表！全楼都别想安生！":"st_power"}
const GLYPHS:={"（他慢慢擦掉板上的五，重新写了个四。）":"@guard_erase",
	"（他点点头，用指甲在铁门上划出个五。）":"@guard_scratch","（灭火器磕在楼梯扶手上，响了一声。）":"@guard_rail",
	"（楼道灯滋滋作响，门上渗出细密的水珠。）":"@guard_lamp",
	"（三声敲门。门外的人一言不发。）":"","（对方无声地摘下了帽子。）":"@guard_board"}
var entries:Dictionary={}
var _by_actor:Dictionary={}
var _by_text:Dictionary={}

func _init()->void:
	entries=JSON.parse_string(FileAccess.get_file_as_string("res://data/recordings.json"))
	var originals:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://room404/rules/dialogue.json"))
	entries.merge(originals)
	for key:String in entries:
		var line:Array=entries[key]
		var actor:String=line[0]
		var words:String=line[1]
		if not _by_actor.has(actor):_by_actor[actor]={}
		if _by_actor[actor].has(words):push_error("Duplicate voice cue "+key)
		_by_actor[actor][words]=key
		if not _by_text.has(words):_by_text[words]=[]
		_by_text[words].append(key)

func duration(id:String)->float:
	var line:Array=entries.get(id,[])
	return float(line[2]) if line.size()>2 else 0.

func find(actor:String,words:String)->String:
	return _by_actor.get(actor,{}).get(words,"")

func reply(number:int,words:String)->String:
	if number==6:
		if GLYPHS.has(words):return GLYPHS[words]
		if words.begins_with("（他提笔写下）") or words.begins_with("（粉笔字）"):return "@guard_chalk"
		if words!="开……门……我进去看看……":return "@guard_board"
	return find(GUESTS[number],words)

func program(device:String,words:String)->String:
	for key:String in _by_text.get(words,[]):
		if key.begins_with("dv_") and entries[key][0] in DEVICES[device]:return key
	return ""

func story(who:String,words:String)->String:
	if who=="":
		if words.begins_with("扣款一百。"):return find("landlady",words)
		return SUPPORT.get(words,"")
	if not NAMES.has(who):return ""
	return find(NAMES[who],words)
