extends RefCounted
## 所有飞行、手放和收容检测只认同一锅发行的份号。预览对副本做完全相同的步进。
const STEP := 1.0/120.0
const GRAVITY := 16.0
const DISHES := [Vector3(23,1.42,-12),Vector3(18.75,4.41,-15.37),Vector3(26,4.93,-14.6)]
const KEYS := ["low","roof","sky_bowl"]
const RADII := [1.01,1.18,1.25]
const LEAF := Vector3(20.9,0.15,-10.75)
const LEAF_RADIUS := 1.48
const PIER := Vector3(-30,0,42)
const MOUTH := Vector3(-28.6,3.92,48)
const BIB := Vector3(1.04,-0.34,-1.30)
# 通用字牌接触。负编号只报告实物接触，不能当事件交付。
const RAIL_HEIGHT := {"O":0.44,"U":0.87,"L":1.79}
const RAIL_RADIUS := {"O":0.79,"U":0.87,"L":0.76}
const NET := -5
const TURN := -6
const WINDOW := -7
var barrier := Callable()
var is_water := Callable()

func initial() -> Dictionary:
	return {"pot":1,"issued":"","eaten":{},"dishes":["","",""],"flavor":"rice","phase":0.0,
		"pause":0.0,"sweet":false,"leaf":LEAF,"wide":-1,"pond":false,"training":false,"flights":0,
		"miss":0,"previous":Vector3.INF,"trace":PackedVector3Array(),
		"chain":[],"stamps":[],"special":false,"last_result":"","raised":false,"replay":false}

func clock(d: Dictionary,seconds: float) -> void:
	if d.training: return
	d.phase = fmod(d.phase+maxf(0,seconds-d.pause),12)
	d.pause = maxf(0,d.pause-seconds)

func wet(d: Dictionary) -> void:
	d.pause = 18.0
	d.sweet = true

func bowl(d: Dictionary,i: int,t:=0.0) -> Vector3:
	if i==2:
		if d.pond: return MOUTH-BIB
		var phase: float = d.phase+(0.0 if d.training else maxf(0,t-d.pause))
		return DISHES[2]+Vector3.RIGHT*2*sin(phase*TAU/12.0)
	return DISHES[i]

func radius(d: Dictionary,i: int) -> float:
	return RADII[i]+(0.32 if d.wide==i else 0.0)

func complete(d: Dictionary) -> bool:
	return not d.dishes.has("")

func take(d: Dictionary,item: Dictionary) -> bool:
	if not d.issued.is_empty() or item.get("pot",-1)!=d.pot or item.get("kind","")!=d.flavor: return false
	if item.get("uid","")=="" or d.eaten.has(item.uid) or complete(d): return false
	d.issued = item.uid
	return true

func accept(d: Dictionary,item: Dictionary,i: int) -> bool:
	if i<0 or i>=3 or d.dishes[i]!="" or d.issued=="": return false
	if d.issued!=item.get("uid","") or item.get("pot",-1)!=d.pot or item.get("kind","")!=d.flavor: return false
	if d.eaten.has(item.uid): return false
	d.dishes[i] = item.uid
	d.eaten[item.uid] = KEYS[i]
	d.issued = ""
	return true

func place(d: Dictionary,item: Dictionary,hand: Vector3,i: int) -> bool:
	if i<0 or i>=3: return false
	var target := bowl(d,i)
	if absf(hand.y-target.y)>0.65 or horizontal(hand,target)>radius(d,i): return false
	return accept(d,item,i)

func horizontal(a: Vector3,b: Vector3) -> float:
	return Vector2(a.x-b.x,a.z-b.z).length()

## mode 0 通常脚下，1 垫高后，2 猫掌传球的真实坐标。只有二传按目标面高补偿。
func launch(base: Vector3,aim: Vector3,mode: int) -> Dictionary:
	var t := 0.88 if mode==0 else 1.04
	var pos := base+Vector3.UP*2.14 if mode==0 else base
	if mode==1: pos.y = 5.10
	var plane := [1.42,4.93,aim.y][mode] as float
	var distance := aim-pos
	distance.y = 0.0
	var speed := distance.limit_length(8.8 if mode==0 else 10.6)/t
	speed.y = (plane-pos.y)/t+8*t
	return {"p":pos,"v":speed,"time":0.0,"bounce":false,"relay":mode==2,"lift":mode==1,"bump":Vector3.INF}

func can_relay(shot: Dictionary,item: Dictionary,cat: Vector3,clear: bool) -> bool:
	return not shot.is_empty() and not shot.relay and clear and shot.p.distance_to(cat)<=12.0 and item.get("cool",false) and item.get("light",false)

## 两端使用相对高度。上升、擦边未落入、已停在平面内都不算下穿。
func cross(a: Vector3,b: Vector3,c: Vector3,e: Vector3,r: float) -> float:
	var first := a.y-c.y
	var last := b.y-e.y
	if first<=0 or last>0 or first<=last: return -1
	var u := first/(first-last)
	var diff := a.lerp(b,u)-c.lerp(e,u)
	return u if diff.x*diff.x+diff.z*diff.z<=r*r+0.000001 else -1.0

func earliest(contacts: Array) -> Array:
	var best := []
	for c in contacts:
		if best.is_empty() or c[0]<best[0] or (c[0]==best[0] and (c[2]<best[2] or (c[2]==best[2] and c[1]<best[1]))): best = c
	return best

func can_redirect(shot: Dictionary,id: String) -> bool:
	var used: Array=shot.get("used",[])
	return used.size()<4 and id not in used

func _rails(a: Vector3,b: Vector3,shot: Dictionary,contacts: Array) -> void:
	if shot.has("window"):
		var gate: Vector3=shot.window
		var touch:=cross(a,b,gate,gate,0.92)
		if touch>=0: contacts.append([touch,"classroom",0,WINDOW])
	if not shot.has("frames"): return
	for id in shot.frames:
		var mount: Dictionary=shot.frames[id]
		if id not in RAIL_HEIGHT or not can_redirect(shot,id): continue
		if mount.get("filled",false) or (id=="O" and mount.mode!=0): continue
		var face: Vector3=mount.p+Vector3.UP*RAIL_HEIGHT[id]
		var u:=cross(a,b,face,face,RAIL_RADIUS[id])
		if u>=0: contacts.append([u,"rail/"+id,2 if id=="L" else 0,TURN if id=="L" else NET,id])

func _hit(d: Dictionary,a: Vector3,b: Vector3,t: float,shot: Dictionary) -> Array:
	var contacts := []
	if barrier.is_valid():
		var wall: float = barrier.call(a,b)
		if wall>=0: contacts.append([wall,"wall",4,-3])
	if a.y>b.y:
		if shot.has("frames") or shot.has("window"): _rails(a,b,shot,contacts)
		if not shot.get("water",false) and not shot.get("school",false):
			for i in 3:
				if d.dishes[i]!="": continue
				var height: float=(MOUTH-BIB).y if i==2 and d.pond else DISHES[i].y
				if a.y>height and b.y<=height:
					var u := cross(a,b,bowl(d,i,t),bowl(d,i,t+STEP),radius(d,i))
					if u>=0: contacts.append([u,KEYS[i],0,i])
			var lip: float=MOUTH.y if d.pond else DISHES[2].y+BIB.y
			if d.dishes[2]=="" and a.y>lip and b.y<=lip:
				var bib := cross(a,b,bowl(d,2,t)+BIB,bowl(d,2,t+STEP)+BIB,0.8)
				if bib>=0: contacts.append([bib,"bib",2,3])
		if not shot.bounce and a.y>d.leaf.y and b.y<=d.leaf.y:
			var u := cross(a,b,d.leaf,d.leaf,LEAF_RADIUS)
			if u>=0: contacts.append([u,"leaf",1,-2])
		if b.y<=0:
			var u := clampf(a.y/(a.y-b.y),0,1)
			var wet_spot: bool = is_water.is_valid() and is_water.call(a.lerp(b,u))
			contacts.append([u,"water" if wet_spot else "earth",3 if wet_spot else 4,-4 if wet_spot else -1])
	return earliest(contacts)

static func turn_horizontal(v: Vector3,mode: int) -> Vector3:
	var side:=1.0 if mode==0 else -1.0
	return Vector3(-v.z*side,v.y,v.x*side)

func step(d: Dictionary,shot: Dictionary,t: float) -> Dictionary:
	var a: Vector3 = shot.p
	var v: Vector3 = shot.v
	var b := a+v*STEP+Vector3.DOWN*8*STEP*STEP
	shot.v.y -= GRAVITY*STEP
	shot.time += STEP
	var contact := _hit(d,a,b,t,shot)
	if contact.is_empty():
		shot.p = b
		return {}
	var point := a.lerp(b,contact[0])
	shot.p = point
	if contact[3] in [NET,TURN]:
		var glyph: String=contact[4]
		shot.get_or_add("used",[]).append(glyph)
		if contact[3]==TURN:
			var out:=turn_horizontal(shot.v,shot.frames[glyph].mode)
			shot.v=out
			shot.corner=point
			shot.turn=Vector3(out.x,0,out.z).normalized()
			return {}
		return {"hit":NET,"letter":glyph,"p":point,"bounce":shot.bounce,"time":shot.time,"bump":shot.bump}
	if contact[3]==-2:
		shot.bounce = true
		shot.bump = point
		shot.v = Vector3(v.x*0.64,13.28,v.z*0.64)
		return {}
	return {"hit":contact[3],"p":point,"bounce":shot.bounce,"time":shot.time,"bump":shot.bump}

# 只记录飞行采样，不修正玩家出手。落在两子步之间的碗口沿用接收器的相对平面。
func preview(d: Dictionary,shot: Dictionary,watch:=-1) -> Dictionary:
	var copy := shot.duplicate(true)
	var track := PackedVector3Array([copy.p])
	var event := {}
	var split := -1
	var gap: Dictionary={}
	var peak: float=copy.p.y
	var target:=bowl(d,watch) if watch>=0 else Vector3.ZERO
	for j in 520:
		var before: Vector3=copy.p
		event = step(d,copy,j*STEP)
		if watch>=0:
			var after: Vector3=copy.p
			peak=maxf(peak,after.y)
			if before.y>target.y and after.y<=target.y:
				var fraction:=(before.y-target.y)/(before.y-after.y)
				var center:=bowl(d,watch,(j+fraction)*STEP)
				var spot:=before.lerp(after,fraction)
				gap={"side":horizontal(spot,center),"delta":center-spot,"lead":center,"point":spot}

		if copy.bounce and split<0:
			split = track.size()
			track.append(copy.bump)
		if j%5==0 or not event.is_empty(): track.append(copy.p)
		if not event.is_empty(): break
	if event.is_empty(): event = {"hit":-1,"p":copy.p,"bounce":copy.bounce,"time":copy.time}
	if copy.has("corner"):
		event.corner=copy.corner
		event.turn=copy.turn
	if watch>=0:
		gap.height=maxf(0,target.y-peak)
		gap.index=watch
		gap.filled=d.dishes[watch]!=""
		if not gap.has("lead"): gap.lead=bowl(d,watch,1.04)
		event.gap=gap
	event.track = track
	event.split = split
	return event
