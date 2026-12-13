extends RefCounted
## 门牌 B052 的现场锚点。北面原土台与西侧栈道相通，飞行槽在 z=57.4。
const Relay = preload("relay.gd")
const RING := Vector3(62,0,58)
const STAND := Vector3(35.05,0,32.1)
const BANK := Vector3(-43,0,48.75)
const PIT_SPADE := Vector3(51.04,-5,55.12)
const FORK := Vector3(53.0,-10,57.12)
const PRACTICE := Vector3(54.42,-10,58.02)
const TROLLEY := Vector3(56.4,-15,57.4)
const REAR := Vector3(-24.0,0,-59.0)
const VINES := [53.95,58.3,52.05]
const WHEELS := [50.57,55.54,54.79]
const CLOTH := [Vector3(52.58,-15,58.19),Vector3(56.68,0,58.18)]
const FLUE := Vector3(53.36,0,58.14)
const RACK := Vector3(59.39,0.99,58.29)

static func shelf(i: int) -> Vector3:
	return RACK if i==3 else Relay.mouth(i)

static func wheel(i: int) -> Vector3:
	return Vector3(WHEELS[i],Relay.floor_y(i)+1.03,58.15)

static func board(i: int) -> Vector3:
	return Vector3(Relay.X[i],Relay.floor_y(i)+0.63,58.1)

static func bed(i: int) -> Vector3:
	return Vector3(VINES[i],Relay.floor_y(i),57.45)

static func bucket(i: int) -> Vector3:
	return bed(i)+Vector3(-0.96 if i==2 else 0.95,0,0.78)

static func groove(side: int) -> Vector3:
	return FORK+Vector3(side*0.73,0.7,0.91)

static func deck(i: int) -> Vector3:
	return Vector3(Relay.X[i],Relay.floor_y(i),59.12)

static func net_side(i: int) -> Vector3:
	return Relay.mouth(i)+Vector3.BACK*0.58

static func dry_spot(player: Vector3) -> int:
	if player.z<58.2 or player.z>60.0 or player.x<50.3 or player.x>59.7: return -1
	var i := clampi(roundi((player.y+15)*0.2),0,3)
	return i if absf(player.y-Relay.floor_y(i))<0.11 else -1
