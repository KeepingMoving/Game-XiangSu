extends SceneTree
## Use --write-movie out.avi --fixed-fps 30, optionally -- --touch --shots=<directory>.
var stage: Variant
var shots := ""
var seen := {}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
	stage = load("res://room404/main.tscn").instantiate()
	stage.save_path = ""
	root.add_child(stage)
	if OS.get_cmdline_user_args().has("--touch") != stage.options.mobile:
		stage._action("toggle_mobile")
	for i in 15:
		await process_frame
	stage._action("start")
	var frames := 0
	while stage.tour and frames<1200:
		frames += 1
		await process_frame
		if not stage.tour:
			break
		var panel: Variant = stage.tour.overlay
		var label: String = stage.tour.shot
		if panel.shot_fraction>=.73 and not seen.has(label):
			seen[label] = true
			print("SHOT ",label," ",stage.tour.time)
			await _capture(label)
	if seen.size()!=7 or stage.game.panel!="play":
		push_error("录像中断")
		quit(1)
		return
	print("INTRO_SECONDS ",frames/30.)
	for i in 149:
		await process_frame
	await _capture("arrival")
	print("ROOM404 FOOTAGE PASS ",frames)
	stage.queue_free()
	for i in 3:
		await process_frame
	quit()

func _capture(label: String) -> void:
	if shots:
		await RenderingServer.frame_post_draw
		var file := shots.path_join(label+".png")
		if root.get_texture().get_image().save_png(file)!=OK:
			push_error("无法保存交房取证 " + file)
