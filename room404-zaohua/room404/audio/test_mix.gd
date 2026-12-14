extends SceneTree
## Inspect real player gains with a fixed mixing clock, independent of audio hardware.
const Soundscape := preload("res://room404/audio/soundscape.gd")
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		push_error("404 mix " + reason)


func _run() -> void:
	var sound := Soundscape.new()
	root.add_child(sound)
	if DisplayServer.get_name() == "headless":
		sound._load_streams()
	sound.set_process(false)
	var game := {"panel":"play", "boss":0, "power":true, "events":[3], "timer":5.0}
	var settings := {"sound":0.8, "music":0.0, "voice":0.85}
	sound.update_mix(game, settings)
	sound.cue("paper", 0.0)
	var paper := sound._voices[sound._cursor]
	var tv := sound._tv.volume_linear
	_check(is_equal_approx(paper.volume_linear, 0.8) and tv > 0.0, "baseline")
	sound.say("vip")
	sound._process(0.01)
	var attack := paper.volume_linear
	_check(attack > 0.4 and attack < 0.8, "smooth attack")
	sound._process(0.08)
	var reduced := paper.volume_linear
	_check(reduced > 0.1 and reduced < 0.4, "paper overlaps dialogue")
	_check(sound._tv.volume_linear < tv * 0.6, "TV interference")
	sound.cue("thud", 0.0, Vector3.ZERO)
	var thud := sound._sources[sound._positional]
	_check(thud.volume_linear < 0.4 and thud.max_db < -6.0, "nearby impact")
	sound.cue("alarm", 0.0)
	var alarm := sound._voices[sound._cursor]
	_check(alarm.volume_linear > reduced and alarm.volume_linear < 0.7, "audible countdown")
	sound.pause_effects(true)
	sound._process(0.5)
	sound.pause_effects(false)
	_check(is_equal_approx(paper.volume_linear, reduced), "gain jump on resume")
	settings.sound = 0.4
	sound.update_mix(game, settings)
	_check(is_equal_approx(paper.volume_linear, reduced * 0.5), "slider lost attenuation")
	settings.voice = 0.0
	sound.update_mix(game, settings)
	sound._process(0.05)
	_check(paper.volume_linear > reduced * 0.5 and paper.volume_linear < 0.4, "smooth release")
	sound._process(0.4)
	_check(is_equal_approx(paper.volume_linear, 0.4), "recovery after voice mute")
	sound.set_intro(true)
	settings.voice = 0.85
	sound.update_mix(game, settings)
	sound.say("rent")
	sound.cue("door", 0.0)
	var door := sound._voices[sound._cursor]
	_check(door.volume_linear < 0.2, "intro door on first syllable")
	settings.sound = 0.0
	sound.update_mix(game, settings)
	_check(sound._active.is_empty() and is_zero_approx(sound._tv.volume_linear), "effects mute")
	_check(not sound.speech.actor.is_empty() and is_equal_approx(sound.speech.volume_linear, 0.85),
			"effects mute changed speech")
	sound.set_intro(false)
	sound.queue_free()
	for i in 10:
		OS.delay_msec(10)
		await process_frame
	if failures == 0:
		print("ROOM404 MIX PASS | dialogue, 3D, TV, countdown, pause, sliders, intro")
	quit(1 if failures else 0)
