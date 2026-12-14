extends RefCounted

const Anomaly := preload("res://room404/rules/anomaly_base.gd")
const Deck := preload("res://room404/rules/night_deck.gd")
const Dialogue := preload("res://room404/rules/dialogue.gd")
const Profile := preload("res://room404/rules/profile.gd")
const CATALOG := "res://room404/rules/"
const HOLD_BREATH := 5.0
const ROUND_SECONDS := 10.0
const MOBILE_ALLOWANCE := 1.25
const CONTRACT_HITS := 12
const FRIEND_TAGS := ["tv", "altar", "mirror", "bed", "ceiling"]
const DOORS := ["green", "red"]

var panel := "menu"
var night := 1
var events: Array[int] = []
var resolved: Array[int] = []
var notice: Dictionary = {}
var friends: Dictionary = {}
var has_item := false
var power := true
var timer := 0.0
var boss := 0
var incense := 0
var knocks := 0
var hits := 0
var failure := 0
var feedback := ""
var mobile := false:
	set(value):
		if value != mobile and timer > 0.0 and panel != "hiding":
			timer *= MOBILE_ALLOWANCE if value else 1.0 / MOBILE_ALLOWANCE
		mobile = value
var unlocked: Array[int]:
	get: return _profile.unlocked
var tutorial_done: bool:
	get: return _profile.tutorial_done
var won: bool:
	get: return _profile.won

var rules: Array
var calendar: Array
var endings: Array
var _anomalies: Array
var _cases: Array[Anomaly] = []
var _profile := Profile.new()
var _deck: Deck
var _timed_case: Anomaly
var _ordinary_door := "green"


func _init() -> void:
	var sheet: Dictionary = _read("rules")
	rules = sheet.rules
	calendar = _read("calendar")
	endings = _read("endings")
	_anomalies = _read("anomalies")
	_deck = Deck.new(_anomalies, sheet.notices)


static func _read(table: String) -> Variant:
	var path := CATALOG + table + ".json"
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK:
		push_error("404 数据表缺失或无效 %s，行 %d" % [path, parser.get_error_line()])
	return parser.data


func load_profile(path: String) -> void:
	_profile.read(path)


func set_seed(value: int) -> void:
	_deck.rng.seed = value


func start() -> void:
	friends.clear()
	has_item = false
	_begin(1)


func menu() -> void:
	_reset_night()
	panel = "menu"
	night = 1
	friends.clear()
	has_item = false


func retry_night() -> int:
	if night == 7 and friends.size() >= 3:
		return 7
	return 1 if night == 1 else 2


func retry() -> void:
	var target := retry_night()
	if target < 7:
		friends.clear()
		has_item = false
	_begin(target)


func _begin(number: int) -> void:
	_enter(number, _deck.draw(number, friends), {})
	notice = _deck.draw_notice(number, events, _ordinary_door)


func _reset_night() -> void:
	for incident: Anomaly in _cases:
		incident.cleanup()
	_cases.clear()
	events.clear()
	resolved.clear()
	notice = {}
	_timed_case = null
	_ordinary_door = "green"
	feedback = ""
	timer = 0.0
	boss = 0
	incense = 0
	knocks = 0
	hits = 0
	power = true
	failure = 0


func _enter(number: int, cards: Array, announcement: Dictionary) -> void:
	_reset_night()
	night = number
	panel = "play"
	notice = announcement
	if night == 7:
		if friends.size() < 3:
			_fail(16, true)
		return
	events.assign(cards)
	for id: int in events:
		var row: Dictionary = _anomalies[id - 1]
		var script: GDScript = load(row.script_path)
		if script == null or not script.can_instantiate():
			push_error("404 异常脚本未加载 %s" % row.script_path)
			menu()
			return
		var incident: Anomaly = script.new(row)
		_cases.append(incident)
		if incident.default_door == "red":
			_ordinary_door = "red"
		_track(incident)
		if incident.base_timer > 0.0 and id != 12:
			_arm(incident)


func _track(incident: Anomaly) -> void:
	if incident.is_resolved and incident.id not in resolved:
		resolved.append(incident.id)
		if incident == _timed_case:
			_timed_case = null
			timer = 0.0


func _arm(incident: Anomaly) -> void:
	_timed_case = incident
	timer = _duration(incident.base_timer)


func _duration(seconds: float) -> float:
	return seconds * (MOBILE_ALLOWANCE if mobile else 1.0)


func tick(delta: float) -> void:
	if timer <= 0.0 or delta <= 0.0 or not is_finite(delta):
		return
	timer = maxf(0.0, timer - delta)
	if timer > 0.00001:
		return
	timer = 0.0
	if panel == "hiding":
		panel = "play"
		_timed_case.is_resolved = true
		_track(_timed_case)
		feedback = "楼道里的脚步声走远了。"
	elif _timed_case != null:
		_fail(_timed_case.failure)
	elif boss > 0:
		_fail(16)


func diary() -> Dictionary:
	var page: Dictionary = calendar[clampi(night - 1, 0, calendar.size() - 1)]
	var high := friends.size() >= floori(night / 2.0)
	return {"good":page.good, "bad":page.bad, "note":page.high if high else page.low}


func expected_door() -> String:
	if not notice.is_empty() and not notice.is_fake:
		return notice.override_door.to_lower()
	return _ordinary_door


func prompt(tag: String) -> String:
	if panel == "peek":
		return "离开猫眼"
	if panel != "play" or tag.is_empty():
		return ""
	if night == 7:
		if boss == 0 and tag == "green":
			return "领取试睡奖金"
		if boss == 1 and tag == "breaker":
			return "拉闸断电"
		if boss == 2 and tag == "altar":
			return "借烟上香 %d/3" % incense
		return ""
	for incident: Anomaly in _cases:
		var action := incident.prompt(tag, power)
		if not action.is_empty():
			return action
	match tag:
		"table": return "翻老黄历" if 11 not in events else ""
		"green": return "推绿门续住"
		"red": return "推红门上报"
	return ""


func act(tag: String) -> void:
	feedback = ""
	if panel == "peek" and tag == "green":
		panel = "play"
		return
	if panel != "play":
		return
	if night == 7:
		_boss_action(tag)
		return
	for incident: Anomaly in _cases:
		if not incident.prompt(tag, power).is_empty():
			_apply(incident, tag)
			_track(incident)
			return
	if tag in DOORS:
		_exit(tag)


func _apply(incident: Anomaly, tag: String) -> void:
	match incident.on_anchor_interacted(tag):
		Anomaly.Effect.PEEK:
			panel = "peek"
			if incident.base_timer > 0.0:
				_arm(incident)
		Anomaly.Effect.CUT_POWER:
			power = false
		Anomaly.Effect.HIDE:
			panel = "hiding"
			timer = HOLD_BREATH
		Anomaly.Effect.RECEIVE:
			has_item = true
			feedback = "床底老哥   " + Dialogue.words("gift")
		Anomaly.Effect.INCENSE:
			incense = incident.count
			if incident.is_resolved:
				feedback = "关二爷   " + Dialogue.words("restored")
		Anomaly.Effect.KNOCK:
			knocks = incident.count
			if incident.is_resolved:
				feedback = "核桃大爷   " + Dialogue.words("nuts")
		Anomaly.Effect.COMFORT:
			if tag == "tv":
				feedback = "卡顿姐   " + Dialogue.words("shy")
			else:
				feedback = "镜中打工人   " + Dialogue.words("noodles")


func _exit(tag: String) -> void:
	# 先查是否完成，再验章。真章只改出口，不能豁免当晚的处置。
	for incident: Anomaly in _cases:
		if not incident.is_resolved:
			_fail(incident.failure)
			return
	if tag != expected_door():
		_fail(15 if not notice.is_empty() else _cases[0].failure)
		return
	for incident: Anomaly in _cases:
		if not incident.roommate_key.is_empty():
			friends[incident.roommate_key] = true
	if night == 1 and not _profile.tutorial_done:
		_profile.tutorial_done = true
		_profile.save()
	_begin(night + 1)


func shoot(tag: String) -> void:
	feedback = ""
	if panel != "play" or tag.is_empty():
		return
	if night == 7:
		if tag in FRIEND_TAGS:
			_fail(16, true)
		elif tag == "contract" and boss == 3:
			hits += 1
			if hits == CONTRACT_HITS:
				panel = "win"
				timer = 0.0
				power = true
				_profile.won = true
				_profile.save()
		return
	for incident: Anomaly in _cases:
		if incident.on_voxel_shot(tag):
			if incident.violated_immediately:
				_fail(incident.failure)
			else:
				_track(incident)
				feedback = incident.feedback
			return
	_fail(0)


func jumped() -> void:
	if panel != "play":
		return
	for incident: Anomaly in _cases:
		incident.landed()
		_track(incident)


func fell() -> void:
	if panel == "play" and 15 in events:
		_fail(14)


func _boss_action(tag: String) -> void:
	if boss == 0 and tag == "green":
		boss = 1
	elif boss == 1 and tag == "breaker":
		boss = 2
		power = false
		# 当晚未抽到递烟事件，室友会在查房现场借出华子。
		has_item = true
	elif boss == 2 and tag == "altar":
		incense += 1
		if incense < 3:
			return
		boss = 3
		has_item = false
	else:
		return
	timer = _duration(ROUND_SECONDS)


func _fail(id: int, betrayed: bool = false) -> void:
	timer = 0.0
	panel = "betrayal" if betrayed else "fail"
	failure = id
	if id not in unlocked:
		unlocked.append(id)
		_profile.save()
