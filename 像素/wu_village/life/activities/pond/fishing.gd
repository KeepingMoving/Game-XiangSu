extends RefCounted
## 抛竿位置由镜头的水面投影提供。抽样与拉力不依赖画面。
const Catalog = preload("../../domain/catalog.gd")
const BASE := [24,18,15,13,10,9,7,4]
const CLUES := ["两圈碎金","四个水窝","倒车波纹","雾气","辘轳","倒转的影子","浮动的印章","直指云朵"]
const PLACES := [Vector2(-33,48.4),Vector2(-30.8,53.7),Vector2(-25.4,53.0),Vector2(-24.1,47.8)]
const USES := ["吐金泡找失物","搬到桌边留座","画一个停车位","引来四秒雨","送一杯井水","为院子添光","指向旧物箱","给小院留片荫"]
var diary
var data: Dictionary
var tension := 0.4
var index := -1
var distance := 0.0
var danger := 0.0
var time := 0.0
var sprints := 0
var landed := -1
var warning := false

func _init(book) -> void:
	diary = book
	data = book.state.world.get_or_add("fishing",{"last":[],"light":false,"shadows":[],"kept":{},"slips":0,"first":""})
	if data.shadows.size()!=3:
		roll(false,false)
		diary.save()

func weights(sweet: bool,light: bool) -> Array:
	var odds := BASE.duplicate()
	if sweet: odds[0] *= 2
	if light:
		for i in 8:
			if BASE[i]<10: odds[i] *= 2
	if data.last.size()>=2 and data.last[-1]==data.last[-2]: odds[data.last[-1]] = 0
	return odds

func roll(sweet: bool,lit: bool) -> void:
	var w := weights(sweet,lit)
	var total := 0
	for value in w: total += value
	data.shadows = []
	for j in 3:
		var sample: int = diary.draw(total)
		for k in 8:
			sample -= w[k]
			if sample<0:
				data.shadows.append(k)
				break

func range_m(seconds: float) -> float:
	return 3.0+9.0*clampf(seconds-0.2,0,1)

func find(at: Vector2) -> int:
	var score := 4.000001
	var selected := -1
	for i in PLACES.size():
		var dist := at.distance_squared_to(PLACES[i])
		if dist<score:
			selected = i
			score = dist
	return selected

func start(which: int,length: float) -> bool:
	if index!=-1 or which<0 or which>3 or length<0.1: return false
	index = which
	tension = 0.4
	distance = length
	sprints = 0
	warning = false
	danger = 0.0
	time = 0
	landed = -1
	return true

func pull(seconds: float,held: bool,auto: bool) -> String:
	if index<0 or landed>=0: return ""
	var remaining := seconds
	while remaining>0.0000001:
		var dt := minf(remaining,1.0/120.0)
		remaining -= dt
		time += dt
		var pressing := tension<(0.405 if fmod(time,4.0)>3.31 else 0.52) if auto else held
		tension = clampf(tension+dt*(0.32 if pressing else -0.42),0.0,1.0)
		if time+0.0000001>=(sprints+1)*4:
			tension = minf(1.0,tension+0.22)
			sprints += 1
		warning = time>=(sprints+1)*4-0.5
		danger = danger+dt if tension>0.90 else 0.0
		if danger+0.0000001>=1.0:
			index = -1
			data.slips += 1
			return "slip"
		if tension>=0.30 and tension<=0.75: distance -= dt*1.8
		if distance<=0:
			landed = data.shadows[index] if index<3 else 7
			return "land"
	return ""

func bring_home(pool: Dictionary,keep: bool) -> int:
	if index<0 or landed<0: return 0
	var task := index==3
	var species: String = Catalog.FISH[landed]
	var remember := func():
		if task: pool.pond = true
		else:
			if keep: data.kept[species] = data.kept.get(species,0)+1
			if data.first=="": data.first = species
			data.last.append(landed)
			if data.last.size()>2: data.last.pop_front()
			roll(pool.sweet,data.light)
			pool.sweet = false
			data.light = false
			diary.news("fishing","这次钓到了"+species,"吴二叔问，下回能把我的板凳也钓回来吗？",2)
	var gain: int = diary.confirm("fish","task_whale" if task else species,[],remember)
	if gain>=0:
		index = -1
		landed = -1
	return gain
