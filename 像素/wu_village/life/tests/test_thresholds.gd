extends "play_case.gd"
## 每次只将旅客送到街侧，进、转、出都走真实键鼠、运动和物理。
const FRONT := {"N":Vector3.FORWARD,"E":Vector3.RIGHT,"S":Vector3.BACK,"W":Vector3.LEFT}

func turn() -> void:
	var at := root.get_visible_rect().get_center()
	mouse(at,true,MOUSE_BUTTON_RIGHT)
	var e := InputEventMouseMotion.new()
	e.relative = Vector2(PI/game.eye.sensitivity,0)
	e.position = at
	root.push_input(e,true)
	mouse(at,false,MOUSE_BUTTON_RIGHT)

func walk(steps: int) -> void:
	key(KEY_W,true)
	await ticks(steps)
	key(KEY_W,false)
	await ticks(2)

func exercise() -> void:
	await start_life()
	var rooms := 0
	var yards := 0
	for r: Dictionary in game.paths.address.values():
		var face: Vector3 = FRONT[r.face]
		var p := Vector3(r.entry_x,0,r.entry_z)
		var yaw := atan2(face.x,face.z)
		await go(p+face*1.32,yaw,0.17)
		await walk(39)
		var into: float = (p-game.feet).dot(face)
		check(into>1.65, "%s 进门 %s 深度 %.2f"%[r.id,game.feet,into])
		if into<=1.65: continue
		if r.planned_access=="室内": rooms+=1
		else: yards+=1
		var ray:=PhysicsRayQueryParameters3D.create(p-face*2.13+Vector3.UP*1.15,p-face*2.13+Vector3.UP*10,1)
		var room: bool = not game.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
		check(room==(r.planned_access=="室内"),r.id+" 屋顶或天井")
		tap(KEY_C)
		await ticks(2)
		check(game.eye.overview and game.sites.people.visitor.visible,r.id+" 敞开房顶")
		tap(KEY_C)
		await ticks(2)
		turn()
		await walk(39)
		var away: float = (game.feet-p).dot(face)
		check(away>0.83,"%s 出门 %s 深度 %.2f"%[r.id,game.feet,away])
		var center:=Vector3(r.x,0.86,r.z)
		ray.from=center
		ray.to=center-face*16.0
		check(not game.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(),r.id+" 后墙实体")
		print(r.id, " in=", snappedf(into,0.01)," out=", snappedf(away,0.01))
	check(rooms==45 and yards==11,"进屋 %d 进院 %d"%[rooms,yards])
	game.free()
	finished=true
