extends RefCounted
## R01。每个水槽独立倒数，每份 bits 只给一日内的一株记一次。老存档已长成的梯段继续可爬。
const WET:=20.0
const INTERVAL:=0.24
const COUNT:=5
const SLIP:=2.5

static func open_beds(d:Dictionary) -> void:
	if d.has("beds"): return
	d.beds=[]
	for i in 3:
		var size:=clampi(int(d.vines[i]),0,COUNT)
		d.beds.append({"bits":(1<<size)-1,"left":WET if d.wet[i] else 0.0,"pulse":0.0})

static func flow(d:Dictionary,i:int) -> void:
	d.beds[i].left=WET
	d.wet[i]=true

static func tick(d:Dictionary,dt:float) -> bool:
	var grown:=false
	for i in 3:
		if not d.wet[i]: continue
		var bed:Dictionary=d.beds[i]
		bed.pulse+=minf(dt,bed.left)
		bed.left=maxf(0.0,bed.left-dt)
		d.wet[i]=bed.left>0.000001
		while bed.pulse+0.000001>=INTERVAL and d.vines[i]<COUNT:
			bed.pulse-=INTERVAL
			var mask:=1<<int(d.vines[i])
			if not (bed.bits&mask):
				bed.bits|=mask
				grown=true
			d.vines[i]+=1
	return grown

static func crop(soil,c:Vector2i) -> bool:
	return soil.zone(c)=="slope" and soil.data.beds.slope.cut.get(c,0)==0 and soil.depth(c)==0
