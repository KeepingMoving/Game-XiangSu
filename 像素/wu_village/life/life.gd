extends Node3D
## 老槐庄入口。唯一的时钟、人物表、手持槽与生命周期。
const Diary = preload("domain/diary.gd")
const Paths = preload("residents/paths.gd")
const Population = preload("residents/population.gd")
const Press = preload("controls/press.gd")
const Focus = preload("controls/focus.gd")
const Guide = preload("ui/guide.gd")
const Controls = preload("controls/input.gd")
const HOME := "res://wu_village/arrival/arrival.tscn"
const MODULES := {
	"people":preload("residents/neighbors.gd"),
	"work":preload("residents/work_view.gd"),
	"square":preload("activities/square.gd"),
	"skills":preload("activities/skills.gd"),
	"delivery":preload("activities/delivery/delivery.gd"),
	"pond":preload("activities/pond/pond.gd"),
	"parking":preload("activities/stories/parking.gd"),
	"movie":preload("activities/stories/movie.gd"),
	"school":preload("activities/stories/school.gd"),
	"letters":preload("activities/alphabet/letters.gd"),
	"dragon":preload("activities/stories/dragon.gd"),
	"soup":preload("activities/stories/soup.gd"),
	"crater":preload("activities/crater/crater.gd"),
	"market":preload("activities/home/market.gd"),
	"tour":preload("activities/tour/tour.gd"),
	"home":preload("activities/home/home.gd"),
	"lesson":preload("activities/delivery/newcomer.gd"),
	"porch":preload("activities/porch/porch.gd"),
	"doors":preload("activities/doors/doors.gd"),
	"stops":preload("activities/stops/stops.gd")
}
@export_range(0.1,0.6) var aim_scale := 0.24
@export_range(5,60) var save_seconds := 22
@export_range(0.1,1.0) var easy_scale := 0.50
@onready var player = $Player
@onready var street = $Street
@onready var eye = $Eye
@onready var hud = $Paper/Hud
@onready var ui = $Paper/Notebook
@onready var audio = $Soundscape
var detail
var light
var life_dir := "user://wu_village_v7"
var slot := 0
var diary: Diary
var paths: Paths
var people: Population
var guide: Guide
var focus: Focus
var controls: Controls
var bindings = preload("controls/bindings.gd").new()
var key_settings
var sites := {}
var press := Press.new()
var ready_for_play := false
var foreground := true
var photo := false
var locked := ""
var pose_name := ""
var pose_time := 0.0
var cursor := Vector2.ZERO
var feet: Vector3:
	get: return player.position
var dragging := false
var _save := 0.0
var _boots := 0.0
var _quitting := false

func _ready() -> void:
	get_window().title = "欢迎来到吴家村 · 老槐庄的五天"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().auto_accept_quit = false
	eye.make_current()
	eye.prepare_canopy(street)
	street.set_claimed(true)
	street.get_node("MorningLight").rotation_degrees = Vector3(-30,-52,0)
	street.get_node("MorningLight").light_energy = 0.84
	diary = Diary.new(life_dir)
	hud.game = self
	if diary.load_slot(slot)!=OK:
		ui.show_page("recovery","没有改写旧档","存档无法读取或版本较新，原文件保留。\n可换用另一个独立位置。",[["另用存档二",_other.bind(1)],["另用存档三",_other.bind(2)],["返回首页",go_home]],"错误码 "+str(diary.last_error),Callable(),null,false)
		return
	_start()

func _other(number: int) -> void:
	if diary.load_slot(number)==OK:
		ui.dismiss()
		_start()

func _start() -> void:
	diary.state.world.get_or_add("hand",{})
	diary.state.world.get_or_add("stories",{})
	detail = preload("scenery/set/details.gd").new()
	add_child(detail)
	detail.setup(street)
	light = preload("scenery/daylight.gd").new()
	add_child(light)
	light.setup(street,detail.anchors)
	paths = Paths.new(street)
	people = Population.new()
	people.setup(diary,paths)
	eye.neighbours=people.all
	guide = Guide.new(self)
	focus = Focus.new(eye)
	bindings.configure(diary.state.prefs)
	key_settings = preload("ui/key_settings.gd").new(self,bindings)
	controls = Controls.new(self)
	cursor = get_viewport().get_visible_rect().get_center()
	eye.yaw = diary.state.yaw
	eye.tilt = -diary.state.pitch
	eye.mode = diary.state.prefs.get("view","third")
	street.restart_departure(diary.state.day==1 and diary.state.elapsed<8)
	player.position = diary.state.position
	light.tick(diary.state.elapsed,feet,0.0)
	player.last_safe = Vector3(feet.x,0,feet.z)
	eye.track(feet,0.0)
	var prior: int = diary.state.world.get("pending_shift",diary.state.world.get("visits",{}).get("since",diary.state.day))
	var resume: bool = diary.state.world.has("pending_shift") or prior<diary.state.day
	for key in MODULES:
		var site = MODULES[key].new()
		sites[key] = site
		site.name = key.to_pascal_case()
		add_child(site)
		site.setup(self,key)
	if resume: _shift(prior)
	ready_for_play = true
	hud.hiding = diary.state.prefs.get("hidden",false)
	if diary.from_backup: tell("读到了上一次可用的进度。请检查手里的东西。")
	find_spots(0.0)

func _input(event: InputEvent) -> void:
	if ui and ui.opened():
		if event is InputEventKey and event.pressed and not event.echo:
			get_viewport().set_input_as_handled()
			if not foreground: return
			if ui.page=="capture" and key_settings:
				key_settings.receive(event)
			else: ui.input_key(bindings.read(event,true) if ready_for_play else event.keycode)
		return
	if not ready_for_play or not foreground: return
	controls.handle(event)

func _physics_process(delta: float) -> void:
	if not ready_for_play: return
	var paused: bool = not foreground or ui.opened() or photo
	street.departure_paused = paused
	if paused:
		if ui.page=="fold": sites.stops.roll(delta)
		if photo:
			eye.track(feet,delta)
			sites.doors.camera_clearance()
		return
	press.advance(delta)
	var rate: float = aim_scale if press.aiming() and locked!="pond" else 1.0
	if diary.state.prefs.get("slow",false): rate *= easy_scale
	var dt := delta*rate
	sites.home.prepare_frame()
	sites.tour.prepare_frame()
	controls.move(dt,rate)
	pose_time = maxf(0,pose_time-dt)
	var day: int = diary.state.day
	_snapshot()
	if diary.advance(dt): _shift(day)
	var shower: Dictionary = sites.pond.data
	if shower.rain>0: people.shower(shower.rain_at,shower.rain)
	var rain: float=sites.home.extras.data.rain
	if rain>0: people.shower(Vector3(-12.7,0,5.81),rain)
	people.step(dt,feet)
	eye.serving = sites.delivery.close(sites.delivery.SERVE,3.4)
	eye.steady=press.code!=0 or locked!=""
	eye.track(feet,dt)
	hud.hint = ""
	for site in sites.values(): site.tick(dt)
	guide.tick(dt)
	light.tick(diary.state.elapsed,feet,dt)
	find_spots(delta)
	hud.update(delta)
	_save += dt
	if _save>=save_seconds:
		_save = 0
		diary.save()
	if player.is_on_floor():
		_boots += Vector2(player.velocity.x,player.velocity.z).length()*delta
		if _boots>2.4:
			audio.play_cue("step")
			_boots = 0

func find_spots(dt: float) -> void:
	focus.spots.clear()
	for site in sites.values(): site.spots()
	focus.seek(feet,cursor,dt)
	if press.code==KEY_E and press.lock.begins_with("old") and (press.lock!=focus.target or feet.distance_to(controls.pressed_at)>0.4):
		press.clear()
		tell("翻找停下了，站稳再来。")

func _snapshot() -> void:
	diary.state.position = feet
	diary.state.yaw = eye.yaw
	diary.state.pitch = -eye.tilt

func _shift(day: int) -> void:
	var next: bool = diary.state.day>day
	for site in sites.values(): site.on_shift(next)
	diary.state.world.erase("pending_shift")
	if next: tell("第 %d 天，昨天的晚报已经收好。   B  翻报"%diary.state.day,"paper")
	else: tell(["早上好。","正午了，公厨开席。","灯亮起来了，回家留个座吧。"][diary.phase()],"bird")
	diary.save()

func jump_time() -> void:
	ui.dismiss()
	controls.clear()
	var day: int = diary.state.day
	if diary.jump(): _shift(day)
	else: tell("存档写入失败，时间还停在原处。")

func move_to(p: Vector3) -> void:
	controls.clear()
	player.position = p
	focus.manual=false
	cursor=get_viewport().get_visible_rect().get_center()
	player.last_safe = p
	player.velocity = Vector3.ZERO
	eye.yaw = 0.0
	eye.tilt = 0.28
	eye.serving = sites.delivery.close(sites.delivery.SERVE,3.4)
	eye.track(feet,0.0)
	_snapshot()
	find_spots(0.0)

func save_arrival() -> void:
	_snapshot()
	if diary.save()!=OK: tell("已下车，进度还没存下来。请在暂停菜单重试。")

func item() -> Dictionary:
	return diary.state.world.hand

func take(source: String,id: String,title: String,uid:="",other: Dictionary={}) -> bool:
	if not item().is_empty():
		tell("手上还有"+str(item().title)+"，先放下吧。")
		return false
	item().merge({"source":source,"id":id,"uid":uid if uid!="" else diary.identity(id),"title":title})
	item().merge(other)
	audio.play_cue("click")
	return true

func drop() -> void:
	item().clear()

func _witness_nearby() -> bool:
	for r in people.all.values():
		if r.p.distance_squared_to(feet)>64: continue
		if r.act!="rest" and focus.clear_line(r.p+Vector3.UP*1.35,feet+Vector3.UP): return true
	return false

func outcome(event: String,story: String,line: String,stamps: Array=[],method:="",change:=Callable(),proof: Array=[],landmark:="") -> bool:
	var first: bool = not diary.state.receipts.has("event/"+event)
	for trail in proof:
		if not Diary.Trail.valid(trail):
			push_error("Incomplete event trace "+event)
			return false
	if not proof.is_empty(): stamps=Diary.Trail.stamps(proof)
	var old: Dictionary=diary.state.world.stories.get(event,{})
	var seen: Dictionary=old.get("routes",{}).duplicate()
	var changes: Dictionary=old.get("landmarks",{}).duplicate()
	var impact:=landmark if landmark!="" else method
	var score:=Diary.Trail.priority(not seen.has(method),"反悔大师" in stamps,not changes.has(impact),_witness_nearby())
	seen[method]=true
	changes[impact]=true
	var write := func():
		if change.is_valid(): change.call()
		diary.state.world.stories[event]={"day":diary.state.day,"method":method,"title":story,"line":line,
			"stamps":stamps,"proof":proof.duplicate(true),"routes":seen,"landmarks":changes,"priority":score}
		diary.news(event,story,line,score)
	var gain := diary.confirm("event",event,stamps,write)
	if gain<0:
		tell("未能保存，请重试。")
		return false
	tell(story+("    +%d 工分"%gain if first else "    重演已记录"),"receipt",5.0)
	return true

func action(id: String,hold: bool) -> void:
	if not focus.spots.has(id) or not focus.accessible(feet,id): return
	var s: Dictionary = focus.spots[id]
	if not hold and s.verb.begins_with("长按"):
		if not diary.state.prefs.get("touch",false):
			tell("按住 E 满 1.2 秒后再松开。")
			return
		hold = true
	sites.square.data.early = false
	sites[s.owner].use(id,hold)

func menu(id: String,title: String,copy: String,options: Array,foot:="",back:=Callable(),map: Control=null) -> void:
	controls.clear()
	if id not in ["capture","keys","exchange","reset_keys"]:
		copy=bindings.localize(copy)
		foot=bindings.localize(foot)
	ui.show_page(id,title,copy,options,foot,back,map)
	hud.queue_redraw()
	audio.play_cue("paper")

func tell(copy: String,cue:="click",duration:=3.6) -> void:
	hud.tell(bindings.localize(copy),duration)
	if cue!="": audio.play_cue(cue)

func gesture(action_name: String,duration: float) -> void:
	pose_name = action_name
	pose_time = duration

func change_focus(value: bool) -> void:
	foreground = value
	if not value and ready_for_play:
		controls.clear()
		_snapshot()
		diary.save()

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT: change_focus(false)
	if what==NOTIFICATION_APPLICATION_FOCUS_IN: change_focus(true)
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready(): leave()

func _save_exit() -> bool:
	if not ready_for_play: return true
	for site in sites.values(): site.leaving()
	_snapshot()
	if diary.save()!=OK:
		menu("error","还没存下来","关闭前可以再试一次。",[["重试保存",guide.manual_save],["放弃本次未存进度",get_tree().quit]])
		return false
	_quitting = true
	return true

func go_home() -> void:
	if _save_exit():
		get_tree().auto_accept_quit = true
		get_tree().change_scene_to_file(HOME)

func leave() -> void:
	if _save_exit(): get_tree().quit()

func _exit_tree() -> void:
	if controls: bindings.release()
	if not _quitting and ready_for_play and is_instance_valid(player): diary.save()
	get_tree().auto_accept_quit = true
