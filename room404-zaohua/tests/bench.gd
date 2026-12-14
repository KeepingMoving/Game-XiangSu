extends "res://tests/inspection.gd"
## Native renderer only. Wall-clock samples include rendering and presentation.
## Use --fixed-fps 60 --disable-vsync for the same simulation path on both settings.
const WARM:=54
const N:=180

func run()->void:
	print("BENCH=0.5.0 screen=",get_window().size," mobile=",mobile," low=",RuleNotebook.options.low)
	gs.director.rng.seed=47
	gs.new_run()
	await sample("room")
	gs.take("thermos")
	look(Vector3(2.14,.03,-.39),Vector3(3.78,1.34,-.4))
	await sample("reflection")
	gs.begin_night(5)
	PowerGridManager.toggle("altar")
	PowerGridManager.toggle("tv")
	gs.knock({"id":4,"fake":true,"variant":0})
	gs.open_door()
	gs.action("ask_2")
	if not s.monitor:gs.action("monitor")
	assert(s.panel=="peek" and s.monitor)
	await sample("interview")
	gs.home()
	gs.new_run()
	s.friends=["tv","bed","elder","mirror","altar","wang","liu","guard"]
	gs.begin_night(7)
	gs.open_door()
	await sample("hall")
	assert(s.panel=="boss")
	var target:Node=game.arena
	for k:int in 8:target.fire("boss_meter")
	look(Vector3(.83,.01,1.33),Vector3(-4.,1.44,1.4))
	assert(target.phase==2)
	await sample("pursuit")
	assert(s.panel=="boss")
	gs.home()
	await frames(3)
	print("BENCH COMPLETE")

func sample(key:String)->void:
	var path:=folder.path_join("bench_"+key+("_m" if mobile else "")+".csv")
	var row:=FileAccess.open(path,FileAccess.WRITE)
	assert(row)
	row.store_csv_line(PackedStringArray(["frame","us","draws","primitives","objects"]))
	await frames(WARM)
	var panel:String=s.panel
	var stamps:PackedInt64Array=[]
	var calls:PackedInt32Array=[]
	var geometry:PackedInt32Array=[]
	var objects:PackedInt32Array=[]
	var t:=Time.get_ticks_usec()
	for i:int in N:
		if key=="reflection":
			look(Vector3(2.14,.006,-.39+.67*sin(i*.038)),Vector3(3.78,1.34,-.4))
		if key=="room":
			game.player.yaw=sin(i*.032)*1.196
			game.player.look(Vector2.ZERO,1.)
		await get_tree().process_frame
		var mark:=Time.get_ticks_usec()
		stamps.append(mark-t)
		t=mark
		calls.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		geometry.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
		objects.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)))
	assert(panel==s.panel,key+" changed during test")
	for i:int in N:
		row.store_csv_line(PackedStringArray([str(i),str(stamps[i]),str(calls[i]),str(geometry[i]),str(objects[i])]))
	row.close()
	stamps.sort()
	print("%s N=%d p50=%.2fms p95=%.2fms p99=%.2fms max=%.2fms draws<=%d primitives<=%d"%[
		key,N,stamps[N>>1]/1000.,stamps[ceili(.95*N)-1]/1000.,stamps[ceili(.99*N)-1]/1000.,stamps[N-1]/1000.,Array(calls).max(),Array(geometry).max()])
