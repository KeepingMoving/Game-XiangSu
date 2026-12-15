extends RefCounted
## The second night's interruption. The seventh-night favour has its own
## clock in contract.gd and can never take a second bowl or kill the tenant.
const Bag:=preload("res://scripts/lease/inventory.gd")
const LIMIT:=30.
const REACH:=1.8
const RECEIVE:=2.45
const HUNGER:=["我好饿……","我好饿……我好饿……","我好饿……","我好饿……你听见没有？"]
const THANKS:="真烫……谢谢。最后十秒，我替你看。"
const FRINGE:="你这刘海，左长右短。别回头。"
const SKIP:="尊贵的大冤种"
const LATE:="最后一顿夜宵"
const REBUKE:="谁让你按的？我还没吃呢！"
const HUNGRY:="那我……吃你吧。"
const RESCUE:="你请我吃了碗面。这回，换我请你看大结局。"
const PRESENT:="到！面钱付过了，大结局也看完了！"

static func _line(g,words:String)->void:
	g.speak("tv",words,"tv")
	g.note("林晓雪",words,"",maxf(2.3,g.s.voice_left+.35))

static func _plea(g)->void:
	var s:Dictionary=g.s
	_line(g,HUNGER[s.hunger_line])
	s.hunger_line=(s.hunger_line+1)%HUNGER.size()
	var silence:=2.75 if s.ad_left>24. else (1.9 if s.ad_left>16. else 1.25)
	s.hunger_wait=maxf(s.voice_left,2.3)+silence

static func provisions(s:Dictionary)->void:
	# Inventory counts include the desk. Never duplicate a stowed item.
	var day:=str(s.night)
	s.stock.packet=s.f.get("parcel_"+day,false) and not s.f.get("collected_"+day,false) and not s.items.noodles and not s.items.hot
	s.stock.thermos=not s.items.thermos

static func start(g)->void:
	var s:Dictionary=g.s
	provisions(s)
	s.circuits.tv=true
	s.channel=2
	s.ad_left=LIMIT
	s.ghosts.tv="real"
	s.ad_on_air=true
	s.ready=false
	s.toast_left=0.
	g.fx("ad_jam","tv")
	g.Media.tv(g)
	_plea(g)

static func can_feed(s:Dictionary)->bool:
	return s.event=="drama" and s.ad_left>0. and s.ad_on_air and s.ghosts.get("tv")=="real" \
		and s.circuits.tv and Bag.hand(s)=="hot" and Bag.has(s,"hot")

static func feed(g)->void:
	var s:Dictionary=g.s
	if not g.exploring() or not can_feed(s) or not Bag.spend(s,"hot"):return
	s.ad_on_air=false
	s.ad_left=0.
	s.hunger_wait=0.
	g.finish_event()
	g.bond("tv")
	g.mark("fed_tv")
	g.mark("fringe")
	s.supper_left=RECEIVE
	s.toast_left=0.
	g.fx("tv_occupant","tv")
	g.later(.34,"serve_hot","tv")
	g.later(.95,"slurp","tv")
	_line(g,THANKS)
	s.log.append(["林晓雪",THANKS])
	s.fringe_wait=maxf(RECEIVE,s.voice_left+.6)
	g.Diary.teatime(g)

static func fail(g,skipped:bool)->void:
	var s:Dictionary=g.s
	if s.mode!="room" or s.event!="drama":return
	s.ad_on_air=false
	s.ad_left=0.
	s.hunger_wait=0.
	s.caption=""
	s.mutter=0.
	g.clear()
	if skipped:
		g.fail(SKIP,"按下了跳过广告。她还没吃上热面。","“"+REBUKE+"”\n屏幕一黑，林晓雪拽住我的手腕。下一集的片头多了一张脸。")
	else:
		g.fail(LATE,"二台倒计时归零，林晓雪没接到热面。","“"+HUNGRY+"”\n荧光照亮了空碗。碗底压着零四号的钥匙。")

static func tick(g,dt:float)->void:
	var s:Dictionary=g.s
	if s.supper_left>0.:s.supper_left=maxf(0.,s.supper_left-dt)
	if s.fringe_wait>0.:
		s.fringe_wait=maxf(0.,s.fringe_wait-dt)
		if s.fringe_wait==0. and not s.page and s.circuits.tv and s.voice_left<=0.:
			_line(g,FRINGE)
			s.log.append(["林晓雪",FRINGE])
	if s.event!="drama":return
	s.ad_left=maxf(0.,s.ad_left-dt)
	# A final 60 Hz step can leave a few picoseconds on the clock.
	if s.ad_left<.000001:
		fail(g,false)
		return
	s.hunger_wait=maxf(0.,s.hunger_wait-dt)
	if s.hunger_wait>0. or s.voice_left>0. or s.mutter>0. or s.radio_left>0. or s.busy>0.:return
	# Leave a breath of silence before the final threat. Do not begin a
	# whisper that would be cut mid-word by a naturally expired clock.
	if s.ad_left<g.sheet.duration("tv",HUNGER[s.hunger_line])+.38:
		s.hunger_wait=s.ad_left
		return
	_plea(g)
