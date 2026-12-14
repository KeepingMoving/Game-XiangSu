extends RefCounted
## A fixed-step test can return home and finish between two real mixer buffers.
## Release the scene and let pending AudioStreamPlayback handles retire before quitting.
static func release(scene:Node)->void:
	var tree:=scene.get_tree()
	scene.queue_free()
	await tree.process_frame
	var until:=Time.get_ticks_usec()+maxi(90000,roundi(4.e6*AudioServer.get_time_to_next_mix()))
	while Time.get_ticks_usec()<until:
		OS.delay_usec(1500)
		await tree.process_frame
