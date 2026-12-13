extends RefCounted
## 夜班接上原路网。1、2、3、4、21 的门牌是原籍，外村来客在庄上各有落脚点。
const HOME := [0,3,5,4,6,2,17,46,53,37,13,54,42,25,40,15,11,23,33,38,10,7]
const SHUT := [
	"", "等孙女的连载","晾好鱼篓","给被窝存太阳","收起最后一双筷子","收秤","折好车票",
	"捋顺风筝线","清点信袋","给野餐布收边","收起汤勺","合上折扇","包好一块桂花糕","泡上明天的豆子",
	"试坐新椅","摘下矿帽","收起星星","核返程票","给纸房开一扇窗","理好明天的画纸","把铃声装进口袋","盖好搪瓷缸"
]
var lanes := {}

func _init(network,rooms: Dictionary) -> void:
	for n in range(1,22):
		var r: Dictionary = rooms[HOME[n]]
		var a: Dictionary = network.address[HOME[n]]
		var f: Vector3 = r.face
		var x := f.rotated(Vector3.UP,PI/2)
		var side := signf((r.entry-Vector3(a.x,0,a.z)).dot(x))
		var length: float = a.d if f.x==0 else a.w
		var doorstep: Vector3 = network.near(r.entry+2.03*f)
		var pillow: Vector3 = r.entry-f*maxf(2.31,length*0.46)-x*side*1.44
		lanes[n] = PackedVector3Array([doorstep,r.entry+1.25*f,r.entry-1.67*f,pillow])

func bedtime(n: int,day: int) -> float:
	# 对应 19:20 至 19:56，按人和日期错峰。留出横穿老槐庄的时间。
	return float(1760+(n*37+day*13)%145)

func outside(n: int) -> Vector3:
	return lanes[n][0]

func join_path(route: PackedVector3Array,n: int) -> PackedVector3Array:
	var path := route.duplicate()
	var lane: PackedVector3Array = lanes[n]
	for i in range(1,lane.size()): path.append(lane[i])
	return path

func exit_path(n: int,p: Vector3) -> PackedVector3Array:
	# 允许在门槛和屋内任意处接到临时差事，原路折回，不斜穿墙。
	var lane: PackedVector3Array = lanes[n]
	var best := INF
	var closest := -1
	for i in lane.size()-1:
		var next := Geometry3D.get_closest_point_to_segment(p,lane[i],lane[i+1])
		var near := next.distance_squared_to(p)
		if near<best:
			closest = i
			best = near
	var path := PackedVector3Array()
	if best>0.02: return path
	for i in range(closest,-1,-1):
		if p.distance_squared_to(lane[i])>0.0001: path.append(lane[i])
	return path
