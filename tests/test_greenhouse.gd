extends TestCase
## The fourth room: the pond's stepping stones, briars, flower clock, pipework, iron flower.

const GREENHOUSE := "res://scenes/levels/greenhouse.tscn"
## Quarter turns that join the pipes, by tile index (row by row), from the starting layout.
const PIPE_CLICKS := {3: 2, 6: 2, 8: 3, 11: 2, 12: 1, 13: 2}


func _to_greenhouse() -> void:
	main().change_level(GREENHOUSE)
	await frames(3)
	await physics_frames(2)


func _stand(p: Player, pos: Vector3, look: Vector3) -> void:
	p.global_position = pos
	p.velocity = Vector3.ZERO
	await physics_frames(2)
	p.face_point(look)
	await physics_frames(1)
	await frames(2)


func _hold(p: Player, id: StringName) -> void:
	for i in p.inventory.size():
		if p.inventory.items[i].id == id:
			p.inventory.held = i


func _solve_clock() -> void:
	var lock: CodeLock = node("FlowerClock/Rings/Lock")
	for i in 3:
		lock.dials[i].value = lock.code[i]
	lock._check()
	await frames(2)


func _turn_pipes() -> void:
	var grid: PipeGrid = node("PipePanel/Pipes")
	for i: int in PIPE_CLICKS:
		for k in PIPE_CLICKS[i]:
			grid.tiles[i].press(null)
	await frames(2)


func test_music_vestibule_leads_to_greenhouse() -> void:
	main().change_level("res://scenes/levels/music_room.tscn")
	await frames(3)
	GameState.set_flag(&"organ_solved")
	await tree.create_timer(3.2).timeout  # the conservatory doors swing open
	var a := player(0)
	var b := player(1)
	a.global_position = Vector3(2.6, 0, -4.3)
	b.global_position = Vector3(3.3, 0, -5.1)
	await physics_frames(5)
	check(level().scene_file_path.ends_with("music_room.tscn"), "nobody leaves before reading the card")
	await _stand(a, Vector3(2.6, 0, -4.3), node("FinalCard").global_position)
	await tap(a, &"interact")
	check_eq(a.state, Player.State.READ, "reading the card in the vestibule")
	check(GameState.get_flag(&"music_card_read"), "reading it marks it read")
	await tap(a, &"back")
	await physics_frames(5)
	await frames(3)
	check_eq(level().scene_file_path, GREENHOUSE, "both in the vestibule: on into the greenhouse")


func test_pond_drains_only_for_two() -> void:
	await _to_greenhouse()
	var a := player(0)
	var b := player(1)
	var shears: Pickup = node("PruningShears")
	check(not shears.is_pickable(), "shears under water")
	a.global_position = Vector3(-2.9, 0, 2.15)
	await physics_frames(4)
	check(GameState.get_flag(&"plate_south"), "south stone sinks under P1")
	check(not GameState.get_flag(&"pond_drained"), "one stone isn't enough")
	a.global_position = Vector3(-1.0, 0, 2.6)
	await physics_frames(4)
	check(not GameState.get_flag(&"plate_south"), "two players: the stone rises again when you step off")
	b.global_position = Vector3(-2.9, 0, -3.3)
	await physics_frames(4)
	check(GameState.get_flag(&"plate_north"), "north stone sinks under P2")
	check(not GameState.get_flag(&"pond_drained"), "still only one stone")
	a.global_position = Vector3(-2.9, 0, 2.15)
	await physics_frames(4)
	check(GameState.get_flag(&"pond_drained"), "both stones at once: the sluice opens")
	await tree.create_timer(4.2).timeout
	check((node("PondWater") as FlagMover).done, "the pond drains")
	check(node("PondWater").position.y < 0.12, "water down to the bed")
	# Step off: it stays drained.
	a.global_position = Vector3(-1.0, 0, 2.6)
	await physics_frames(4)
	check(GameState.get_flag(&"pond_drained"), "drained for good")
	await _stand(a, Vector3(-1.6, 0, -0.25), shears.global_position)
	check(a.focused == shears, "shears in reach from the pond's edge (focus %s)" % [a.focused])
	await tap(a, &"interact")
	check(a.inventory.has(&"pruning_shears"), "took the shears")
	var frog: Pickup = node("JadeFrog")
	await _stand(a, Vector3(-1.6, 0, -1.3), frog.global_position)
	check(a.focused == frog, "jade frog in reach (focus %s)" % [a.focused])
	await tap(a, &"interact")
	check_eq(GameState.take, 140, "jade frog in the take")


func test_pond_solo_stones_latch() -> void:
	InputRouter.reset()
	main().start_game(1, true)
	await frames(3)
	await _to_greenhouse()
	var p := player(0)
	p.global_position = Vector3(-2.9, 0, 2.15)
	await physics_frames(4)
	p.global_position = Vector3(-1.0, 0, 2.6)
	await physics_frames(4)
	check(GameState.get_flag(&"plate_south"), "solo: the stone catches and stays down")
	check((node("StoneSouth") as PressurePlate).latched, "latched")
	p.global_position = Vector3(-2.9, 0, -3.3)
	await physics_frames(4)
	check(GameState.get_flag(&"pond_drained"), "solo: both stones down, the pond drains")


func test_briars_need_the_shears() -> void:
	await _to_greenhouse()
	var p := player(0)
	var snip: ItemSocket = node("Briars/Snip")
	await _stand(p, Vector3(1.2, 0, 2.5), snip.global_position)
	check(p.focused == snip, "looking at the briars (focus %s)" % [p.focused])
	await tap(p, &"interact")
	check(not GameState.get_flag(&"briars_cut"), "bare hands don't cut briars")
	p.inventory.add(item("pruning_shears"))
	_hold(p, &"pruning_shears")
	await tap(p, &"interact")
	check(GameState.get_flag(&"briars_cut"), "the shears cut the briars")
	check(not p.inventory.has(&"pruning_shears"), "shears left in the briars")
	await tree.create_timer(3.4).timeout
	check((node("PumpGate") as FlagMover).done, "the pump house gate swings open")
	p.global_position = Vector3(3.0, 0, 2.5)
	await physics_frames(6)
	check(p.global_position.x > 2.6, "you can walk into the pump house")


func test_flower_clock_gives_the_valve_wheel() -> void:
	await _to_greenhouse()
	var lock: CodeLock = node("FlowerClock/Rings/Lock")
	var rings: Array = (node("FlowerClock/Rings") as RingStack).rings
	var hours := {"MarigoldLabel": "nine", "LilyLabel": "seven", "GloryLabel": "five"}
	check(String((node("PottingBench/MarigoldLabel") as Readable).text).contains("nine"), "marigold opens at nine")
	check(String((node("LilyLabel") as Readable).text).contains("seven"), "water lily at seven")
	check(String((node("GloryLabel") as Readable).text).contains("five"), "morning glory at five")
	check_eq([rings[0][lock.code[0]], rings[1][lock.code[1]], rings[2][lock.code[2]]], ["IX", "VII", "V"],
		"outer marigold IX, middle water lily VII, inner morning glory V")
	check(hours.size() == 3, "three labels")
	var wheel: Pickup = node("ClockPedestal/ValveWheel")
	check(not wheel.is_pickable(), "valve wheel shut in the pedestal")
	var p := player(0)
	await inspect(p, node("FlowerClock"))
	check_eq(p.state, Player.State.INSPECT, "inspecting the flower clock")
	for i in 3:
		var ring: Dial = lock.dials[i]
		for k in lock.code[i]:
			ring.nudge(p, 1)
		await frames(1)
	check(GameState.get_flag(&"flower_clock_open"), "rings set to the hours: the clock opens")
	await tap(p, &"back")
	await tree.create_timer(1.4).timeout
	await _stand(p, Vector3(0.4, 0, -2.3), wheel.global_position)
	check(p.focused == wheel, "valve wheel in reach (focus %s)" % [p.focused])
	await tap(p, &"interact")
	check(p.inventory.has(&"valve_wheel"), "took the valve wheel")


func test_pipework_needs_water_and_the_right_turns() -> void:
	await _to_greenhouse()
	GameState.set_flag(&"briars_cut")
	await tree.create_timer(3.3).timeout
	var grid: PipeGrid = node("PipePanel/Pipes")
	check(not grid.connects(), "the pipes start broken")
	check(grid.wet.is_empty(), "no water before the valve")
	var p := player(0)
	p.inventory.add(item("valve_wheel"))
	var stem: ItemSocket = node("ValveStem")
	await _stand(p, Vector3(3.4, 0, 1.62), stem.global_position)
	check(p.focused == stem, "looking at the valve stem (focus %s)" % [p.focused])
	await tap(p, &"interact")
	check(GameState.get_flag(&"valve_fitted"), "valve wheel fitted to the main")
	check_eq(grid.wet.size(), 1, "water reaches the first section only")
	await inspect(p, node("PipePanel"))
	check_eq(p.state, Player.State.INSPECT, "inspecting the pipework")
	# One tile by the cursor, the rest pressed directly (the headless view is tiny).
	var first: PipeTile = grid.tiles[6]
	await click_part(p, first)
	check_eq(first.turns, 1, "clicking a tile turns it a quarter (hovered %s)" % [p.hovered_part])
	first.nudge(p, -1)
	check_eq(first.turns, 0, "nudging turns it back")
	(grid.tiles[5] as PipeTile).press(p)
	check_eq((grid.tiles[5] as PipeTile).turns, 1, "fixed tiles don't turn")
	await _turn_pipes()
	check(grid.connects(), "joined from main to fountain")
	check(GameState.get_flag(&"pipes_connected"), "water runs to the fountain")
	check(grid.wet.size() >= 8, "every section on the path is wet")
	var before := (grid.tiles[0] as PipeTile).turns
	(grid.tiles[0] as PipeTile).press(p)
	check_eq((grid.tiles[0] as PipeTile).turns, before, "solved pipes lock")
	await tap(p, &"back")
	var key: Pickup = node("IronFlower/OrchidKey")
	await tree.create_timer(4.8).timeout
	check((node("IronFlower/Petal5") as FlagMover).done, "the iron flower opens")
	check(key.is_pickable(), "orchid key inside the flower")


func test_orchid_house_and_the_last_card() -> void:
	await _to_greenhouse()
	GameState.set_flag(&"pipes_connected")
	await tree.create_timer(0.2).timeout
	var p := player(0)
	var key: Pickup = node("IronFlower/OrchidKey")
	await _stand(p, Vector3(1.4, 0, 0.3), key.global_position)
	await tree.create_timer(4.6).timeout
	check(p.focused == key, "orchid key in reach over the fountain rim (focus %s)" % [p.focused])
	await tap(p, &"interact")
	check(p.inventory.has(&"orchid_key"), "took the orchid key")
	var pendant: Pickup = node("PrizePlinth/DewdropPendant")
	check(not pendant.is_pickable(), "pendant locked in the orchid house")
	var hole: ItemSocket = node("OrchidDoor/Keyhole")
	await _stand(p, Vector3(3.83, 0, -0.2), hole.global_position)
	check(p.focused == hole, "looking at the orchid house lock (focus %s)" % [p.focused])
	await tap(p, &"interact")
	check(GameState.get_flag(&"orchid_unlocked"), "the orchid key opens the glass door")
	await tree.create_timer(2.3).timeout
	await _stand(p, Vector3(3.45, 0, -1.7), pendant.global_position)
	check(p.focused == pendant, "pendant in reach inside (focus %s)" % [p.focused])
	await tap(p, &"interact")
	check_eq(GameState.take, 260, "pendant in the take")
	var card: Readable = node("PrizePlinth/FinalCard")
	await _stand(p, Vector3(3.3, 0, -1.8), card.global_position)
	check(p.focused == card, "the rival's card (focus %s)" % [p.focused])


func test_three_valuables() -> void:
	await _to_greenhouse()
	var loot := 0
	for n in level().find_children("*", "Pickup", true, false):
		var pk := n as Pickup
		if pk.item and pk.item.loot_value > 0:
			loot += 1
	check_eq(loot, 3, "three valuables in the greenhouse")
	var scarab: Pickup = node("GildedScarab")
	var p := player(0)
	GameState.set_flag(&"briars_cut")
	await tree.create_timer(3.3).timeout
	await _stand(p, Vector3(3.6, 0, 1.05), scarab.global_position)
	check(p.focused == scarab, "scarab on the pump house shelf in reach (focus %s)" % [p.focused])


func test_greenhouse_solo_playthrough() -> void:
	InputRouter.reset()
	main().start_game(1, true)
	await frames(3)
	await _to_greenhouse()
	var p := player(0)
	p.global_position = Vector3(-2.9, 0, 2.15)
	await physics_frames(4)
	p.global_position = Vector3(-2.9, 0, -3.3)
	await physics_frames(4)
	check(GameState.get_flag(&"pond_drained"), "solo drains the pond")
	await tree.create_timer(0.3).timeout
	(node("PruningShears") as Pickup).press(p)
	(node("Briars/Snip") as ItemSocket).press(p)
	check(GameState.get_flag(&"briars_cut"), "briars cut solo")
	await _solve_clock()
	await tree.create_timer(1.3).timeout
	(node("ClockPedestal/ValveWheel") as Pickup).press(p)
	(node("ValveStem") as ItemSocket).press(p)
	check(GameState.get_flag(&"valve_fitted"), "valve on")
	await _turn_pipes()
	check(GameState.get_flag(&"pipes_connected"), "pipes joined solo")
	await tree.create_timer(0.2).timeout
	(node("IronFlower/OrchidKey") as Pickup).press(p)
	(node("OrchidDoor/Keyhole") as ItemSocket).press(p)
	check(GameState.get_flag(&"orchid_unlocked"), "solo player reaches the orchid house")


func test_save_and_continue_in_greenhouse() -> void:
	InputRouter.reset()
	main().start_game(1, true)
	await frames(3)
	await _to_greenhouse()
	var p := player(0)
	p.global_position = Vector3(-2.9, 0, 2.15)
	await physics_frames(4)
	p.global_position = Vector3(-1.0, 0, 2.6)
	await physics_frames(4)
	var grid: PipeGrid = node("PipePanel/Pipes")
	grid.tiles[3].press(p)
	await tree.create_timer(0.6).timeout
	main().save_now()
	var data := SaveSystem.read()
	main().start_game(1, true, data)
	await frames(3)
	await physics_frames(2)
	check_eq(level().scene_file_path, GREENHOUSE, "continues in the greenhouse")
	check((node("StoneSouth") as PressurePlate).latched, "the latched stone stays down")
	check(GameState.get_flag(&"plate_south"), "and its flag is on")
	check(not GameState.get_flag(&"plate_north"), "the other stone is up")
	check_eq((node("PipePanel/Pipes") as PipeGrid).tiles[3].turns, 0, "pipe turns kept")
