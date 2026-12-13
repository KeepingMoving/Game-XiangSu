extends "play_case.gd"

func exercise() -> void:
	var prep=load("res://wu_village/life/activities/home/prep.gd").new({})
	var data=prep.data
	data.kit="cloth"
	prep.turn("reel")
	check(prep.step(2.0,true,true,false,true,true)=="H03","外部阴影也能放映")
	check(not "牵线搭桥" in prep.stamps("H03") and not "心里有数" in prep.stamps("H03"),"站在光里不凭空增加伙伴和道具")
	prep.turn("drape")
	check("心里有数" in prep.stamps("H03"),"亲手挡光")
	prep.reset()
	data.kit="leaf"
	data.given=true
	data.date="x"
	data.passed={"uid":"x","leaf":true,"cat":true,"miss":false}
	check(not "反悔大师" in prep.stamps("H04") and "牵线搭桥" in prep.stamps("H04"),"没有落空证据无反悔章")
	data.passed.miss=true
	check("反悔大师" in prep.stamps("H04"),"救回原件")
	data.passed.uid="y"
	check(prep.stamps("H04").is_empty(),"别的物件不算")
	data.passed.uid="x"
	data.passed.leaf=false
	check(not "牵线搭桥" in prep.stamps("H04"),"少一个伙伴")
	finished=true
