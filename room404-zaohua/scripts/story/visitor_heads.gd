extends RefCounted
## The ward and the print shop have distinct silhouettes, even when the CCTV
## feed is too small for facial features. Eyes and jaw follow the same rig.
const M:=preload("res://room404/world/model.gd")

static func build(parent:M,ward:bool)->void:
	var h:M=parent.joint("Head",Vector3(0,1.403,.01))
	var eyes:M=h.joint("Eyes",Vector3(.0,1.573,.191))
	var jaw:M=h.joint("Jaw",Vector3(.0,1.457,.195))
	var skin:="ceb89f" if ward else "f2bd91"
	var shade:="a89180" if ward else "be795a"
	var light:="dfd4ba" if ward else "ffdbb5"
	var shade2:="ae907e" if ward else "df885f"
	var hair:="211d28" if ward else "39212a"
	var strand:="3b3340" if ward else "63383b"
	# Step down from temples through cheekbones to the tip of the jaw.
	h.b(0,1.637,-.004,.332,.227,.326,skin)
	h.b(.0,1.584,.046,.345,.136,.289,skin)
	for i:int in 8:
		var width:float=[.327,.315,.29,.27,.236,.213,.18,.126][i]
		var depth:=.302-.006*i
		h.b(.0,1.529-.0174*i,.037+i*.002,width,.024,depth,skin if i<7 else shade)
	h.b(0.,1.482,.169,.184,.095,.052,skin)
	h.b(0.,1.425,.154,.119,.037,.074,skin)
	h.b(0.,1.511,.197,.043,.023,.041,skin)
	h.b(.004,1.534,.195,.021,.056,.023,light)
	h.b(.002,1.505,.218,.03,.014,.016,light)
	h.b(0.,1.493,.199,.037,.009,.017,shade)
	h.b(.0,1.462,.2,.09,.023,.015,"451e27")
	h.b(.0,1.47,.212,.082,.011,.009,"874449" if ward else "b4484b")
	h.b(.0,1.464,.212,.063,.005,.01,"f6dfcb")
	jaw.b(.0,1.44,.198,.091,.029,.011,skin)
	jaw.b(.0,1.453,.21,.081,.012,.019,"aa6162" if ward else "c95952")
	jaw.b(.0,1.454,.223,.04,.005,.007,"ef9883")
	for sign_x:float in [-1.,1.]:
		var x:=.078*sign_x
		h.b(.166*sign_x,1.54,.056,.045,.077,.049,shade)
		h.b(.164*sign_x,1.537,.08,.037,.059,.024,skin)
		h.b(.14*sign_x,1.522,.171,.028,.066,.039,shade,0,sign_x*-13.)
		h.b(.112*sign_x,1.517,.19,.065,.021,.016,shade2)
		h.b(.127*sign_x,1.526,.205,.029,.01,.003,light)
		h.b(.061*sign_x,1.449,.185,.023,.033,.023,light)
		h.b(.02*sign_x,1.5,.208,.018,.009,.012,shade)
		h.b(.045*sign_x,1.465,.206,.019,.009,.01,"612b33",0,sign_x*6.)
		h.b(x,1.592,.192,.101,.03,.015,shade)
		h.b(x,1.539,.195,.087,.015,.011,"936c61" if ward else "d69675")
		h.b(x,1.619,.194,.085,.014,.018,hair,0,sign_x*(-5. if ward else 8.))
		h.b(.125*sign_x,1.615,.194,.034,.008,.014,strand,0,sign_x*-17.)
		eyes.b(x,1.57,.203,.088,.044,.013,"ede2ca" if ward else "fff3df")
		eyes.b(x,1.593,.21,.102,.015,.018,"241920",0,sign_x*3.)
		eyes.b(.124*sign_x,1.591,.213,.028,.01,.017,"231724",0,sign_x*26.)
		eyes.b(.131*sign_x,1.599,.214,.018,.008,.015,"231724",0,sign_x*42.)
		eyes.b(.119*sign_x,1.567,.212,.01,.034,.009,"5c3939",0,sign_x*-4.)
		eyes.b(.08*sign_x,1.548,.211,.066,.006,.012,"6d4447")
		eyes.b(.075*sign_x,1.572,.216,.045,.045,.015,"302023")
		eyes.b(.075*sign_x,1.556,.226,.033,.011,.011,"625347" if ward else "95644c")
		eyes.b(.075*sign_x-.008,1.579,.228,.012,.012,.007,"fff8e4")
		eyes.b(.075*sign_x+.009,1.563,.23,.005,.005,.005,"d1c6ac")
		# Close hair around the ear, without passing in front of the eyebrows.
		h.b(.173*sign_x,1.622,-.011,.067,.199,.309,hair)
		h.b(.169*sign_x,1.623,.152,.044,.162,.064,hair,0,sign_x*8.)
		h.b(.161*sign_x,1.584,.179,.021,.139,.029,strand,0,-sign_x*8.)
		if ward:
			h.b(.174*sign_x,1.52,.141,.019,.125,.021,hair,0,sign_x*11.)
			h.b(.155*sign_x,1.483,.131,.015,.058,.015,strand,0,-sign_x*17.)
		else:
			# Round wire rims and the returned half of a blue pencil.
			for j:int in 14:
				var a:=TAU*j/14.
				h.b(x+.069*cos(a),1.569+.057*sin(a),.242,.033,.007,.008,"b98c59",M.BRASS,90.+rad_to_deg(a))
			h.b(.009*sign_x,1.578,.24,.023,.009,.013,"b98c59",M.BRASS)
			h.b(.148*sign_x,1.578,.19,.012,.012,.109,"af885f",M.BRASS)
			h.b(.119*sign_x,1.602,.247,.023,.006,.004,"f4e7cd",0,-sign_x*38.)
			h.b(.179*sign_x,1.484,.087,.061,.272,.146,hair,0,sign_x*3.)
			h.b(.195*sign_x,1.42,.082,.052,.179,.128,strand,0,-sign_x*21.)
			h.b(.154*sign_x,1.37,.098,.094,.055,.129,hair,0,-sign_x*13.)
	h.b(0,1.742,-.026,.389,.144,.368,hair)
	h.b(0,1.603,-.122,.38,.249,.171,hair)
	h.b(0.,1.813,-.013,.323,.072,.304,hair)
	for i:int in 10:
		var x:float=-.176+i*.038
		var sweep:=x+.036 if ward else .092-x
		var edge:=1.688-.044*absf(sin(10.6*sweep))+.011*cos(4.57*i)
		h.b(x,edge+.063,.169+.021*sin(.32*i),.049,.133,.063,hair,0,(-24. if ward else 22.)*signf(sweep))
		h.b(x+.011,edge+.02,.2,.018,.053,.022,strand,0,(-21. if ward else 22.)*signf(sweep))
	if ward:
		h.b(-.012,1.73,-.217,.248,.215,.143,hair)
		# Folded cloth, teal piping and the hospital's cotton-leaf insignia.
		h.b(.0,1.817,.072,.31,.133,.188,"e3e4d8",0,-5.)
		h.b(.0,1.817,.219,.395,.096,.057,"e1e3d6",M.PLAID,-5.)
		h.b(.0,1.789,.251,.391,.018,.013,"347783",0,-5.)
		h.b(-.012,1.852,.24,.343,.041,.052,"f6f2db",0,-5.)
		for side:float in [-1.,1.]:
			h.b(.019*side,1.83,.259,.018,.034,.009,"467e82",0,side*-42.)
		h.b(.027,1.563,.204,.009,.017,.007,"8b7975")
		h.b(.125,1.484,.177,.014,.057,.028,"585453")
	else:
		h.b(.052,1.651,-.164,.431,.328,.189,hair)
		h.b(.164,1.666,.211,.129,.014,.018,"4b8eac",M.ENAMEL,34.)
		h.b(.103,1.625,.216,.023,.013,.012,"d5bb89",M.WOOD,34.)
		h.b(-.115,1.497,.2,.009,.008,.012,"77362d")
	eyes.flush()
	jaw.flush()
	h.flush()
