extends RefCounted
## A night advances with work. The household never needs to wait for a specified clock time.
const Sleep:=preload("res://scripts/bed_sleep_validator.gd")
const JOBS:=[[],["supper","floor"],["bin","radio"],["supper","floor","altar"],["notice","bin","radio"],["floor","calendar","supper"],["radio","bin","altar"],[]]
const LIST:={"supper":"泡面，拿热碗熏一熏镜子","floor":"拖掉地砖上的黑脚印","bin":"翻翻废纸，把垃圾倒了","radio":"床头收音机调到 98.8","altar":"从抽屉拿红香，供上三炷","notice":"掀开门边盖歪章的通知","calendar":"翻看今天的老黄历"}
const NEWS:=[
	"请勿给陌生人开门。保管好自己的房门钥匙。",
	"送餐员走错楼层。今天只有四栋的三〇四叫了麻辣烫。",
	"有人冒充楼上邻居。请留意他的手指，别急着借工具。",
	"今晚真抄表员挂蓝牌。扫码缴费不属业委会业务。",
	"邻居反映有人举着手机撬门。请关灯，远离门窗，躲进衣柜。",
	"四〇三的小刘不会递招聘单。遇到粉色传单，熄灯静候五秒。",
	"夜巡员袖章鲜红。没有袖章的黑影怕香炉的金光。",
	"检修班只在黄历宜修缮电路时上门。拒收疏通广告。",
	"有人冒充往年租客套话。别顶嘴，随口应付两句。"
]
var rng:=RandomNumberGenerator.new()
var waves:Array[Dictionary]=[]
var events:Array[Dictionary]=[]
var next:int
var elapsed:float
var distortion:String
var mirror_fake:bool
var _jobs:int
var _progress:=0.
var _bed_done:=false
var mutated:=false
var _sent_walnut:=false
var _unpaid:=false

func plan(s:Dictionary)->void:
	var n:int=s.night
	waves.clear()
	events.clear()
	elapsed=0.
	next=0
	_progress=0.
	_bed_done=false
	mutated=false
	_sent_walnut=false
	_unpaid=coin()
	s.meter=rng.randi_range(1200,9899)
	s.weather=["雨夜","大风","无风无雨"][rng.randi_range(0,2)]
	s.notice=""
	s.repair=coin()
	s.jobs=JOBS[n].duplicate()
	s.job_names=LIST
	s.done=[]
	s.labors=[]
	_jobs=s.jobs.size()
	s.dirt=rng.randi_range(0,2)
	s.wet=s.dirt==2 and n>=3
	s.stain="floor" in s.jobs
	s.bagged="bin" in s.jobs
	s.proposed_rule=Sleep.ONLY_ALTAR if n==3 else ""
	if n>=4 and n<7:
		var number:String="01" if coin() else "02"
		s.actual_notice="NTC_REAL_"+number
		s.notice=("NTC_FAKE_"+number) if n==4 or coin() else s.actual_notice
		s.override_rule=RuleNotebook.rules.notices[s.actual_notice].rule
		s.notice_text=RuleNotebook.rules.notices[s.notice].text
	distortion=["stool","wire","white"][rng.randi_range(0,2)] if n>=4 and n<7 and rng.randf()<.62 else ""
	mirror_fake=coin()
	if n==6 and not s.friends.has("elder") and not s.friends.has("bed") and not s.friends.has("mirror"): mirror_fake=false
	if n==7: return
	# A real elder appears during the second night. The fifth opens up rare visitors.
	var picks:Array=[[],[1],[2,1,3],[2,3,4,1],[5,4,3,2,6],[7,4,5,6,8,3],[8,4,6,7,5,1,2,3]][n].duplicate()
	var count:int=[0,1,2,2,rng.randi_range(2,3),3,rng.randi_range(3,4)][n]
	for i:int in count:
		var chosen:int=rng.randi_range(0,picks.size()-1)
		if i==0 and n in [2,6]: chosen=0
		if i==0 and n==5: chosen=rng.randi_range(0,1)
		if i==1 and n==5: chosen=0
		var id:int=picks.pop_at(chosen)
		var fake:=coin()
		if n==1: fake=rng.randf()<.32
		if n==2: fake=i==1
		if n==3: fake=i==1
		if id==4: fake=n<5 or rng.randf()<.66
		if id==7: fake=not s.repair
		if id==8 and n==6: fake=true
		var at:int=[1,3,5,7][i]
		if n==6: at=[1,2,4,6][i]
		var variant:=rng.randi_range(0,2) if n>=3 else 0
		waves.append({"at":at,"id":id,"fake":fake,"variant":variant,"misled":n>=5 and not fake and id in [1,5] and rng.randf()<.3,"phone":false})
	var relevant:int=waves[rng.randi_range(0,count-1)].id
	for w:Dictionary in waves:
		if w.fake:
			relevant=w.id
			break
	s.news=NEWS[relevant]
	s.advert=n>=3 and rng.randf()<.35
	s.radio_news=NEWS[waves.back().id]
	if n>=3:
		var call:int=0
		for j:int in waves.size():
			if waves[j].fake and waves[j].id in [1,2,3,4,5,7]:
				call=j
				break
		waves[call].phone=n==4 or rng.randf()<.64
	s.corrupt_ids=[1,5] if coin() else [2,6]
	s.bed_fake=s.meter%2!=0 or (n>2 and rng.randf()<.21)
	if n==3 and "bed" not in s.friends:
		s.meter-=s.meter%2
		s.bed_fake=false

func coin()->bool:
	return rng.randi_range(0,1)==1

func schedule(kind:String,at:float)->void:
	events.append({"kind":kind,"time":at})

func clock()->String:
	var minutes:int=mini(356,floori(_progress*310.)+int(elapsed/9.))
	return "%02d:%02d"%[floori(minutes/60.),minutes%60]

func labor(s:Dictionary,key:String)->void:
	if key and key not in s.labors: s.labors.append(key)

func complete(s:Dictionary,key:String)->bool:
	if key not in s.jobs or key in s.done: return false
	labor(s,key)
	s.done.append(key)
	return true

func advance(dt:float,s:Dictionary,grid:Node)->Array:
	var out:Array=[]
	elapsed+=dt
	var work:int=s.labors.size()+s.done.size()
	var done:bool=s.done.size()>=_jobs
	_progress=minf(1.,.76*float(s.done.size())/maxi(_jobs,1)+.24*float(s.handled)/maxi(waves.size(),1))
	var clear:bool=s.visitor.is_empty() and s.ghosts.is_empty() and s.builds.is_empty()
	var free:bool=s.overlay not in ["book","honors","album","phone"] and not s.hiding
	# No reading a notebook spawns a wave. Each wave consumes a new labor threshold.
	if s.night>=2 and not _bed_done and (s.done.size()>=1 or work>=3):
		if clear or (s.night>=5 and s.handled>=1 and s.panel=="play"):
			out.append("bed")
			_bed_done=true
			clear=false
	if (clear or (s.night>=5 and not s.ghosts.has("bed"))) and free and s.visitor.is_empty() and next<waves.size():
		if work>=waves[next].at or done:
			out.append(waves[next])
			next+=1
	if done and not mutated:
		mutated=true
		if distortion: out.append("mutation")
	if s.night>=5 and _unpaid and not _sent_walnut and work>=3:
		_sent_walnut=true
		out.append("walnut")
	for event:Dictionary in events.duplicate():
		if elapsed>=event.time:
			out.append(event.kind)
			events.erase(event)
	if s.night>=2 and s.drama>=12. and not s.tv_done and grid.circuits.tv:
		out.append("tv")
		s.tv_done=true
	return out

func ready(s:Dictionary)->bool:
	return _jobs>0 and s.done.size()==_jobs
