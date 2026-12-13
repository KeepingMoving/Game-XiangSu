extends RefCounted
## 单一在场名单。保留每人的目的、路段进度与短暂停步，场景卸载不生成替身。
const Roster = preload("roster.gd")
const Chatter = preload("small_talk.gd")
const Paths = preload("paths.gd")
var all := {}
var passing := {}
var paths: Paths
var diary
var _round := 0
var _clock := 0.0
var _dirty := true
var _near := {}
var _traveller := Vector3.INF
var _ordered: Array = []
const Lodgings = preload("lodgings.gd")
var lodgings: Lodgings
const Chores = preload("chores.gd")
var chores: Chores

func setup(book,network: Paths) -> void:
	diary = book
	chores=Chores.new(book)
	paths = network
	all = book.state.world.get("residents",{})
	book.state.world.residents = all
	_ordered = Roster.JOBS.keys()
	for n in _ordered:
		if all.has(n): continue
		var job: Array = Roster.JOBS[n][book.phase()*2]
		var p := paths.near(paths.at(job[0]),_reserved(n),3.0)
		var r := {
			"id":n,"p":p,"yaw":PI,"speed":0.0,"goal":p,"path":PackedVector3Array(),
			"index":0,"act":job[1],"duty":job[1],"task":job[2],"site":job[0],"turn":0,
			"job":book.state.day*3+book.phase(),"blocked":0.0,"stay":_stay(n,0),
			"pause":0.0,"say":"","again":0.0,"owner":"",
			"wait":false,"social":float(10+(n*13)%40)
		}
		all[n] = r
		_face(r)
	_dirty = true

func connect_houses(rooms: Dictionary) -> void:
	lodgings = Lodgings.new(paths,rooms)
	for r in all.values(): r.get_or_add("homeward",false)

func _stay(n: int,turn: int) -> float:
	if n==1 and turn==0 and diary.phase()==0: return 110.0
	if n==8 and turn==0: return 9.0
	if turn==0 and n in [2,3,4,5]: return float(38+n*3)
	if turn==0: return float(4+(n*11)%21)
	if turn%3==1: return float(9+(n*13+turn*3)%21)
	return float(30+(n*23+turn*11+diary.state.day)%47)

func title(n: int) -> String:
	return Roster.TALK[n][0]

func location(n: int) -> String:
	var r: Dictionary = all[n]
	if r.owner!="": return r.task
	if r.get("homeward",false): return ("收工回" if not r.path.is_empty() else "在")+paths.place(r.site)+" · "+r.task
	return ("去" if r.index<r.path.size() else "")+paths.place(r.site)+" · "+r.task

func _reserved(n: int) -> Array:
	var busy := passing.values()
	for m in all:
		if m==n: continue
		busy.append(all[m].goal)
	return busy

func _face(r: Dictionary) -> void:
	if r.site==101:
		r.yaw = PI
	elif r.site==102:
		r.yaw = -2.2
	elif r.site in Roster.WORK_FACE:
		_turn_to(r,Roster.WORK_FACE[r.site])
	elif r.site<=56:
		var d: Dictionary = paths.address[r.site]
		var toward := Vector3(d.entry_x,0,d.entry_z)
		_turn_to(r,toward)
	else:
		r.yaw = -PI*0.25*(r.id%7+1)

func _turn_to(r: Dictionary,target: Vector3) -> void:
	var dir: Vector3 = target-r.p
	if dir.length_squared()>0.001: r.yaw = atan2(-dir.x,-dir.z)

func react(n: int,word: String,seconds:=2.8,action:="wave",face:=Vector3.INF) -> void:
	if not all.has(n): return
	var r: Dictionary = all[n]
	r.pause = seconds
	r.say = word
	r.reply_in = 0.0
	r.quiet_after = -1.0
	r.social = 29.0
	r.again = 48.0
	if face.is_finite(): _turn_to(r,face)
	r.act = action
	r.speed = 0.0

func assign(n: int,owner: String,dest: Vector3,task: String,act: String) -> bool:
	if owner.is_empty() or not all.has(n): return false
	var r: Dictionary = all[n]
	if r.owner!="" and r.owner!=owner: return false
	if r.owner==owner and r.goal.is_equal_approx(dest): return true
	var goal := dest
	if not goal.is_finite() or not paths.walkable(goal): return false
	for other in all.values():
		if other.id==n or other.goal.distance_to(goal)>1.1: continue
		if other.owner!="": return false
		_send(other, paths.near(other.goal,[goal]+_reserved(other.id),2.2))
	if not _send(r,goal): return false
	r.owner = owner
	r.duty = act
	r.task = task
	r.pause = 0.0
	r.say = ""
	return true

func arrived(n: int,owner: String) -> bool:
	return all[n].owner==owner and all[n].index>=all[n].path.size() and all[n].p.distance_to(all[n].goal)<0.08

func release(n: int,owner: String) -> void:
	var r: Dictionary = all[n]
	if r.owner!=owner: return
	r.owner = ""
	r.wait = false
	r.job = -1
	r.stay = 0.0

func _send(r: Dictionary,goal: Vector3,obstruction:=Vector3.INF) -> bool:
	var lead := PackedVector3Array()
	if lodgings: lead = lodgings.exit_path(r.id,r.p)
	var route := paths.route(lead[-1] if not lead.is_empty() else r.p,goal,obstruction)
	if route.is_empty(): return false
	if not lead.is_empty():
		lead.append_array(route.slice(1))
		route = lead
	r.homeward = false
	r.goal = goal
	if route[-1].distance_to(goal)>0.01: route.append(goal)
	r.path = route
	r.index = 0 if route[0].distance_to(r.p)>0.03 else 1
	r.blocked = 0.0
	return true

func _head_home(r: Dictionary) -> void:
	var n: int = r.id
	if not _send(r,lodgings.outside(n)): return
	r.path = lodgings.join_path(r.path,n)
	r.goal = r.path[-1]
	r.homeward = true
	r.site = Lodgings.HOME[n]
	r.task = Lodgings.SHUT[n]+"，歇脚"
	r.duty = "rest"
	r.say = ""
	r.job = diary.state.day*3+2

func _job(r: Dictionary) -> void:
	var epoch: int = diary.state.day*3+diary.phase()
	var fresh: bool = epoch!=r.job
	r.turn = 0 if fresh else r.turn+1
	r.job = epoch
	var side: bool = (r.turn + (diary.state.day-1)%2)%4 in [2,3]
	if r.turn==0 or (r.id==1 and diary.phase()==0 and r.turn%4==0): side = false
	if diary.phase()==0 and chores.should_post(r):
		var post:=paths.near(paths.at(Chores.POST),_reserved(r.id),1.12)
		if post!=paths.at(Chores.POST) or not _send(r,post):
			r.stay=2.0
			return
		r.site=Chores.POST
		r.task="给借住屋送晨报"
		r.duty="carry"
		r.stay=2.4
		return
	var index: int = diary.phase()*2+int(side)
	var job: Array = Roster.JOBS[r.id][index]
	var center := paths.at(job[0])
	var work: String = job[1]
	var extra: String = job[2]
	if r.turn%4==1:
		# 走去取工具、送一趟，再回到自己的活计。每天取物的方位不同。
		var angle: float = (r.id*1.7+diary.state.day*0.92+r.turn*2.5)
		center += Vector3(cos(angle),0,sin(angle))*(3+(r.id%4))
		match work:
			"cook","serve","trade": work = "carry"; extra = "添一趟货"
			"wash","sweep","water": work = "water"; extra = "提桶清水"
			"fish","play","repair": work = "repair"; extra = "收拾工具"
			"read","sit","rest": work = "tea"; extra = "捧杯子歇口气"
			_: work = "sweep"; extra = "扫落叶"
	if r.id==8 and job[0]==11 and work=="repair" and extra=="替大伙修三轮":
		center = Vector3(72,0,-34)
	var goal := paths.near(center,_reserved(r.id))
	if not goal.is_finite() or not _send(r,goal):
		r.stay = 3.0
		return
	r.site = job[0]
	r.duty = work
	r.task = extra
	r.stay = _stay(r.id,r.turn)
	if r.duty=="read" and r.goal!=paths.at(101): r.duty = "tea"; r.task = "等着收报纸"

func _update_near() -> void:
	_near.clear()
	for n in all:
		_near[n] = []
		for m in range(1,n):
			if all[n].p.distance_squared_to(all[m].p)<36:
				_near[n].append(m)
				_near[m].append(n)
	_dirty = false

func _busy(p: Vector3,n: int) -> Vector3:
	for id in passing:
		if p.distance_squared_to(passing[id])<0.90: return passing[id]
	for m in _near[n]:
		var q: Vector3 = all[m].p
		if p.distance_squared_to(q)<0.86: return q
	return Vector3.INF

func _detour(r: Dictionary,blocker: Vector3) -> void:
	# 暂时屏蔽占用者周围的格。首步从当前位置侧移，避免再挤回被堵的格心。
	var blocked := [blocker]
	for other in _near[r.id]: blocked.append(all[other].p)
	var changed: Array[Vector2i] = []
	for person: Vector3 in blocked:
		var origin := paths.cell_of(person)
		for i in range(-1,2):
			for j in range(-1,2):
				var c := origin+Vector2i(i,j)
				if not paths.available(c) or person.distance_squared_to(Vector3(c.x,0,c.y))>=1.32: continue
				paths.grid.set_point_solid(c)
				changed.append(c)
	var returning: bool = r.get("homeward",false) and lodgings!=null
	var dest: Vector3 = lodgings.outside(r.id) if returning else r.goal
	if not paths.walkable(dest) and not returning:
		dest = paths.near(dest,_reserved(r.id)) if r.owner=="" else Vector3.INF
	var best := INF
	var step := Vector3.INF
	var origin := paths.cell_of(r.p)
	for i in range(-1,2):
		for j in range(-1,2):
			var c := origin+Vector2i(i,j)
			if not paths.available(c): continue
			var test := Vector3(c.x,0,c.y)
			if r.p.distance_squared_to(test)<0.05: continue
			# 避让时也不能斜切过原有障碍。
			var ok := true
			for cell in [Vector2i(c.x,origin.y),Vector2i(origin.x,c.y)]:
				if not paths.available(cell) and cell not in changed: ok = false
			for person: Vector3 in blocked:
				var close := Geometry3D.get_closest_point_to_segment(person,r.p,test)
				if close.distance_squared_to(person)<minf(0.86,person.distance_squared_to(r.p)-0.001):
					ok = false
					break
			if not ok: continue
			var price: float = test.distance_to(r.goal)+0.43*r.p.distance_to(test)-test.distance_to(blocker)*0.23
			if price<best:
				best = price
				step = test
	var result := PackedVector3Array()
	if step.is_finite() and dest.is_finite():
		for c in paths.grid.get_id_path(paths.cell_of(step),paths.cell_of(dest)):
			result.append(Vector3(c.x,0,c.y))
	for c in changed: paths.grid.set_point_solid(c,false)
	r.blocked = 0.0
	if result.is_empty(): return
	if result[-1].distance_to(dest)>0.01: result.append(dest)
	r.path = lodgings.join_path(result,r.id) if returning else result
	r.index = 0
	r.goal = r.path[-1]

func _walk(r: Dictionary,dt: float) -> void:
	var speed := 1.22+float(r.id*7%9)*0.096 if r.owner.is_empty() else 2.35
	if r.duty=="serve" and r.owner!="": speed = 1.75
	var length := speed*dt
	var initial: Vector3 = r.p
	while length>0 and r.index<r.path.size():
		var target: Vector3 = r.path[r.index]
		var point: Vector3 = r.p.move_toward(target,length)
		var blocker := _busy(point,r.id)
		if _traveller.distance_squared_to(point)<minf(0.84,r.p.distance_squared_to(_traveller)):
			blocker = _traveller
		if blocker.is_finite():
			r.blocked += dt
			if r.blocked>=0.45+0.084*(r.id%6):
				if lodgings and (not paths.walkable(r.p) or (r.homeward and r.p.distance_to(lodgings.outside(r.id))<0.77)):
					r.say = "借过，让我进个门。" if r.homeward else "借过，我要出门啦。"
				else:
					_detour(r,blocker)
			break
		if r.blocked>0.0: r.say = ""
		r.blocked = 0.0
		length -= r.p.distance_to(point)
		_turn_to(r,point)
		r.p = point
		if point.distance_to(target)<0.0001:
			r.index += 1
		else: break
	r.speed = initial.distance_to(r.p)/dt
	r.act = "walk" if r.speed>0.01 else "idle"
	if r.duty in ["serve","carry"] or (r.owner=="" and r.duty=="water"): r.act = r.duty
	if r.index>=r.path.size():
		r.path = PackedVector3Array()
		r.index = 0
		r.speed = 0.0
		r.act = r.duty
		if r.owner=="": _face(r)

func shower(at: Vector3,seconds: float) -> void:
	if seconds<0.35: return
	for r in all.values():
		if r.owner!="" or r.wait or r.pause>0 or r.get("homeward",false): continue
		if r.act in ["read","rest","sit"]: continue
		var point := Vector3(at.x,0,at.z)
		if r.p.distance_squared_to(point)>5.0625 or not _across(r.p,point): continue
		react(r.id,Chatter.CHAT[r.id][4],seconds,"shelter")

func _across(a: Vector3,b: Vector3) -> bool:
	if absf(a.y-b.y)>1.45: return false
	# 距离已限在两步内，在通行格中取每一步的中点，检查墙面。
	for i in range(1,6):
		if not paths.walkable(a.lerp(b,i/6.0)): return false
	return true

func _greet(r: Dictionary) -> void:
	if r.get("homeward",false) or r.owner!="" or r.pause>0 or r.duty=="read" or (r.id==1 and r.turn==0): return
	if r.again<=0 and _traveller.distance_squared_to(r.p)<5.75 and _across(r.p,_traveller):
		react(r.id,Chatter.wave(r,diary),1.8,"wave",_traveller)
		return
	if r.social>0: return
	for id in _near[r.id]:
		var b: Dictionary = all[id]
		if b.get("homeward",false) or b.pause>0 or b.owner!="" or b.social>0 or b.duty=="read" or b.p.distance_squared_to(r.p)>6.25: continue
		if b.wait or (b.id==1 and b.turn==0) or not _across(r.p,b.p): continue
		var words := Chatter.pair(r,b)
		react(r.id,words[0],4.2,"talk",b.p)
		react(id,words[1],3.8,"talk",r.p)
		r.quiet_after=2.1
		b.reply_in=2.1
		break

func step(delta: float,traveller: Vector3) -> void:
	_traveller = traveller
	chores.start(diary.state.day)
	var left := delta
	while left>0.000001:
		var dt := minf(left,0.4)
		left -= dt
		_clock -= dt
		if _clock<=0 or _dirty:
			_update_near()
			_clock = 0.35
		_round = (_round+1)%21
		var chosen := _round+1
		for n in _ordered:
			var r: Dictionary = all[n]
			r.again -= dt
			r.social -= dt
			if r.wait: r.speed = 0.0; continue
			if r.pause>0:
				r.pause -= dt
				if r.get("reply_in",0.0)>0.0: r.reply_in -= dt
				if r.pause<=0:
					r.say = ""
					r.act = r.duty
					if r.owner=="": _face(r)
				continue
			if lodgings and r.owner=="":
				var night: bool = diary.state.elapsed>=lodgings.bedtime(n,diary.state.day)
				if night and not r.homeward: _head_home(r)
				if r.homeward:
					if not night:
						_job(r)
					elif r.index<r.path.size(): _walk(r,dt)
					else:
						r.act = "rest"
						r.speed = 0.0
					continue
			if n==chosen or dt>=0.099: _greet(r)
			if r.pause>0: continue
			if r.index<r.path.size(): _walk(r,dt)
			elif r.owner=="":
				chores.work(r,dt)
				r.stay -= dt
				if r.stay<=0 or r.job!=diary.state.day*3+diary.phase():
					_job(r)
			else:
				r.act = r.duty
				r.speed = 0.0
