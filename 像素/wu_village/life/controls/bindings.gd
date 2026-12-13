extends RefCounted
## P1 生命周期中的 InputMap。规则层始终收原有动作码，存档只保存玩家改过的键。
const KEYS := {
	KEY_E:["interact","互动 / 拿起"],KEY_J:["relay","单独接力"],
	KEY_W:["forward","向前"],KEY_S:["back","向后"],KEY_A:["left","向左"],KEY_D:["right","向右"],
	KEY_SHIFT:["run","跑动"],KEY_SPACE:["jump","跳跃 / 接力"],KEY_CTRL:["descend","下云"],
	KEY_V:["eyes","第一人称"],KEY_C:["yard","全院观察"],KEY_Z:["next","切换目标"],
	KEY_F:["skill","用签"],KEY_X:["swap","换签"],KEY_Q:["place","摆放"],KEY_G:["quick","快捷物"],
	KEY_R:["recall","收回 / 脱困"],KEY_TAB:["book","旅行本"],KEY_B:["ledger","晚报"],
	KEY_M:["map","村图"],KEY_H:["help","操作"],KEY_T:["settings","辅助"],KEY_P:["photo","拍照"]
}
const SPECIAL := {KEY_SHIFT:"Shift",KEY_CTRL:"Ctrl",KEY_SPACE:"空格",KEY_TAB:"Tab"}
const PREFIX := "p1_"
var button := {}
var source := {}
var _preserved := {}
var _pattern := RegEx.new()
var _words := {}
var _modified := false
var _cache := {}

func configure(prefs: Dictionary) -> void:
	_pattern.compile("(?<![A-Za-z0-9_])(?:Shift|Ctrl|Tab|WASD|[A-Z])(?![A-Za-z0-9_])|空格")
	var defaults := {}
	for k in KEYS:
		defaults[k] = k
		var id := action(k)
		if InputMap.has_action(id): _preserved[id] = InputMap.action_get_events(id)
		else: InputMap.add_action(id)
	var layout := defaults.duplicate()
	var remap: Variant = prefs.get("keys",{})
	if remap is Dictionary:
		for k in KEYS:
			var to: Variant = remap.get(KEYS[k][0],k)
			if to is int and allowed(to): layout[k] = to
	var unique := {}
	for value in layout.values(): unique[value] = true
	install(layout if unique.size()==KEYS.size() else defaults)

func action(k: int) -> String:
	return PREFIX+KEYS[k][0]

func allowed(k: int) -> bool:
	return (k>=KEY_A and k<=KEY_Z) or SPECIAL.has(k)

func label(k: int) -> String:
	return SPECIAL[k] if k in SPECIAL else String.chr(k)

func name_of(k: int) -> String:
	return label(button[k])

func install(layout: Dictionary) -> void:
	button = layout.duplicate()
	source.clear()
	_words.clear()
	_cache.clear()
	_modified = false
	for k in KEYS:
		var physical: int = button[k]
		var id := action(k)
		InputMap.action_erase_events(id)
		var event := InputEventKey.new()
		event.keycode = physical
		InputMap.action_add_event(id,event)
		source[physical] = k
		_words[label(k)] = label(physical)
		if k!=physical: _modified = true
	_words.WASD = ""
	for k in [KEY_W,KEY_A,KEY_S,KEY_D]:
		_words.WASD += name_of(k)
	_words["空格"] = name_of(KEY_SPACE)

func mapping() -> Dictionary:
	var remap := {}
	for k in KEYS:
		if k!=button[k]: remap[KEYS[k][0]] = button[k]
	return remap

func apply_change(k: int,value: int) -> void:
	var layout := button.duplicate()
	if source.has(value): layout[source[value]]=button[k]
	layout[k]=value
	install(layout)

func defaults() -> void:
	var layout := {}
	for k in KEYS: layout[k] = k
	install(layout)

func read(event: InputEventKey,menu:=false) -> int:
	var value: int = event.keycode if event.keycode!=0 else event.physical_keycode
	if menu and value in [KEY_SPACE,KEY_ENTER,KEY_ESCAPE,KEY_KP_ENTER]: return value
	if not source.has(value):
		return KEY_NONE if value in KEYS else value
	var k: int = source[value]
	var edge := InputEventKey.new()
	edge.keycode=value
	edge.pressed=event.pressed
	if not InputMap.event_is_action(edge,action(k)): return KEY_NONE
	if menu and k==KEY_SPACE: return KEY_NONE
	return k

func localize(copy: String) -> String:
	if not _modified or copy.is_empty(): return copy
	if _cache.has(copy): return _cache[copy]
	var result := ""
	var offset := 0
	for token in _pattern.search_all(copy):
		var word := token.get_string()
		result += copy.substr(offset,token.get_start()-offset)+str(_words.get(word,word))
		offset = token.get_end()
	result += copy.substr(offset)
	if _cache.size()>256: _cache.clear()
	_cache[copy]=result
	return result

func release() -> void:
	for k in KEYS:
		var id := action(k)
		if not InputMap.has_action(id): continue
		if _preserved.has(id):
			InputMap.action_erase_events(id)
			for event in _preserved[id]: InputMap.action_add_event(id,event)
		else: InputMap.erase_action(id)
	_preserved.clear()
