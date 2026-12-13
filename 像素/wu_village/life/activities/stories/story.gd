extends "../site.gd"
## 仅持续成功时结算。离开、切段和存读档均不会保留未完成的计时。
const Gate = preload("conditions.gd")
const Ensemble = preload("../../visitors/ensemble.gd")
const Scenery = preload("story_props.gd")
var timer := Gate.new(240)
var now := 0.0
var event := ""
var center := Vector3.ZERO
var watching := 0.0
var lines := ""
var book: Node3D

func prepare(key: String,p: Vector3,steps:=240) -> void:
	event = key
	center = p
	timer = Gate.new(steps)
	data.merge({"done":false,"participated":false,"seen":false,"day":0,"method":"","routes":{},"visits":0})

func live(dt: float,dist:=14.0) -> bool:
	now += dt
	if not close(center,dist):
		timer.reset()
		watching = 0.0
		return false
	if data.done: return false
	if not data.participated and not data.seen:
		watching += dt
		if watching>=38.0:
			data.seen = true
			diary.news(event,"路过"+str(Catalog.EVENTS[event]),lines,0)
			observe()
	return true

func observe() -> void:
	pass

## 按作用点保存最近一次有效改变。撤销会清除该项，不能从无效点击数推算印章。
func note(key: String,after: String,why: Dictionary={},actor:="我") -> void:
	var changes: Dictionary=data.get_or_add("progress",{})
	changes.erase(key)
	if after.is_empty(): return
	if not data.has("hand_id"):
		data.hand_id=diary.identity(event)
		data.start_day=diary.state.day
	changes[key]={"actor":actor,"after":after,"day":diary.state.day,"why":why}

func trace(original: String,title: String,keys: Array,end: String,last_actor: String,day:=0) -> Dictionary:
	var when: int=diary.state.day if day==0 else day
	var arc:=Trail.start(data.get("hand_id",event)+"/"+original,original,title,data.get("start_day",when))
	var changes: Dictionary=data.get("progress",{})
	for key in changes:
		if key not in keys: continue
		var change: Dictionary=changes[key]
		if change.day<=when: Trail.link(arc,change.after,change.actor,change.day,change.why)
	if event=="E14":
		Trail.link(arc,end,last_actor,when)
		Trail.seal(arc,original,last_actor+"接稳",when)
	else:
		if arc.steps.is_empty(): Trail.link(arc,"坐进阴影" if original=="G11" else "就位",last_actor,when)
		Trail.seal(arc,original,end,when)
	return arc

func touch() -> void:
	data.participated = true
	data.seen = false
	host.gesture("wave",0.46)
	diary.save()

func done(legend: String,joke: String,method: String,proof: Array) -> bool:
	if not data.participated or data.done: return false
	var record := func():
		data.done = true
		data.day = diary.state.day
		data.method = method
		data.routes[method] = true
		data.visits += 1
	return mark(event,legend,joke,[],method,record,proof)

func replay_here() -> void:
	host.menu("again",Catalog.EVENTS[event],"上回用了「"+data.method+"」。换个办法会留下不同的痕迹。\n首通的工分已经结过了。",[["重新摆好",_reset],["先留着",host.ui.dismiss]],"同一场可以再试。")

func _reset() -> void:
	host.ui.dismiss()
	for key in initial(): data[key] = initial()[key]
	for key in ["hand_id","progress","start_day"]: data.erase(key)
	data.done = false
	data.participated = false
	data.seen = false
	watching = 0
	timer.reset()
	reopen()
	diary.save()
	say("重新摆好了。","paper")

func reopen() -> void:
	pass

func on_shift(_next: bool) -> void:
	timer.reset()
	watching = 0
