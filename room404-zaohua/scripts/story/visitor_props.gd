extends RefCounted
## Props that are evidence in the new lease. +Z points towards the peephole.
const M:=preload("res://room404/world/model.gd")
const INK:="233644"
const PAPER:="efe4cb"
const BLUE:="3e6b8a"

static func dress(m:M,id:int,fake:bool)->bool:
	match id:
		1:
			for i:int in 15:
				m.b(.15*sin(i*3.4),.811+.017*i,.169,.055,.042,.012,"5b3a27",M.PAINT,16.*i)
			m.b(.154,1.193,.479,.13,.075,.016,PAPER)
			m.label("7162",.154,1.193,.491,.036,INK)
			return false
		2:
			if not fake:
				m.b(.201,1.137,.392,.185,.253,.015,PAPER,0,-8)
				m.label("借 条\n504\n陈福来",.207,1.137,.406,.043,INK).rotation.z=-.14
			else:
				m.b(.288,1.031,-.231,.057,.232,.054,"9e2518",M.ENAMEL)
				m.b(.288,1.264,-.231,.018,.241,.019,"b59889",M.STEEL)
			return false
		3:
			m.b(-.014,1.08,.401,.324,.271,.027,PAPER)
			m.label("民　2188\n商　8031",-.014,1.08,.419,.051,BLUE)
			return false
		4:
			m.b(.0,1.032,.173,.376,.537,.051,"e7d9bf",M.PLAID)
			return false
		5:
			if fake:return false
			for side:float in [-1.,1.]:
				m.post(Vector3(.22*side,1.078,.331),Vector3(.111*side,.988,.305),.022,PAPER)
			m.b(0,.858,.31,.365,.297,.188,"d7dba8",M.PLAID)
			m.b(-.051,.975,.28,.212,.161,.195,"f3e8d1")
			m.b(.114,1.093,.412,.137,.256,.011,PAPER,0,-9.)
			m.label("超市\n23:20",.116,1.124,.421,.034,INK).rotation.z=-.157
			for i:int in 4:m.b(.101,1.064-i*.017,.422,.088,.006,.005,"8e806a",0,-9.)
		6:
			m.b(0,1.083,.397,.534,.383,.041,"694627",M.WOOD)
			m.b(0,1.083,.424,.492,.345,.026,"21362f")
			m.label("四栋夜巡\n本人登记\n楼道禁烟",.0,1.08,.442,.069,"eeeacf")
			m.b(.196,.997,.458,.081,.016,.02,PAPER,0,-12.)
			m.b(.287,1.22,.03,.177,.129,.212,"c9311e",0,7.)
		7:
			m.b(.196,1.191,.382,.184,.178,.024,PAPER)
			m.label("检修\nC-17",.196,1.191,.401,.044,INK)
			return false
		8:
			m.b(-.112,1.08,.38,.274,.224,.025,PAPER,0,8)
			m.label("急 件\n03",-.112,1.08,.399,.062,BLUE).rotation.z=.14
			m.post(Vector3(.16,1.045,.39),Vector3(.263,1.256,.411),.021,"4a71b3")
			m.b(.211,1.295,.158,.063,.122,.05,"b8946e")
		9:
			m.b(.117,1.186,.197,.171,.11,.022,BLUE)
			m.b(.117,1.185,.212,.162,.101,.019,"fff3de")
			m.b(.117,1.246,.207,.037,.025,.032,"998e7d",M.STEEL)
			for i:int in 8:
				var h:=.056+.06*absf(sin(3.78*i))
				m.b(-.205+.056*i,.786-h*.5,.139,.052,h,.043,"263e3b",M.WATER)
				m.b(-.21+.056*i,.786-h-.04,.139,.018,.029,.017,"142120")
		10:
			m.b(0,1.273,.17,.488,.114,.051,"356875",M.PLAID)
			m.b(.165,1.115,.199,.096,.31,.059,"295674",M.PLAID,8)
			m.b(-.208,1.19,.37,.03,.141,.039,"3658a5",M.ENAMEL,-12)
			m.b(-.224,1.266,.37,.013,.022,.021,"8c7948")
			m.b(.222,1.161,.387,.145,.14,.025,PAPER)
			m.label("40",.222,1.161,.402,.071,"20419a")
		_:return false
	return true
