extends RefCounted
## R04。米、秒。车尾按脚下风场积分，锅口的竹盘和乘客共用一个确定的起落时刻。
const GRAVITY:=16.0
const LIFT:=20.0
const LIMIT:=5.0
const FLOW_TIME:=1.0
const ACCEL:=LIFT-GRAVITY
const EXIT_SPEED:=ACCEL*FLOW_TIME
const EXIT_HEIGHT:=0.5*EXIT_SPEED*FLOW_TIME
const DURATION:=FLOW_TIME+(EXIT_SPEED+sqrt(EXIT_SPEED*EXIT_SPEED+2.0*GRAVITY*EXIT_HEIGHT))/GRAVITY

static func rise(t:float) -> float:
	if t<=0.0 or t>=DURATION: return 0.0
	if t<FLOW_TIME: return 0.5*ACCEL*t*t
	var air:=t-FLOW_TIME
	return maxf(0.0,EXIT_HEIGHT+(EXIT_SPEED-0.5*GRAVITY*air)*air)

static func integrate(body:Dictionary,wind:bool,dt:float) -> void:
	var a:=ACCEL if wind else -GRAVITY
	var step:=dt if not wind else clampf((LIMIT-body.v)/ACCEL,0.0,dt)
	body.y+=(body.v+0.5*a*step)*step+LIMIT*(dt-step)
	body.v=minf(LIMIT,body.v+a*step)
