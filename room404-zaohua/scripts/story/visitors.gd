extends RefCounted
## Voices, timing and consequences are bound to a round, never to a highlighted row.
const B:=preload("res://scripts/story/almanac.gd")
const Favors:=preload("res://scripts/story/favors.gd")
const Kit:=preload("res://scripts/story/story_kit.gd")
const Bag:=preload("res://scripts/lease/inventory.gd")
const EXTRA:={
	"meter":["抄表员老李","蓝布包夹着两张底单，老李按了按眼镜。","民四〇四，二一八八。商五〇四，八〇三一。两张单又钉一块儿了，帮我瞅一眼！",
		[["numbers","分开记","我屋里是民用表，商用那张另记。"],["decline","不代收","底单请您自己收好。"]]],
	"wang":["王阿姨","两手端着热碗。她身上是饺子馆的白围裙。","八个，不带韭菜。碗搁门垫上，别开门。说了收摊价，八毛就是八毛。",
		[["food","隔门道谢","谢谢姨，我等您下楼了再拿。"],["decline","婉谢","我吃过啦，给楼下留着吧。"]]],
	"guard":["红袖章","他没开口。黑板被举到猫眼前。","四栋夜巡　　户号自填　　禁止吸烟",
		[["register","登记","在黑板上填下四〇四。"],["cigs","递根华子","从门下递过去。",false],["decline","谢绝","在门内摇摇头。"]]],
	"repair":["赵师傅","帆布工作服，工单边缘磨得发白。","电路检修，C-17。配件袋放门口了。下水的活儿可别算我头上。",
		[["repair","核对后收件","把工单放到灯下。"],["decline","不代签","东西先搁在值班室。"]]],
	"qing":["许青","她把一截蓝铅笔贴近玻璃，断面朝上。","风衣袖口还藏着另一截。两边合得上，我就把东西给你。",
		[["match","对断面","用风衣里的铅笔芯对一对。",false],["fetch","等一下","我回衣柜翻一下风衣。"],["decline","暂不领","请把东西带回去。"]]]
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
	s.picked=-1
	s.reply=""
	s.monitor=false
	s.dialogue=""
	s.visit_time=0.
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
			if g.has("stolen"):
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
	s.visited=true
	if not s.reply:round_at(g,not was)
	else:display_reply(g)
	s.ringing=0.

static func available(g,need:String)->bool:
	match need:
		"":return true
		"clear":return g.s.circuits.altar and not g.s.cover and not g.s.veil and g.s.incense==3
		"lend":return Bag.has(g.s,"driver")
		"stamp":return g.s.seal>0 or Kit.available(g.s)
		"tool":return Kit.available(g.s)
		"sugar":return g.has("breakfast") or g.has("check_liu")
		"notch":return g.has("read6") or "aligned" in g.s.proof
		"smoke","tape":return Bag.has(g.s,need)
		_:return g.has(need)

static func round_at(g,fresh:bool)->void:
	var s:Dictionary=g.s
	var id:String=s.event
	if id not in g.dialogs:
		var extra:Array=EXTRA[id].duplicate(true)
		s.cue=extra[1]
		s.dialogue=extra[2]
		if id=="guard":extra[3][1][3]=Bag.has(s,"smoke")
		if id=="qing":extra[3][0][3]=g.has("pencil")
		g.show("talk",extra[0],s.dialogue,extra[3])
		if fresh and id!="guard":g.speak(id,s.dialogue,"door")
		return
	var d:Dictionary=g.dialogs[id]
	var rd:Dictionary=d.rounds[s.turn]
	var rows:Array=[]
	for i:int in rd.answers.size():
		var row:Dictionary=rd.answers[i]
		if available(g,row.get("requires","")):rows.append(["pick"+str(i),row.label,row.body])
	if id=="zhang" and s.turn==2 and not g.has("towel"):
		rows.push_front(["fetch","稍等","打个手势，退回屋里。"])
	s.cue=rd.cue
	s.dialogue=rd.line
	if id=="chen" and s.turn==2:
		if "milk" in s.proof:s.cue+="末笔上挑，和那张押条一样。"
		elif "stub" in s.proof:s.cue+="他的姓，和昨晚第三十八张单子里的一样。"
	if id=="copy" and s.turn==0 and ("return_stub" in s.proof or "loan" in s.proof):s.cue+="柄尾光秃秃的，没缠花布。"
	if id=="copy" and g.has("seen"):s.cue="他背到身后的左手，攥着一把红柄起子。"
	if id=="lu" and s.turn==3 and fresh:
		if not s.circuits.tv:
			if s.circuits.values().count(true)>=s.grid_limit:g.Room.toggle(g,"light")
			# The set wakes by itself. Only the dropped light breaker clicks.
			g.Room.toggle(g,"tv",false)
		s.channel=4
		g.fx("channel_cut","tv")
	if fresh:
		s.visit_time=float(d.times[s.turn])
		s.duration=s.visit_time
		s.picked=-1
		# Read the speaker before the decision clock starts. Reentering cannot buy more time.
		s.listening=clampf(s.dialogue.length()*.114,1.25,5.)
		s.log.append([s.visitor.name,s.dialogue])
		g.speak("landlady" if id=="lu" and s.turn==0 else d.actor,s.dialogue,"door")
	g.show("talk",s.visitor.name,s.dialogue,rows)
	s.duration=float(d.times[s.turn])

static func leave(g)->void:
	if g.s.delay>0.:return
	g.speak("","","stop")
	g.mode("room")
	g.fx("peephole_shift","door")

static func tick(g,dt:float)->void:
	var s:Dictionary=g.s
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
		if key=="zhang" and not g.has("linger"):
			g.mark("linger")
			s.visit_time+=20.
		leave(g)
		return
	if id=="next":
		s.reply=""
		s.turn+=1
		if key in g.dialogs and s.turn<g.dialogs[key].rounds.size():
			round_at(g,true)
		else:
			if key=="copy":g.mark("answered_copy");s.radio=0;s.radio_left=0.
			g.finish_event()
			Favors.on_return(g,key)
			if key=="nurse":s.trash="qr"
		return
	if key not in g.dialogs:
		extra_choice(g,id)
		display_reply(g)
		return
	var d:Dictionary=g.dialogs[key]
	var row:Dictionary=d.rounds[s.turn].answers[int(id.substr(4))]
	if not available(g,row.get("requires","")):return
	s.picked=index
	s.log.append(["我",row.body])
	if key=="liu" and s.turn==0 and id=="pick2":g.mark("rehearsal")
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
		"deposit","rest","seen","warn","check_1","check_liu","echo":g.mark(action)
		"breakfast":g.mark("breakfast")
		"loan","cigarette":
			Bag.spend(s,"driver" if action=="loan" else "smoke")
			g.mark(action)
			g.bond("elder")
			g.proof("loan","五〇四借条","借用电视柜物件，明早归还。五〇四，陈福来。纸包里还有片暖宝宝和一包面。起子柄上缠着半寸花布。")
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
				g.speak("tenant",lead)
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
			if s.seal>0:s.seal-=1
			elif not Kit.spend(s):return
			g.fx("seal_release","door")
		"copy":g.fx("paper_offer","door")
		"monitor":
			if s.circuits.tv:s.monitor=true
			else:s.reply="三台没电。我只听见两双脚踩着同一块地砖。"
	if action=="check_1":g.fx("dial_contact","phone")
	if action=="check_liu" and g.has("proofread"):s.cue="听筒那头有订书机的声音，三十七下，又单独一下。"
	if action=="seen":s.cue="他得意地亮出了左手，红柄起子一闪。"
	if action=="echo":g.mark("stolen")
	if action=="warn":
		s.f["towel"]=false
		g.proof("towel_tag","沾泥的小票","张强　尾号 7162。背面画着一只沾蓝的左手。\n毛巾裹着一包泡面放回门垫上了。")
		s.cue="他先擦干净了门框上的泥，才擦自己的脸。"
		g.bond("rider")
		if g.has("check_1"):g.award(15)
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

static func display_reply(g)->void:
	var s:Dictionary=g.s
	var d:Dictionary=g.dialogs.get(s.event,{})
	var last:bool=d.is_empty() or s.turn==d.rounds.size()-1
	if s.log.is_empty() or s.log.back()!=[s.visitor.name,s.reply]:s.log.append([s.visitor.name,s.reply])
	s.visit_time=0.
	g.show("response",s.visitor.name,s.reply,[["next","离开猫眼" if last else "接着听"]],"")
	if s.event!="guard":
		if s.event=="copy" and s.turn==3:
			s.radio_left=g.sheet.duration("station",B.CORRECTION)+.28
			g.speak("station",B.CORRECTION,"radio")
		else:g.speak(d.get("actor",s.event),s.reply,"door")

static func extra_choice(g,id:String)->void:
	var s:Dictionary=g.s
	s.cue=s.list[g.option(id)][2]
	if s.event!="guard":s.ask=s.cue
	s.log.append([s.visitor.name,s.body])
	s.reply="楼道里的脚步声渐渐远了。"
	match id:
		"numbers":
			g.mark("unsorted")
			s.reply="对喽！给你一张底单。别看我老，数字我记得清。"
		"food":
			s.offering=true
			s.reply="吃完把碗搁回门垫。底下那张小纸别沾了汤。"
			g.fx("bowl_drop","door")
		"register":
			g.bond("guard")
			g.fx("guard_board","door")
			s.reply="他点头，在四栋四层画了四个正方格。第五个，留在水箱旁边。"
		"cigs":
			if Bag.spend(s,"smoke"):
				g.award(17)
				s.fines+=50
				g.fx("guard_erase","door")
				s.reply="粉笔吱地一响。楼道禁烟，罚五十。"
		"repair":
			if "calendar" in s.done:
				g.proof("electric","检修工单 C-17","只修电路，不疏通下水。三路全断，香炉最后关。")
				s.reply="黄历上写了吧，宜修缮电路。修完了，今晚最后关香炉。"
		"match":
			if g.has("pencil"):
				g.mark("qing")
				g.proof("reel","压带轮与半张频标","许青带来的旧零件，标签只剩 40。她在背面写，关了主灯再听。")
				s.reply="断面合上了。你把录音听完，到墙机给我留一句，我替你捎给小满。"
	if id=="decline" and s.event=="guard":g.fx("guard_rail","door")
