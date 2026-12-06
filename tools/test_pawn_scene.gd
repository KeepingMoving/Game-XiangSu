extends SceneTree

const Scene := preload("res://pawn/main.tscn")
var game
var failures := 0
var checks := 0
var profile := ""

func _initialize() -> void:
	exercise.call_deferred()

func expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

# Approach a landmark from a clear standing position, face it and use the normal E handler.
func visit(id: String) -> void:
	var target: Vector3 = game.island.ticket_position(id)
	for side in [Vector3.BACK, Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD]:
		var pos: Vector3 = target + side * 1.75
		game.player.position = Vector3(pos.x, 0.12, pos.z)
		game.player.look_at(Vector3(target.x, 0.12, target.z))
		await physics_frame
		if game._nearby() == id:
			var press := InputEventKey.new()
			press.physical_keycode = KEY_E
			press.pressed = true
			game._unhandled_input(press)
			return
	expect(false, "Landmark cannot be selected via E: " + id)

func exercise() -> void:
	profile = "user://pawn-scene-test-%d.cfg" % Time.get_ticks_usec()
	game = Scene.instantiate()
	game.profile_path = profile
	root.add_child(game)
	await process_frame
	expect(game.overlay.cover.visible, "The default scene must open the ticket counter.")
	game.overlay.embark.emit()
	await physics_frame
	expect(game.run.active and game.player.camera_node().current, "Signing the ticket must enter first person.")
	game.player.set_physics_process(false)
	game.ram.set_physics_process(false)
	var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
	var back_wall := PhysicsRayQueryParameters3D.create(Vector3(-8.25,1.55,-4.5), Vector3(-8.25,1.55,-2.9), 1)
	var shed_roof := PhysicsRayQueryParameters3D.create(Vector3(-8.25,4,-2.4), Vector3(-8.25,1.2,-2.4), 1)
	expect(not space.intersect_ray(back_wall).is_empty(), "The solid back of the stamp shed must block movement and gaze.")
	expect(not space.intersect_ray(shed_roof).is_empty(), "The stamp shed roof must shelter the player.")
	await visit("exit")
	expect(game.run.active and not game.run.dock_open, "Cannot return before the stamp.")
	await visit("stamp")
	await visit("dock")
	expect(game.run.dock_open, "The stamp must open the dock.")
	await visit("bell")
	expect(game.run.bell_value() == 3, "A sealed bell is worth three.")
	await visit("exit")
	expect(not game.run.active and game.run.wallet == 3 and not game.run.ever_cleared, "Ordinary return must deposit once.")
	game.overlay.back_to_shop.emit()
	game.overlay.reroll.emit()
	game.overlay.embark.emit()
	await physics_frame
	game.player.set_physics_process(false)
	game.ram.set_physics_process(false)
	await visit("upgrade")
	game.overlay.choose_upgrade.emit("glow")
	game._toggle_lamp()
	game._toggle_lamp()
	expect(game.afterglow > 0, "Glow mod must keep the traces after extinction.")
	await visit("stamp")
	await visit("name")
	await visit("contract")
	expect(game.run.ever_cleared and not game.run.dock_open, "The contract must persist without opening the dock.")
	expect(game.waypoint == "dock", "A signed contract with a loose stamp must point to the stamp desk.")
	game._on_focus_lost()
	expect(game.mode == game.Mode.PAUSED and not game.ram.is_physics_processing(), "Losing focus must freeze danger.")
	game.overlay.resume_run.emit()
	await visit("bell")
	game._ring()
	expect(game.run.bell_value() == 1, "Unsealing the bell reduces its settlement value.")
	game._finish(false)
	expect(game.run.wallet == 3 and game.run.ever_cleared, "Falling preserves clear and drops current cargo.")
	game.queue_free()
	await process_frame
	# Let the audio driver finish releasing the just-stopped short cues.
	await create_timer(0.45).timeout
	DirAccess.remove_absolute(ProjectSettings.globalize_path(profile))
	print("PAWN_SCENE_CHECK checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
