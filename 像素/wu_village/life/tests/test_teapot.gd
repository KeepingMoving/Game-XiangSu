extends "play_case.gd"
## 从主人的一侧端茶看向对面，茶具的几何轮廓不能切进脸或挡住旁边的杯口。
func exercise()->void:
	await start_life()
	var h=game.sites.home
	var d=game.diary
	for key in ["E01","E02","E03","E04","E08","E13"]: d.settle("event",key)
	for id in ["G07","G08","N04"]:
		d.meet(id,"见过")
		check(h.visit.invite(id),"请客 "+id)
	await go(Vector3(-14.38,0,12.43))
	h.ring()
	await ticks(163)
	check(h.present().size()==3,"三人留座")
	var kettle: MeshInstance3D=h.view.feast.Teaware
	var faces:=kettle.mesh.get_faces()
	var across: Node3D=h.seats.guest.G08
	var eyes: Node3D=across.find_child("Eyes",true,false)
	check(eyes!=null and absf(across.position.y)<0.05,"双脚着地")
	var blocked:=0
	for x in [-0.41,-0.28,-0.13,0.0,0.12]:
		var start:=Vector3(x,1.54,1.7)
		for offset in [Vector3.LEFT*0.085,Vector3.ZERO,Vector3.RIGHT*0.085]:
			var focus:=kettle.to_local(eyes.global_position+offset)
			for i in range(0,faces.size(),3):
				if Geometry3D.segment_intersects_triangle(start,focus,faces[i],faces[i+1],faces[i+2])!=null:
					blocked+=1
					break
	print("Table sight blockers ",blocked," of 15, eyes ",eyes.global_position)
	check(blocked==0,"对面的连轴不能被茶壶挡住")
	check(game.focus.accessible(game.feet,"home_tea"),"还是端得起茶杯")
	var pos: Vector3=game.focus.spots.table_G08.p
	check(pos.distance_to(eyes.global_position)<0.38,"席间谈话指向脸部")
	game.free()
	finished=true
