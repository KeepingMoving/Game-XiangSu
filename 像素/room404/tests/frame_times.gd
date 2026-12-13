extends SceneTree
## Warm rendering samples for a real GPU. Use --disable-vsync. This does not extrapolate mobile performance.
var scene: Variant

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	scene = load("res://room404/main.tscn").instantiate()
	scene.save_path = ""
	root.add_child(scene)
	await _measure("menu")
	scene.game._enter(2,[3],{})
	scene._sync()
	await _measure("television")
	scene.game.friends = {"tv_ghost":true,"guanyu":true,"mirror_me":true}
	scene.game._enter(7,[],{})
	scene._sync()
	scene.player.position = Vector3(-1.61,0,-.52)
	scene.player.yaw = PI + 0.40
	scene.game.act("green")
	scene.game.act("breaker")
	for i in 3:
		scene.game.act("altar")
	scene._sync()
	await _measure("contract")
	scene.queue_free()
	for i in 8:
		await process_frame
	quit()

func _measure(stage: String) -> void:
	for i in 45:
		await process_frame
	var samples := PackedFloat64Array()
	var last := Time.get_ticks_usec()
	for i in 240:
		if stage=="contract" and i%90==0:
			scene.shards.burst(Vector3(0,1.6,1.9),240,Color.GOLD)
		await process_frame
		var tick := Time.get_ticks_usec()
		samples.append((tick-last)/1000.0)
		last = tick
	samples.sort()
	print("ROOM404 FRAME ",stage," n=240 median/p95/p99/max ms ",[samples[119],samples[227],samples[237],samples[239]])
