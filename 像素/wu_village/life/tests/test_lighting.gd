extends "play_case.gd"

func exercise() -> void:
	await start_life("")
	if not "light" in game:
		check(false,"No light cycle")
		game.free()
		return
	var sun = game.street.get_node("MorningLight")
	var light = game.light
	check(light.lamps.size()>=6 and light.leaves.size()>=16,"Practical lights and leaves")
	var before: Vector3 = sun.rotation
	var c: Color = sun.light_color
	await go(Vector3(25,0,-16.8))
	await ticks(16)
	check(light.steam[4].visible and light.coals.visible,"Kitchen warmth")
	var rise: Vector3 = light.steam[4].position
	game.guide.pause()
	await ticks(22)
	check(light.steam[4].position==rise,"Freeze when paused")
	game.ui.dismiss()
	await ticks(22)
	check(light.steam[4].position!=rise,"Steam in motion")
	game.diary.advance(900)
	await ticks(7)
	check(before.distance_to(sun.rotation)>0.5 and c!=sun.light_color,"Noon cool sun")
	var noon: float = sun.light_energy
	game.diary.advance(1010)
	await ticks(16)
	check(sun.light_energy<noon*0.43 and light.lamps.kitchen_lamp.light_energy>0.8,"Warm lanterns after dusk")
	await go(Vector3(-30,0,43))
	check(light.pond.visible and light.lamps.pond_lamp.visible,"Water effects")
	game.free()
	finished = true
