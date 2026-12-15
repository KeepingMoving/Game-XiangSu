extends RefCounted
## Voices, timing and consequences are bound to a round, never to a highlighted row.
const ANSWER_SECONDS:=10.
const B:=preload("res://scripts/story/almanac.gd")
const Favors:=preload("res://scripts/story/favors.gd")
const Kit:=preload("res://scripts/story/story_kit.gd")
const Bag:=preload("res://scripts/lease/inventory.gd")
const Memory:=preload("res://scripts/story/door_memories.gd")
const EXTRA:={
	"meter":["抄表员老李","蓝布包夹着两张底单，老李按了按眼镜。","小伙子，搭把手。这两张钉一块儿了，一张你家的，一张楼上的。",
		[["numbers","分开记","李叔，您念一下表号，我来分。"],["decline","不代收","我也刚搬来，您拿回去让房东分吧。"]]],
	"wang":["王阿姨","两手端着热碗。她身上是饺子馆的白围裙。","小陆，饺子！……哎哟，瞧我这记性。新来的吧？也是八个？",
		[["food","隔门道谢","哎，谢谢姨。搁门垫上吧，烫，您慢点。"],["decline","婉谢","姨，我吃过了。您带下去吧。"]]],
	"guard":["红袖章","他没开口。黑板被举到猫眼前。","四栋夜巡　　户号自填　　禁止吸烟",
		[["register","登记","在黑板上填下四〇四。"],["cigs","递根华子","从门下递过去。",false],["decline","谢绝","在门内摇摇头。"]]],
	"repair":["赵师傅","帆布工作服，工单边缘磨得发白。","物业的，姓赵。你这儿报修的是灯，还是下水？",
		[["repair","说是灯","电路。师傅，能给我留张工单吗？"],["drain","说是水","是下水。您往厨房那边看看。"],["decline","不代签","我没报修。麻烦您再问问房东。"]]],
	"qing":["许青","她把一截蓝铅笔贴近玻璃，断面朝上。","哎，打扰一下。陆明那件旧风衣，还挂在你屋里吗？",
		[["match","对断面","用风衣里的铅笔芯对一对。",false],["pencil","问铅笔","这铅笔谁的？上面一排牙印。"],["fetch","等一下","你等一下，我去摸摸口袋。"],["decline","暂不领","东西你先留着吧，我不敢收。"]]]
}

static func identity(dialogs:Dictionary,id:String)->Dictionary:
	if id in dialogs:
		var d:Dictionary=dialogs[id]
		return {"id":int(d.visual),"fake":d.fake,"name":d.name}
	if id in EXTRA:return {"id":B.VISUAL[id],"fake":false,"name":EXTRA[id][0]}
	return {}

static func arrive(g)->void:
	var s:Dictionary=g.s
	var id:String=s.event
	s.turn=0
	s.visited=false
	Memory.clear(s)
	s.picked=-1
	s.reply=""
	s.monitor=false
	s.dialogue=""
	s.visit_time=ANSWER_SECONDS
	s.visitor=identity(g.dialogs,id)
	g.fx(B.KNOCK.get(id,"knock_normal"),"door")
	if id=="double":
		s.trash="pink"
		s.ringing=1.
		g.later(.74,"wall_ring","phone")
	elif id=="guard":
		g.later(1.53,"guard_chalk","door")
	elif id=="lu":
		g.later(.73,"door_handle","inside")
		g.later(1.37,"inner_knock","inside")
		if not s.echoes.is_empty():
			var words:String=s.echoes.back()
			if g.has("leaked"):
				var repeat:String=g.dialogs.double.rounds[0].answers[2].body
				if repeat in s.echoes:words=repeat
			elif g.has("stolen"):
				for row:Dictionary in g.dialogs.liu.rounds.back().answers:
					if row.get("effect","")=="echo" and row.body in s.echoes:
						words=row.body
						break
			g.note("玄关里面",words,"tenant")
	elif id=="liu":s.trash="ads"
	elif id=="copy":s.taps=0
	# Keep an acoustic caption for silent play and leave the choice to the tenant.
	if s.options.get("sound",1.)<=.001:g.hint("〔门外传来敲门声〕",1.9)

static func open(g)->void:
	var s:Dictionary=g.s
	if not s.visitor:return
	g.fx("peephole_shift","door")
	g.mode("peek")
	s.toast_left=0.
	var was:bool=s.visited
	if not was:s.visit_time=0.
	s.visited=true
	if not s.reply:round_at(g,not was)
	else:display_reply(g,false)
	s.ringing=0.

static func available(g,need:String)->bool:
	match need:
		"":return true
		"clear":return g.s.circuits.altar and not g.s.cover and not g.s.veil and g.s.incense==3
		"lend":return Bag.has(g.s,"driver")
		"stamp":return g.s.seal>0 or Kit.available(g.s)
		"tool":return Kit.available(g.s)
		"sugar":return g.has("breakfast")
		"notch":return g.has("read6") or "aligned" in g.s.proof
		"smoke","tape":return Bag.has(g.s,need)
		_:return g.has(need)

static func round_at(g,fresh:bool)->void:
	var s:Dictionary=g.s
	var id:String=s.event
	if id not in g.dialogs:
		var extra:Array=EXTRA[id].duplicate(true)
		Memory.clear(s)
		s.cue=extra[1]
		s.dialogue=extra[2]
		if id=="guard":extra[3][1][3]=Bag.has(s,"smoke")
		if id=="qing":
			extra[3][0][3]=g.has("pencil")
			if g.has("pencil"):extra[3].remove_at(2)
			if "teeth" in s.proof:extra[3].remove_at(1)
		g.show("talk",extra[0],s.dialogue,extra[3])
		if fresh and id!="guard":g.speak(id,s.dialogue,"door")
		return
	var d:Dictionary=g.dialogs[id]
	var rd:Dictionary=d.rounds[s.turn]
	var rows:Array=[]
	if fresh:Memory.clear(s)
	for i:int in rd.answers.size():
		var row:Dictionary=rd.answers[i]
		if not available(g,row.get("requires","")):continue
		var description:String=row.body
		if row.get("effect","")=="return":
			description="用一枚退回印签，在代领单上盖个戳。" if s.seal>0 else "用一次清障工具，销掉代领单。"
		rows.append(["pick"+str(i),row.label,description])
	if id=="zhang" and s.turn==2 and not g.has("towel"):
		rows.push_front(["fetch","找毛巾","等我一下，我找条干的。"])
	if id=="chen" and s.turn==2 and not Bag.has(s,"driver"):
		rows.push_front(["fetch","回屋翻找","我先找找。大爷，您稍等会儿。"])
	s.cue=rd.cue
	s.dialogue=rd.line
	Memory.recollect(g)
	if id=="lu" and s.turn==3 and fresh:
		if not s.circuits.tv:
			if s.circuits.values().count(true)>=s.grid_limit:g.Room.toggle(g,"light")
			# The set wakes by itself. Only the dropped light breaker clicks.
			g.Room.toggle(g,"tv",false)
		s.channel=4
		g.fx("channel_cut","tv")
	if fresh:
		s.visit_time=Memory.allowance(g,float(d.times[s.turn]))
		s.duration=s.visit_time
		s.picked=-1
		# Read the speaker before the decision clock starts. Reentering cannot buy more time.
		s.listening=clampf(s.dialogue.length()*.114,1.25,5.)
		s.log.append([s.visitor.name,s.dialogue])
		g.speak("landlady" if id=="lu" and s.turn==0 else d.actor,s.dialogue,"door")
	g.show("talk",s.visitor.name,s.dialogue,rows)
	s.duration=maxf(s.visit_time,Memory.allowance(g,float(d.times[s.turn])))

static func leave(g)->void:
	if g.s.delay>0.:return
	g.speak("","","stop")
	g.mode("room")
	g.fx("peephole_shift","door")

static func tick(g,dt:float)->void:
	var s:Dictionary=g.s
	if not s.visited:
		# Charge only time spent waiting, never the frame which scheduled the knock.
		s.visit_time=maxf(0.,s.visit_time-dt)
		if s.visit_time<=.000001:
			g.fail("无人应门","门外等了十秒，屋里始终没人应。","“楼道灯灭了。你明明站在门里，却听见自己在门外说，家里没人。”")
		return
	if s.reply or s.event not in g.dialogs:return
	if s.listening>0.:
		var used:=minf(dt,s.listening)
		s.listening-=used
		dt-=used
	s.visit_time=maxf(0.,s.visit_time-dt)
	if s.visit_time<=0.:
		g.fail("迟到的答复","门外等得太久，屋子替你作了决定。","“到。”很轻的一声。你确定自己没有张嘴。")

static func choose(g,id:String,index:int)->void:
	var s:Dictionary=g.s
	var key:String=s.event
	if id=="fetch":
		var patient:="wait_"+key
		if key in ["zhang","chen"] and not g.has(patient):
			g.mark(patient)
			s.visit_time+=20.
			s.duration=s.visit_time
		var words:String=s.list[index][2]
		leave(g)
		g.note("我",words,"tenant",0.)
		return
	if id=="next":
		s.reply=""
		if key=="qing" and s.reply_id=="pencil":
			g.speak("","","stop")
			round_at(g,false)
			return
		s.turn+=1
		if key in g.dialogs and s.turn<g.dialogs[key].rounds.size():
			round_at(g,true)
		else:
			if key=="copy":g.mark("answered_copy");s.radio=0;s.radio_left=0.
			g.finish_event()
			if key in ["liu","meter"]:Favors.on_return(g,key)
			if key=="nurse":s.trash="qr"
		return
	if key not in g.dialogs:
		s.reply_id=id
		extra_choice(g,id)
		display_reply(g)
		return
	var d:Dictionary=g.dialogs[key]
	var row:Dictionary=d.rounds[s.turn].answers[int(id.substr(4))]
	if not available(g,row.get("requires","")):return
	s.picked=index
	s.log.append(["我",s.list[index][2]])
	if row.has("fatal"):
		if row.fatal=="误伤活人" and not Kit.spend(s):return
		g.fail(row.fatal,"你选择了“"+row.body.trim_suffix("。")+"”",row.answer,true)
		return
	g.fx("answer_leaf")
	g.tension(int(row.delta))
	s.reply=row.answer
	s.cue=row.body
	s.ask=row.body
	var action:String=row.get("effect","")
	if s.night<=5 and not g.sheet.lookup("tenant",row.body).is_empty():
		s.echoes.append(row.body)
	match action:
		"deposit","rest","seen","warn","check_1","check_liu","echo","rehearsal":g.mark(action)
		"breakfast":g.mark("breakfast")
		"loan","cigarette":
			Bag.spend(s,"driver" if action=="loan" else "smoke")
			g.mark(action)
			g.bond("elder")
			Favors.on_return(g,key)
		"tap":cup(g)
		"press":
			g.fx("desk_iron","door")
			g.later(.48,"bed_cough","ceiling")
		"chain":
			s.locked=true
			g.fx("door_chain","door")
		"stall","dark","still","hide","silent":
			if action!="stall" and action!="silent":
				s.locked=true
				s.circuits.light=false
				g.fx("door_chain","door")
				g.later(.32,"grid_toggle","grid")
			if action=="hide":
				s.hiding=true
				g.fx("closet_move","wardrobe")
			s.delay=3. if action=="silent" else 5.
			s.queued=action
			s.list=[]
			s.body="我没有接话。" if action=="silent" else "听着脚步，等它走远。"
			g.revision+=1
			if s.ask and g.sheet.lookup("tenant",s.ask):
				var lead:String=s.ask
				s.ask=""
				g.speak("tenant",lead,"aside")
			else:
				s.ask=""
				g.speak("","","stop")
			return
		"seal_eye":
			Bag.spend(s,"tape")
			s.taped=true
			s.locked=true
			g.fx("peephole_tape","door")
		"lost":
			g.mark("lost")
			s.friends.erase("elder")
		"blind":
			s.circuits.tv=false
			g.fx("tv_off","tv")
		"seat":
			seat(g)
			g.mark("testimony")
			g.bond("former")
			g.proof("lu","陆明本人证词","零三，陆明。我没答应留下。明早五点四十，我妈来。")
			if g.has("silent"):g.award(13)
		"return":
			if s.seal>0:
				s.seal-=1
				action="return_seal"
			elif not Kit.spend(s):return
			g.fx("seal_release","door")
		"monitor":
			if s.circuits.tv:s.monitor=true
			else:s.reply="三台没电。我只听见两双脚踩着同一块地砖。"
	if action=="check_1":g.fx("dial_contact","phone")
	if action=="echo":g.mark("stolen")
	if action=="warn":
		s.f["towel"]=false
		g.bond("rider")
		Favors.on_return(g,key)
		if g.has("check_1"):g.award(15)
	Memory.apply(g,action)
	if key=="copy" and s.turn==3:correct(g)
	display_reply(g)

static func wait_for(g,dt:float,moving:bool)->void:
	var s:Dictionary=g.s
	if s.queued=="still" and moving:
		g.fail("脚步太响","熄灯后的五秒，没有人应该回答。","门外那双鞋跟你一起迈出了第一步。")
		s.delay=0.
		return
	s.delay=maxf(0.,s.delay-dt)
	if s.delay>0.:return
	s.hiding=false
	if s.queued=="silent":g.mark("silent")
	if s.queued=="dark":correct(g)
	s.queued=""
	display_reply(g)

static func correct(g)->void:
	g.mark("answered_copy")
	if g.s.channel!=4:
		g.s.channel=4
		if g.s.circuits.tv:g.fx("channel_cut","tv")
	g.s.radio=875
	g.fx("tuner_lock","radio")
	g.s.station=B.CORRECTION
	g.s.reply+="\n87.5　"+B.CORRECTION
	g.s.radio_left=g.sheet.duration("station",B.CORRECTION)+.28

static func seat(g)->void:
	if g.s.moved:return
	g.s.moved=true
	g.fx("upstairs_chair","table")

static func cup(g)->void:
	g.fx("enamel_tap","table")
	g.later(.26,"enamel_tap","table")
	if g.s.night in [2,4]:
		g.later(.9,"pipe_return","ceiling")
		g.later(1.22,"pipe_return","ceiling")
		g.mark("cup"+str(g.s.night))
		if g.s.options.get("sound",1.)<=.001:g.hint("〔楼上传来两声回响〕",1.9)
		Favors.bottles(g)
	else:g.hint("杯沿上掉下一片搪瓷，屋里安静极了。")

static func display_reply(g,fresh:bool=true)->void:
	var s:Dictionary=g.s
	var d:Dictionary=g.dialogs.get(s.event,{})
	var last:bool=d.is_empty() or s.turn==d.rounds.size()-1
	s.visit_time=0.
	var speaker:String=s.visitor.name
	var actor:String=d.get("actor",s.event)
	if s.event=="qing" and s.reply_id=="pencil":last=false
	if s.event=="copy" and s.turn==3:speaker="收音机"
	elif s.event=="guard":speaker="夜巡黑板"
	elif g.sheet.lookup(actor,s.reply).is_empty():speaker="门边"
	elif s.event=="zhang" and g.has("check_1") and s.turn==0 and "老钱" in s.reply:speaker="值班室"
	elif s.event=="double" and s.turn==0:speaker="听筒里的小刘"
	if fresh:s.log.append([speaker,s.reply])
	g.show("response",speaker,s.reply,[["next","离开猫眼" if last else "接着听"]],"")
	if s.event!="guard":
		if s.event=="copy" and s.turn==3:
			s.radio_left=g.sheet.duration("station",B.CORRECTION)+.28
			g.speak("station",B.CORRECTION,"radio")
		else:g.speak(actor,s.reply,"door")

static func extra_choice(g,id:String)->void:
	var s:Dictionary=g.s
	s.cue=s.list[g.option(id)][2]
	if s.event!="guard":s.ask=s.cue
	s.log.append([s.visitor.name,s.body])
	s.log.append(["我",s.cue])
	s.reply="楼道里的脚步声渐渐远了。"
	match id:
		"numbers":
			g.mark("unsorted")
			s.impression="门垫底下多了两张底单，共用一枚锈钉。"
			s.reply="二一八八是住家的。八零三一，楼上那个商用的。别给我夹反了啊。"
		"food":
			s.offering=true
			s.impression="门外落下一只热碗，底下裹着毛巾。"
			s.reply="不烫，我垫着毛巾呢。碗底下有张小票，你吃完了给我留着啊。"
			g.fx("bowl_drop","door")
		"register":
			g.bond("guard")
			s.impression="第四格里，夜巡员画了一只小小的勾。"
			g.fx("guard_board","door")
			s.reply="他点头，在四栋四层画了四个正方格。第五个，留在水箱旁边。"
		"cigs":
			if Bag.spend(s,"smoke"):
				g.award(17)
				s.fines+=50
				g.tension(15)
				Memory.apply(g,"fine")
				g.fx("guard_erase","door")
				s.reply="粉笔吱地一响。楼道禁烟，罚五十。"
		"repair":
			g.proof("electric","检修工单 C-17","只修电路，不疏通下水。三路全断，香炉最后关。")
			Memory.paper(g,"electric")
			s.reply="对，电路。我工号西十七。单子给你压门口了，回头跟房东对一下。"
		"match":
			if g.has("pencil"):
				g.mark("qing")
				g.proof("reel","压带轮与半张频标","许青带来的旧零件，标签只剩 40。她在背面写，关了主灯再听。")
				Memory.paper(g,"reel")
				s.reply="还真是他的。这轮子你先拿去。听完给我来个电话，小满那儿我替你跑一趟。"
		"pencil":
			g.proof("teeth","咬过的铅笔","木头上一排小小的牙印。陆明排字时，另一截铅笔总别在袖口里。")
			s.reply="陆明的。他排字的时候就爱咬笔。小满笑他，连袖口里那半截都舍不得扔。"
			Memory.paper(g,"teeth")
		"drain":
			g.tension(13)
			s.reply="我只管电。工单先不给你盖了，省得回头又算我头上。"
			s.impression="工单上，四〇四那一栏被划掉了。"
		"decline":
			g.tension(3)
			if s.event=="guard":g.fx("guard_rail","door")
			else:
				s.reply={"meter":"也行。我拿回去。你家这张，下回查账再说。","wang":"那我给楼下小张留着。跑一天了，怪不容易的。",
					"repair":"成。你回头跟她说一声，我上来过了啊。","qing":"知道了。我再去别处问问。"}[s.event]
