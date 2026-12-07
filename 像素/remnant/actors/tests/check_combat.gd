extends SceneTree

## Headless fixture with real physics, meshes, ray casts and both camera modes.
const Walker := preload("res://remnant/actors/walker.gd")
const Sentinel := preload("res://remnant/actors/sentinel.gd")

var failed := 0
var scene := Node3D.new()
var hunter := Walker.new()
var dummy := Sentinel.new()
var rages := 0
var defeated := 0
var noises := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.add_child(scene)
	var floor_body := StaticBody3D.new()
	var floor_collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(45.0, 1.0, 45.0)
	floor_collision.shape = box
	floor_body.position.y = -0.5
	floor_body.add_child(floor_collision)
	scene.add_child(floor_body)
	scene.add_child(hunter)
	hunter.noise_emitted.connect(func(_point, _power): noises += 1)
	dummy.kind = "puppet"
	dummy.target = hunter
	dummy.position = Vector3(0, 0, -4.0)
	scene.add_child(dummy)
	for i in 4:
		await physics_frame
	_check(hunter.camera.current and not hunter.third_person, "first person camera")
	var ray := hunter.target_ray(10)
	_check(ray.get("collider") == dummy, "ray hits visible puppet")
	hunter.call("_shoot")
	_check(dummy.hp < dummy.max_hp and hunter.ammo == 11 and noises == 1, "hitscan, ammo and sound")
	hunter.fire_relic()
	_check(dummy.hp == 0, "brooch cone damages target")
	var evt := InputEventKey.new()
	evt.physical_keycode = KEY_V
	evt.pressed = true
	hunter.call("_unhandled_input", evt)
	_check(hunter.third_person and hunter.camera.position.length() > 1.0, "third person offset")
	hunter.take_hit(12)
	_check(hunter.hp == 88, "walker damage")
	hunter.supply()
	_check(hunter.hp == 100 and hunter.reserve == 72, "field supply")
	var guard := Sentinel.new()
	guard.kind = "guard"
	guard.target = hunter
	guard.position = Vector3(3.0, 0, -4.0)
	guard.rotation.y = PI
	scene.add_child(guard)
	guard.receive_strike(20, guard.aim_point(), "shot")
	_check(guard.hp == guard.max_hp - 6, "guard facing blocks regular shots")
	guard.receive_strike(20, guard.aim_point(), "relic")
	guard.receive_strike(20, guard.aim_point(), "shot")
	_check(guard.hp == guard.max_hp - 46, "relic opens guard counterattack window")
	var dog := Sentinel.new()
	dog.kind = "dog"
	dog.target = hunter
	dog.position = Vector3(10, 0, -7)
	scene.add_child(dog)
	dog.hear_noise(hunter.global_position, 2)
	_check(not dog.is_alerted, "distant footsteps")
	dog.hear_noise(hunter.global_position, 22)
	_check(dog.is_alerted, "distant loud shot")
	var boss := Sentinel.new()
	boss.kind = "boss"
	boss.target = hunter
	boss.position = Vector3(0, 0, -11)
	scene.add_child(boss)
	boss.rage_started.connect(func(): rages += 1)
	boss.defeated.connect(func(_kind): defeated += 1)
	boss.take_hit(50)
	_check(boss.hp == boss.max_hp, "dormant altar boss")
	boss.set_awake(true)
	boss.take_hit(135)
	boss.take_hit(3)
	_check(boss.enraged and rages == 1, "rage fires once")
	boss.take_hit(999)
	_check(defeated == 1, "one defeat event")
	print("Combat fixture: %d failure(s)." % failed)
	scene.queue_free()
	await process_frame
	quit(1 if failed > 0 else 0)


func _check(value: bool, label: String) -> void:
	if not value:
		failed += 1
		push_error("Combat fixture: " + label)
