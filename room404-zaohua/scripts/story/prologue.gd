extends RefCounted
## Interval boundaries are in seconds and processed exactly once, even across dropped frames.
const CUTS:=[
	[0.,"rain","","","","street_air"],
	[0.49,"rain","孙小满","等一下！还少一个！","child",""],
	[3.44,"rain","扩音器","四楼齐了。下一个单元。","announcer",""],
	[5.65,"rain","","","","forfeit_stamp"],
	[6.,"lane","手机通知","周日 09:00 终面，请携带本地住址证明。","","keyboard"],
	[10.7,"tank","招租","幸福小区四栋 404。月租三百元，全城最低。","","distant_gate"],
	[16.,"sign","王桂兰","月租三百全城最低！可老房子家电金贵，得押三个月，九百块。","landlady","rental_keys"],
	[18.85,"button","王桂兰","月租三百全城最低！可老房子家电金贵，得押三个月，九百块。","","clothes"],
	[22.71,"landlady","王桂兰","试住七晚，半步别跨出这扇门，周日六点五十五验好房，九百块一分不少退你。","landlady",""],
	[29.81,"landlady","","","","debit"],
	[30.,"room","我","她替我缝紧了纽扣。剩下六寸白线，她绕了两圈，收进零钱袋。","","clothes"],
	[32.55,"paper","王桂兰","收押金，玖佰。","landlady","pencil_sign"],
	[34.23,"carbon","我","要是磕坏了什么，或者我中途反悔呢？","tenant","answer_leaf"],
	[37.26,"strip","王桂兰","那叫违约。押金不够赔的，缺什么，留什么。","landlady","fog_bead"],
	[41.61,"shoes","王桂兰","上一个赶着走，就留在这儿了。","landlady",""],
	[44.56,"coat","王桂兰","我说衣裳！瞧把你吓的。","landlady","search_coat"],
	[48.,"door","","","","audit_entry"],
	[49.5,"keys","我","钥匙环上空了一圈。","","rental_keys"],
	[50.87,"keys","我","阿姨，还少一把钥匙！","tenant",""],
	[54.2,"door","门外 · 我的声音","等一下。还少一个。","tenant","door_handle"],
	[58.,"turn_page","","","","calendar_flip"],
	[61.1,"turn_page","纸背","给下一位住户　　零四号收","","truth_pencil"]
]
const END:=65.

static func tick(g,prev:float,now:float)->void:
	if now>=END:g.skip();return
	var s:Dictionary=g.s
	for i:int in CUTS.size():
		var cut:Array=CUTS[i]
		if now<cut[0]:break
		if cut[0]>prev or (now==0. and i==0):
			s.intro_shot=cut[1]
			s.speaker=cut[2]
			s.caption=cut[3]
			s.mutter=80.
			if cut[4]:g.speak(cut[4],cut[3],"door" if cut[2]=="门外 · 我的声音" else "intro")
			if cut[5]:g.fx(cut[5])
			if cut[1]=="button":
				g.later(.38,"stitch")
				g.later(1.84,"stitch")
			if cut[1]=="carbon":g.later(.34,"carbon_drag","table")
			if cut[1]=="coat":g.later(2.01,"pencil_piece","coat")
			if cut[5]=="debit":
				s.balance=240
				s.deposit=90000
			g.revision+=1
		var end:float=CUTS[i+1][0] if i+1<CUTS.size() else END
		s.intro_t=clampf((now-cut[0])/(end-cut[0]),0.,1.)
