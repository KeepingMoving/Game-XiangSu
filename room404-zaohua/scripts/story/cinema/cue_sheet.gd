extends RefCounted
## All clocks are local to one uninterrupted shot sequence. Keep line IDs
## paired with the cast sheet so we can time captions on the same takes.
const Mix:=preload("res://room404/audio/spatial_mix.gd")
const VOICES:=[
	[],
	[[6.,"cc_end10","我","我上楼挨家退单，先在第一行划掉“公用水箱”，写上“五〇四，陈福来”。"]],
	[[.85,"cc_end20","妈","地方还住得下吗？",Mix.PHONE],[4.05,"cc_end21","我","住得下。"],[10.3,"cc_end22","我","住不下这么多人。"]],
	[[4.1,"cc_end30","检查员","这水箱多高？"],[8.25,"cc_end31","陈叔","身高一米六八，八级钳工！"]],
	[[8.1,"cc_end40","我","家电金贵，押三个月，九百。"]],
	[[6.95,"cc_end50","我","二块四。楼下白面馒头八毛一个，还买得起三个。"]],
	[[.75,"cc_end60","我","收款联上是我的名字。底下一行，也是我的名字。"]],
	[[4.4,"cc_dad","孙小满","爸。"],[6.3,"cc_yes","孙建国","到。"]],
	[[3.,"cc_together","孙小满","四栋，点完了，一个都不少。",Mix.RADIO]],
	[[5.85,"cc_dumplings","陆明","姨！八个！"]]
]
# Short passages of silent business. Avoid putting the ending on the screen
# before the sound or the actor has had a chance to tell it.
const NOTES:=[
	[],[[.59,3.74,"王桂兰把九百块一张一张点给我。"],[3.89,5.79,"老关把账簿往我怀里一推。"]],
	[[5.28,9.99,"我攥着九百块，往下走了十二级台阶。"]],
	[[.54,3.56,"检查组在天台拉开了卷尺。"]],
	[[.38,3.3,"钥匙串坠在手里。"],[3.78,6.36,"新租客指着那张招租纸。月租明明只要三百。"]],
	[[.48,3.13,"押金一栏被划了道红线。"],[3.74,6.49,"楼道没人开门。她又贴起了招租纸。"]],
	[[5.82,8.68,"门边多了第六双旧鞋。"],[9.,11.47,"新来的小伙子弯下腰，似乎听见了什么。"]],
	[[.68,3.93,"孙建国低头数鞋。两双，四只。"]],
	[],[[1.16,5.36,"陆师傅快印的招牌终于扶正了。底下挂了块小牌子。"]]
]
const INSERTS:=[
	[[2.83,"radio_click",-8.],[5.38,"signal_drop",-12.],[7.2,"wet_step",-10.],[8.26,"wet_step",-9.],[9.25,"wet_step",-10.],
		[10.6,"notice_peel",-8.],[13.32,"distant_gate",-12.],[14.36,"curtain_pull",-8.],[15.49,"tube_snap",-6.],
		[17.51,"desk_iron",-12.],[25.32,"coin_change",-12.],[27.1,"clothes",-11.],[40.9,"hall_dark",-11.],
		[46.54,"search_desk",-9.],[48.39,"door_chain",-8.],[53.78,"inner_knock",-9.],[57.2,"clock_tick",-9.],[60.67,"answer_leaf",-8.]],
	[[3.8,"offer_rub",-4.],[4.6,"document_drop",-1.],[7.15,"pencil_sign",-5.],[8.45,"truth_pencil",-4.],[10.7,"door_handle",-5.]],
	[[.32,"clothes",-8.],[4.99,"take_paper_money",-9.],[9.11,"distant_gate",-11.],[12.96,"hang",-11.]],
	[[1.3,"vent_turn",-8.],[3.2,"spring_back",-6.],[6.45,"cabinet_slide",-3.],[10.89,"clothes",-6.]],
	[[1.05,"rental_keys",-5.],[2.05,"desk_iron",-8.],[4.5,"notice_read",-5.],[6.55,"carbon_drag",-2.],[10.92,"pencil_sign",-9.]],
	[[.9,"pencil_sign",-2.],[4.1,"document_drop",-3.],[6.7,"coin_change",-4.],[9.85,"desk_bowl",-6.],[10.06,"kitchen_sink",-13.]],
	[[2.6,"answer_leaf",-5.],[6.3,"terrazzo_step",-2.],[7.55,"door_handle",-3.],[8.1,"door_chain",-4.],[9.65,"clothes",-4.],[11.23,"hide_breath",-9.]],
	[[.8,"clothes",-13.],[1.5,"terrazzo_step",-13.],[2.2,"clothes",-14.],[2.9,"terrazzo_step",-12.]],
	[[1.3,"answer_leaf",-4.],[2.47,"cctv_relay",-8.],[7.15,"radio_click",-1.]],
	[[1.2,"desk_wood",-4.],[2.4,"guard_rail",-8.],[4.,"desk_bowl",-7.],[7.55,"bowl_drop",-9.]]
]

static func number(s:Dictionary)->int:
	if s.mode=="intro":return 0
	if s.mode=="film":return s.end_no if s.ep==0 else s.ep+6
	return -1

static func sound(index:int,was:float,now:float)->void:
	# Skip old transients on seeks. The current shot still receives its cues.
	var start:=maxf(was,now-.25)
	for line:Array in VOICES[index]:
		if start<line[0] and line[0]<=now:
			var lane:String=line[4] if line.size()>4 else Mix.VOICE
			AudioManager.speech.sequence("screening",[[line[1],lane]],96)
	for f:Array in INSERTS[index]:
		if start<f[0] and f[0]<=now:AudioManager.play_fx(f[1],Vector3.INF,f[2],"screening")
	if index==1 or index==2:
		for i:int in (9 if index==1 else 12):
			var on:float=.45+i*.35 if index==1 else 1.2+i*.63
			if start<on and on<=now:
				AudioManager.play_fx("answer_leaf" if index==1 else "corridor_step",Vector3.INF,-8.7+sin(i*2.74)*1.3,"screening")

static func caption(index:int,t:float,voices:Dictionary)->Array:
	for line:Array in VOICES[index]:
		var stop:float=line[0]+maxf(1.14,voices[line[1]][1]+.22)
		if t>=line[0] and t<stop:return [line[2],line[3],line[0],stop]
	for note:Array in NOTES[index]:
		if t>=note[0] and t<note[1]:return ["",note[2],note[0],note[1]]
	return []
