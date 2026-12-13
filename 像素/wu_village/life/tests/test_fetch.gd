extends "play_case.gd"
const Dog=preload("../activities/pond/dog.gd")
const Ledger=preload("../domain/diary.gd")
func exercise() -> void:
	var diary=Ledger.new("")
	var dog=Dog.new(diary)
	# 在下水途中从前方接到蔗，须沿原路上岸，不可从村口直接飞过水。
	dog.data.at=Vector3(8,0,4)
	dog.splash(1,Vector3(-24,0,47))
	for i in 12: dog.step(1.0/60,Vector3.ZERO)
	check(dog.grab(dog.data.at+dog.data.dir),"同帧仍可取蔗")
	var peak:=0.0
	var before: Vector3=dog.data.at
	for i in 600:
		dog.step(1.0/60,Vector3.ZERO)
		peak=maxf(peak,before.distance_to(dog.data.at))
		before=dog.data.at
	check(peak<0.31 and dog.data.owner=="hand","不能为跳水穿过全村 "+str(peak))
	dog=Dog.new(Ledger.new(""))
	dog.data.wait=0
	dog.data.at=Vector3(-32,0,35)
	dog.data.scent=Dog.BUCKET
	for i in 6: dog.step(1.0/60,Vector3.ZERO)
	dog.data.scent=Vector3.INF
	dog.step(1.0/60,Vector3.ZERO)
	check(not dog.data.sniff,"收走蔗梢立即恢复方向")
	dog.data.scent=dog.data.at+Vector3.BACK*4
	dog.step(0.25,Vector3.ZERO)
	check(dog.data.sniff,"闻到新的蔗梢")
	dog.data.scent=Vector3.INF
	dog.step(1.0/60,Vector3.ZERO)
	check(not dog.data.sniff,"闻到了又拿走，不能被旧目标牵走")
	dog.guard()
	check(not dog.splash(1,Dog.BUCKET) and dog.data.guard==60,"把风优先")
	finished=true
