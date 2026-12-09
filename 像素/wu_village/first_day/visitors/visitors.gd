extends Node3D

signal feedback(speaker: String, message: String)
signal job_completed

const Walker := preload("res://wu_village/first_day/visitors/visitor_actor.gd")
const REACH := 2.45
const START_CAT := Vector3(-0.6,0.04,7.1)
const START_BEAN := Vector3(-3.9,0.04,23.9)
const START_GUEST := Vector3(-4.0,0.04,57.0)
const CAT_CROSSING := Vector3(-2.0,0.04,26.0)
const BEAN_CROSSING := Vector3(-3.6,0.04,26.3)
enum Job { UNASKED, TURNING, DONE }

@onready var cat: Walker = $Cat
@onready var bean: Walker = $Bean
@onready var guest: Walker = $Guest
@onready var signpost: Node3D = $MarketArrow
@onready var pointer: Node3D = $MarketArrow/Pointer

var job := Job.UNASKED
var _turns := 0
var _day_part := -1
var _exchange_cooldown := 0.0
var _answered_cat := false
var _cat_meetings := 0


func _ready() -> void:
	cat.position = START_CAT
	bean.position = START_BEAN
	guest.position = START_GUEST
	pointer.rotation.y = PI
	_schedule(480)
	cat.speak("这边进村？",5)


func _schedule(minute: int) -> void:
	var period := 0 if minute < 600 else (1 if minute < 690 else 2)
	if period == _day_part:
		return
	_day_part = period
	# The entrance, meeting place and shade lie on the same free lane. A walker
	# already between appointments can safely head to the first new stop.
	match period:
		0:
			cat.set_route(PackedVector3Array([START_CAT,Vector3(-1.7,0.04,16.8),CAT_CROSSING]))
			bean.set_route(PackedVector3Array([START_BEAN,BEAN_CROSSING,Vector3(-4.0,0.04,27.6)]))
			guest.set_route(PackedVector3Array([START_GUEST,Vector3(-3.0,0.04,57.8),Vector3(-5.7,0.04,57.3)]))
		1:
			cat.set_route(PackedVector3Array([CAT_CROSSING,Vector3(-2.1,0.04,33.6)]))
			bean.set_route(PackedVector3Array([BEAN_CROSSING,Vector3(-4.1,0.04,30.5)]))
			guest.set_route(PackedVector3Array([Vector3(-3.0,0.04,65),Vector3(-3.0,0.04,71.8),Vector3(3.6,0.04,71.8)]))
		2:
			cat.set_route(PackedVector3Array([CAT_CROSSING,Vector3(-2.2,0.04,28.2)]))
			bean.set_route(PackedVector3Array([BEAN_CROSSING,Vector3(-4.8,0.04,25.4)]))
			guest.set_route(PackedVector3Array([Vector3(2.8,0.04,71.8),Vector3(3.6,0.04,78.4),Vector3(5.8,0.04,77.9)]))


func tick(delta: float, minute: int, _player_position: Vector3) -> void:
	_schedule(minute)
	cat.tick(delta)
	bean.tick(delta)
	guest.tick(delta)
	_exchange_cooldown = maxf(0.0,_exchange_cooldown-delta)
	if cat.position.distance_squared_to(bean.position) < 7.0 and _exchange_cooldown <= 0:
		_exchange_cooldown = 48.0
		_cat_meetings += 1
		cat.listen(bean.global_position)
		bean.listen(cat.global_position)
		if job == Job.DONE:
			cat.speak("这回箭头朝街里！")
			bean.speak("你记住南边了。")
		elif _cat_meetings == 1:
			cat.speak("摊子在那边吗？")
			bean.speak("先别跟那块歪牌走。")
		else:
			cat.speak("我又认得这个路口了。")
			bean.speak("等我收完，一起歇脚。")


func _nearest(at: Vector3) -> Node3D:
	var nearest: Node3D
	var length_squared := REACH*REACH
	for target: Node3D in [cat,bean,guest,signpost]:
		var distance := at.distance_squared_to(target.global_position)
		if distance < length_squared:
			length_squared = distance
			nearest = target
	return nearest


func nearby_hint(at: Vector3) -> String:
	var target := _nearest(at)
	if target == cat:
		return "跟外星猫猫打招呼"
	if target == bean:
		return "问豆角在忙什么" if job == Job.UNASKED else "和豆角说句话"
	if target == guest:
		return "问阿照在拍什么"
	if target == signpost:
		return "把箭头转一格" if job == Job.TURNING else "看老街路牌"
	return ""


func _say(who: Walker, name_tag: String, quick: String, line: String, at: Vector3) -> void:
	who.listen(at)
	who.speak(quick)
	feedback.emit(name_tag,line)


func interact(at: Vector3) -> bool:
	var target := _nearest(at)
	if target == cat:
		var line := "南边有个两个触角的摊主，他答应教我认路。你也去吗？"
		if job == Job.DONE:
			line = "箭头对着老街了！下次闻不到豆花味，我也能自己走。"
		elif _answered_cat:
			line = "回老村要朝北走。我还记得刚才跟你在路口打过招呼。"
		_answered_cat = true
		_say(cat,"外星猫猫","喵，认得你了。",line,at)
	elif target == bean:
		var line := "车站往南有块绿底黄头的路牌。每转一格是四分之一圈，帮我把黄箭头对准老街牌楼？"
		if job == Job.UNASKED:
			job = Job.TURNING
		elif job == Job.DONE:
			line = "牌子朝正南了！猫猫也找得到路，我可以安心收摊啦。"
		else:
			line = "沿路往南走，路边那块绿牌还没对准牌楼。站近些就转得动。"
		_say(bean,"豆角","看看那块黄头路牌。" if job != Job.DONE else "这下指对了。",line,at)
	elif target == guest:
		var lines := ["早上窗格的影子刚好落在布店门口。我等人走开再拍。","路口这点光，把来赶集的影子拍得比人还长。","到茶楼了。我想把那张靠街的空凳也拍进去。"]
		_say(guest,"短发游客 · 阿照","等一下光。",lines[_day_part],at)
	elif target == signpost:
		_turn_sign()
	else:
		return false
	return true


func _turn_sign() -> void:
	if job == Job.UNASKED:
		feedback.emit("老街路牌","黄箭头竟朝着老村。北边那位系蓝围裙的豆角正回头看它。")
	elif job == Job.DONE:
		feedback.emit("老街路牌","黄箭头已朝正南，路过的人能顺着它找到牌楼。")
	else:
		_turns += 1
		pointer.rotation.y = PI - _turns*PI/2
		if _turns == 1:
			feedback.emit("老街路牌","木轴咔哒一响，黄箭头朝东了。牌楼在南面，还差一格。")
		else:
			job = Job.DONE
			feedback.emit("老街路牌","黄箭头正对牌楼。豆角在路口挥挥手，这下总算指对了。")
			job_completed.emit()
