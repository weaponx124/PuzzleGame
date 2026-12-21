extends TestCase
## The fourth area, the courtyard round the glasshouse: the pond's stepping stones, the gnomes
## and the potting shed, the hedge maze and the pump house key, the marble maze, the marigold
## sprinklers, the briars, the flower clock (with its planting plan), the pipework's two outlets,
## the iron flower.

const GREENHOUSE := "res://scenes/levels/greenhouse.tscn"
## Quarter turns from the starting layout, by tile index (row by row): water out of pipe I (the
## marigold bed) or out of pipe II (the fountain). Never both at once.
const BEDS_CLICKS := {3: 2, 6: 2, 8: 1, 11: 2, 12: 1, 13: 2}
const FOUNTAIN_CLICKS := {1: 2, 3: 3, 6: 3, 8: 1, 13: 3, 14: 1}
const MAZE_SOLUTION := "SENWSESEN"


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


func _set_pipes(clicks: Dictionary) -> void:
	var grid: PipeGrid = node("PipePanel/Pipes")
	for i in grid.tiles.size():
		var t: PipeTile = grid.tiles[i]
		if t.fixed:
			continue
		var want: int = posmod(grid.rotations[i] + int(clicks.get(i, 0)), 4)
		while t.turns != want:
			t.press(null)
	await frames(2)


func _solve_maze() -> void:
	var maze: TiltMaze = node("MazeStand/MarbleMaze/Maze")
	for d in MAZE_SOLUTION:
		maze.tilt(d)
		await tree.create_timer(0.75).timeout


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
	await _stand(a, Vector3(-5.2, 0.0, 11.0), node("LilyLabel").global_position)
	await tap(a, &"interact")
	check(not a.reading_text.contains("two hours"), "the lily label can't be read under water")
	await tap(a, &"back")
	a.global_position = Vector3(-6.5, 0.0, 13.75)
	await physics_frames(4)
	check(GameState.get_flag(&"plate_south"), "south stone sinks under P1")
	check(not GameState.get_flag(&"pond_drained"), "one stone isn't enough")
	a.global_position = Vector3(-1.0, 0, 2.6)
	await physics_frames(4)
	check(not GameState.get_flag(&"plate_south"), "two players: the stone rises again when you step off")
	b.global_position = Vector3(-6.5, 0.0, 8.3)
	await physics_frames(4)
	check(GameState.get_flag(&"plate_north"), "north stone sinks under P2")
	check(not GameState.get_flag(&"pond_drained"), "still only one stone")
	a.global_position = Vector3(-6.5, 0.0, 13.75)
	await physics_frames(4)
	check(GameState.get_flag(&"pond_drained"), "both stones at once: the sluice opens")
	await tree.create_timer(4.2).timeout
	check((node("PondWater") as FlagMover).done, "the pond drains")
	check(node("PondWater").position.y < 0.12, "water down to the bed")
	# Step off: it stays drained.
	a.global_position = Vector3(-1.0, 0, 2.6)
	await physics_frames(4)
	check(GameState.get_flag(&"pond_drained"), "drained for good")
	var lily: Readable = node("LilyLabel")
	await _stand(a, Vector3(-5.2, 0.0, 11.0), lily.global_position)
	check(a.focused == lily, "the water lily's label on the pond bed (focus %s)" % [a.focused])
	await tap(a, &"interact")
	check(a.reading_text.contains("two hours before the marigold"), "readable once the pond is drained")
	await tap(a, &"back")
	await _stand(a, Vector3(-5.2, 0.0, 11.35), shears.global_position)
	check(a.focused == shears, "shears in reach from the pond's edge (focus %s)" % [a.focused])
	await tap(a, &"interact")
	check(a.inventory.has(&"pruning_shears"), "took the shears")
	var frog: Pickup = node("JadeFrog")
	await _stand(a, Vector3(-5.2, 0.0, 10.3), frog.global_position)
	check(a.focused == frog, "jade frog in reach (focus %s)" % [a.focused])
	await tap(a, &"interact")
	check_eq(GameState.take, 140, "jade frog in the take")


func test_pond_wrong_stones() -> void:
	await _to_greenhouse()
	var a := player(0)
	var b := player(1)
	check(String(node("SluicePlaque").text).contains("sooner have for"), "the plaque's riddle")
	a.global_position = Vector3(-6.5, 0.0, 13.75)  # the frog
	b.global_position = Vector3(-8.6, 0.0, 11.0)  # the heron: he'd eat the frog
	await physics_frames(4)
	check(GameState.get_flag(&"plate_west"), "the heron's stone sinks")
	check(not GameState.get_flag(&"pond_drained"), "frog and heron: no")
	b.global_position = Vector3(-4.4, 0.0, 11.0)  # the fish
	await physics_frames(4)
	check(not GameState.get_flag(&"pond_drained"), "frog and fish: no")
	b.global_position = Vector3(-6.5, 0.0, 8.3)  # the dragonfly: his supper
	await physics_frames(4)
	check(GameState.get_flag(&"pond_drained"), "frog and dragonfly: the sluice opens")


func test_pond_solo_wrong_stone_resets() -> void:
	InputRouter.reset()
	main().start_game(1, true)
	await frames(3)
	await _to_greenhouse()
	var p := player(0)
	p.global_position = Vector3(-6.5, 0.0, 13.75)
	await physics_frames(4)
	p.global_position = Vector3(-8.6, 0.0, 11.0)
	await physics_frames(4)
	check(not (node("StoneSouth") as PressurePlate).latched, "the heron's stone lets the frog's spring back up")
	check(not (node("StoneWest") as PressurePlate).latched, "wrong stones never latch")
	p.global_position = Vector3(-1.0, 0, 2.6)
	await physics_frames(4)
	check(not GameState.get_flag(&"plate_west"), "and rises when you step off")


func test_pond_solo_stones_latch() -> void:
	InputRouter.reset()
	main().start_game(1, true)
	await frames(3)
	await _to_greenhouse()
	var p := player(0)
	p.global_position = Vector3(-6.5, 0.0, 13.75)
	await physics_frames(4)
	p.global_position = Vector3(-1.0, 0, 2.6)
	await physics_frames(4)
	check(GameState.get_flag(&"plate_south"), "solo: the stone catches and stays down")
	check((node("StoneSouth") as PressurePlate).latched, "latched")
	p.global_position = Vector3(-6.5, 0.0, 8.3)
	await physics_frames(4)
	check(GameState.get_flag(&"pond_drained"), "solo: both stones down, the pond drains")


## Swat every shoot that's up until the game is won (or `limit` seconds pass).
func _swat_shoots(p: Player, game: WhackGame, limit := 20.0) -> void:
	var t := 0.0
	while game.running and t < limit:
		for s in game.targets:
			if s.up:
				s.press(p)
		await tree.create_timer(0.1).timeout
		t += 0.1


func test_briars_whack_game() -> void:
	await _to_greenhouse()
	var p := player(0)
	var glory: Readable = node("GloryLabel")
	var snip: WhackStart = node("Briars/Snip")
	var game: WhackGame = node("Briars/Thrash")
	check_eq(game.targets.size(), 9, "nine shoots on the trellis")
	await _stand(p, Vector3(1.55, 0, -2.75), snip.global_position)
	check(p.focused == snip, "looking at the briars on the trellis (focus %s)" % [p.focused])
	await tap(p, &"interact")
	check(not game.running, "bare hands don't start it")
	p.inventory.add(item("pruning_shears"))
	_hold(p, &"pruning_shears")
	await tap(p, &"interact")
	check(game.running, "the shears snip the stem: the briars thrash")
	# A shoot can be swatted on foot.
	game.time_scale = 0.01
	var shoot: WhackTarget = node("Briars/Thrash/Shoot2")
	shoot.pop(5.0)
	await tree.create_timer(0.3).timeout
	await _stand(p, Vector3(1.55, 0, -2.75), shoot.get_node("Hitbox").global_position)
	check(p.focused == shoot, "a shoot in reach on foot (focus %s)" % [p.focused])
	await tap(p, &"interact")
	check_eq(game.hits, 1, "swatted")
	check(not shoot.up, "it ducks back")
	game.time_scale = 3.0
	await _swat_shoots(p, game)
	check(GameState.get_flag(&"briars_cut"), "eight shoots: the briars give up")
	check(not p.inventory.has(&"pruning_shears"), "the shears stay in the briars")
	check(not snip.is_pickable(), "nothing more to snip")
	await tree.create_timer(1.8).timeout
	await _stand(p, Vector3(1.45, 0, -2.85), glory.global_position)
	check(p.focused == glory, "the morning glory's label, uncovered (focus %s)" % [p.focused])
	await tap(p, &"interact")
	check(p.reading_text.contains("cock-crow"), "morning glory opens at cock-crow")


func test_briars_grow_back_if_too_slow() -> void:
	await _to_greenhouse()
	var p := player(0)
	var snip: WhackStart = node("Briars/Snip")
	var game: WhackGame = node("Briars/Thrash")
	game.time_limit = 0.6
	p.inventory.add(item("pruning_shears"))
	_hold(p, &"pruning_shears")
	snip.press(p)
	check(game.running, "started")
	await tree.create_timer(1.2).timeout
	check(not game.running, "time's up")
	check(not GameState.get_flag(&"briars_cut"), "the briars grow back")
	check(p.message.contains("grow back"), "told so: " + p.message)
	check(p.inventory.has(&"pruning_shears"), "keep the shears to try again")
	check(snip.is_pickable(), "the stem can be snipped again")
	game.time_limit = 25.0
	snip.press(p)
	check(game.running, "second go")


func test_glory_label_hidden_until_cut() -> void:
	await _to_greenhouse()
	var p := player(0)
	(node("GloryLabel") as Readable).interact(p)
	check_eq(p.state, Player.State.READ, "you can try to read it")
	check(not p.reading_text.contains("cock-crow"), "but the briars hide the hour")
	check(GameState.journal.filter(func(e: Dictionary) -> bool: return String(e.get("text", "")).contains("Ipomoea")).is_empty(),
		"nothing in the journal")


func test_pump_house_locked_until_the_maze_key() -> void:
	await _to_greenhouse()
	var p := player(0)
	await _walk_east_into_pump_house(p)
	check(p.global_position.x < 2.3, "the pump house gate is shut (x %.2f)" % p.global_position.x)
	var key: Pickup = node("Courtyard/HedgeMaze/Cherub/PumpKey")
	check(key.is_pickable(), "the key waits with the cherub in the middle of the maze")
	await walk_to(p, key, 0.7, 0.0)
	check(p.focused == key, "the key in the cherub's hands is in reach (focus %s)" % [p.focused])
	await tap(p, &"interact")
	check(p.inventory.has(&"pump_key"), "took the pump house key")
	_hold(p, &"pump_key")
	var lock: ItemSocket = node("PumpLock")
	await walk_to(p, lock, 0.7, 0.0)
	check(p.focused == lock, "looking at the pump house lock (focus %s)" % [p.focused])
	await tap(p, &"interact")
	check(GameState.get_flag(&"pump_unlocked"), "the key opens the gate")
	await tree.create_timer(1.3).timeout
	await _walk_east_into_pump_house(p)
	check(p.global_position.x > 2.6, "now you can walk into the pump house (x %.2f)" % p.global_position.x)


func _walk_east_into_pump_house(p: Player) -> void:
	p.global_position = Vector3(1.0, 0, 2.5)
	p.velocity = Vector3.ZERO
	await physics_frames(2)
	p.face_point(Vector3(6.0, 1.6, 2.5))
	p.input.v_move = Vector2(0, 1)
	await tree.create_timer(1.0).timeout
	p.input.v_move = Vector2.ZERO
	await physics_frames(2)


func test_gnomes_open_the_shed() -> void:
	await _to_greenhouse()
	var gnomes: SwivelSet = node("Courtyard/Gnomes")
	check_eq(gnomes.swivels.size(), 3, "three gnomes")
	check(not gnomes.is_solved(), "none of them minded at first")
	var door: FlagMover = node("Courtyard/ShedDoor")
	var p := player(0)
	for g in gnomes.swivels:
		check(not g.is_right(), "%s starts facing the wrong way" % g.name)
		await walk_to(p, g, 1.1, 0.7)
		check(p.focused == g, "%s is in focus (focus %s)" % [g.name, p.focused])
		var guard := 0
		while not g.is_right() and guard < 8:
			await tap(p, &"interact")
			await tree.create_timer(0.3).timeout
			guard += 1
		check(g.is_right(), "clicking turns %s round to face its thing" % g.name)
	check(GameState.get_flag(&"gnomes_minded"), "all three right: the shed unlatches")
	var fisher: Swivel = node("Courtyard/Gnomes/Fisher")
	var was := fisher.step
	fisher.press(p)
	check_eq(fisher.step, was, "minded gnomes stay put")
	await tree.create_timer(2.2).timeout
	check(door.done, "the shed door swings open")
	await walk_to(p, node("PlantingPlan"), 0.8, 0.0)
	check(p.focused == node("PlantingPlan"), "the planting plan hangs inside (focus %s)" % [p.focused])


func test_gnomes_face_what_the_rhyme_says() -> void:
	await _to_greenhouse()
	var sun: DirectionalLight3D = node("Sun")
	var shadow := -sun.global_basis.z  # the way the light travels, so the way shadows fall
	var vane: Node3D = node("Courtyard/Gazebo/Weathervane")
	var g: Swivel
	for nm: String in ["Fisher", "Reader", "Sleepy"]:
		g = node("Courtyard/Gnomes/" + nm)
		g.step = g.target
		var face: Vector3 = (g.get_node("Turn") as Node3D).global_basis.z
		var want: Vector3
		match nm:
			"Fisher": want = (node("Pond") as Node3D).global_position - g.global_position
			"Reader": want = shadow
			_: want = g.global_position - vane.global_position
		face.y = 0.0
		want.y = 0.0
		check(rad_to_deg(face.angle_to(want)) < 25.0, ("%s at its target: pond / along its shadow / back to the "
			+ "cockerel (%.0f degrees off)") % [nm, rad_to_deg(face.angle_to(want))])


func test_marble_maze() -> void:
	await _to_greenhouse()
	var maze: TiltMaze = node("MazeStand/MarbleMaze/Maze")
	var rose: Pickup = node("MazeStand/Drawer/SprinklerRose")
	check(not rose.is_pickable(), "rose shut in the drawer")
	check_eq(maze.marble_cell, Vector2i(1, 1), "marble at the start")
	check_eq(maze.slide_end(Vector2i(1, 1), Vector2i(1, 0)), Vector2i(2, 1), "rolls until a wall")
	var p := player(0)
	await inspect(p, node("MazeStand/MarbleMaze"))
	check_eq(p.state, Player.State.INSPECT, "inspecting the marble maze")
	var knob: TiltKnob = node("MazeStand/MarbleMaze/KnobS")
	await click_part(p, knob)
	await tree.create_timer(0.8).timeout
	check(maze.marble_cell != Vector2i(1, 1), "clicking the near knob rolls the marble toward you (hovered %s)" % [p.hovered_part])
	(node("MazeStand/MarbleMaze/KnobR") as TiltKnob).press(p)
	check_eq(maze.marble_cell, Vector2i(1, 1), "the copper knob starts again")
	# A wrong tilt doesn't spoil it; nudging a knob tilts too.
	(node("MazeStand/MarbleMaze/KnobW") as TiltKnob).nudge(p, 1)
	await tree.create_timer(0.4).timeout
	check_eq(maze.marble_cell, Vector2i(1, 1), "tilting into a wall goes nowhere")
	await _solve_maze()
	check(maze.is_solved, "the marble drops into the hole")
	check(GameState.get_flag(&"maze_solved"), "maze solved")
	check(not maze.tilt("N"), "solved: the knobs do nothing")
	await tap(p, &"back")
	await tree.create_timer(2.0).timeout
	check((node("MazeStand/Drawer") as FlagMover).done, "the drawer slides open")
	await _stand(p, Vector3(-1.3, 0, 2.75), rose.global_position)
	check(p.focused == rose, "sprinkler rose in reach (focus %s)" % [p.focused])
	await tap(p, &"interact")
	check(p.inventory.has(&"sprinkler_rose"), "took the sprinkler rose")


func test_sprinklers_wash_the_marigold_label() -> void:
	await _to_greenhouse()
	var p := player(0)
	var label: Readable = node("MarigoldBed/MarigoldLabel")
	label.interact(p)
	check(not p.reading_text.contains("four hours"), "the marigold label is caked in mud")
	await tap(p, &"back")
	var sock: ItemSocket = node("MarigoldBed/Socket")
	p.inventory.add(item("sprinkler_rose"))
	_hold(p, &"sprinkler_rose")
	await _stand(p, Vector3(-2.6, 0, 1.2), sock.global_position)
	check(p.focused == sock, "looking at the standpipe (focus %s)" % [p.focused])
	await tap(p, &"interact")
	check(GameState.get_flag(&"rose_fitted"), "rose screwed onto the standpipe")
	check(not GameState.get_flag(&"beds_flowing"), "no water to the bed yet")
	await _set_pipes(FOUNTAIN_CLICKS)
	check(GameState.get_flag(&"fountain_flowing"), "pipe II runs: a trickle at the fountain")
	check(not GameState.get_flag(&"pipes_connected"), "but only a trickle: the valve is still off")
	check(not GameState.get_flag(&"beds_watered"), "the wrong pipe for the beds")
	await _set_pipes(BEDS_CLICKS)
	check(not GameState.get_flag(&"fountain_flowing"), "the fountain's trickle stops")
	check(GameState.get_flag(&"beds_flowing"), "pipe I runs to the marigold bed")
	check(GameState.get_flag(&"beds_watered"), "rose and water: the sprinkler sprays")
	await tree.create_timer(3.6).timeout
	check((node("MarigoldBed/Mud") as FlagMover).done, "the mud washes off")
	label.interact(p)
	check(p.reading_text.contains("four hours after the morning glory"), "pot marigold: four hours after the glory")
	await tap(p, &"back")
	await _set_pipes({})
	check(not GameState.get_flag(&"beds_flowing"), "turn the pipes away and the bed's water stops")
	check(GameState.get_flag(&"beds_watered"), "but the label stays clean")


func test_beds_without_the_rose_just_dribble() -> void:
	await _to_greenhouse()
	await _set_pipes(BEDS_CLICKS)
	check(GameState.get_flag(&"beds_flowing"), "water to the bed")
	await tree.create_timer(1.2).timeout
	check((node("MarigoldBed/Dribble") as FlagMover).done, "a dribble from the bare standpipe")
	check(not GameState.get_flag(&"beds_watered"), "no rose, no sprinkler")
	await _set_pipes({})
	await tree.create_timer(0.8).timeout
	check(not (node("MarigoldBed/Dribble") as FlagMover).done, "the dribble stops with the water")


func test_flower_clock_gives_the_valve_wheel() -> void:
	await _to_greenhouse()
	var lock: CodeLock = node("FlowerClock/Rings/Lock")
	var rings: Array = (node("FlowerClock/Rings") as RingStack).rings
	# No label gives a plain hour: they chain from cock-crow, and the almanac says when that is.
	check(String((node("MarigoldBed/MarigoldLabel") as Readable).text).contains("four hours after the morning glory"), "marigold: glory + 4")
	check(String((node("LilyLabel") as Readable).text).contains("two hours before the marigold"), "water lily: marigold - 2")
	check(String((node("GloryLabel") as Readable).text).contains("cock-crow"), "morning glory at cock-crow")
	check(String((node("PottingBench/Almanac") as Readable).text).contains("crows at five"), "the almanac anchors cock-crow")
	for path in ["MarigoldBed/MarigoldLabel", "LilyLabel", "GloryLabel"]:
		check(not String((node(path) as Readable).text).contains("o'clock"), "%s gives no plain hour" % path)
	check_eq([rings[0][lock.code[0]], rings[1][lock.code[1]], rings[2][lock.code[2]]], ["V", "IX", "VII"],
		"by the planting plan: outer morning glory V, middle marigold IX, inner water lily VII")
	check(not level().has_node("FlowerClock/Key"), "the clock itself doesn't say which flower is which")
	check(String((node("PlantingPlan") as Inspectable).clue_text).contains("purple"), "the planting plan paints them")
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


func test_pipework_needs_full_pressure() -> void:
	await _to_greenhouse()
	var grid: PipeGrid = node("PipePanel/Pipes")
	check(not grid.connects(), "the pipes start broken")
	check(not grid.wet.is_empty(), "a trickle runs from the start")
	check(not GameState.get_flag(&"beds_flowing") and not GameState.get_flag(&"fountain_flowing"),
		"out of neither pipe at first")
	var p := player(0)
	await inspect(p, node("PipePanel"))
	check_eq(p.state, Player.State.INSPECT, "inspecting the pipework")
	var first: PipeTile = grid.tiles[6]
	await click_part(p, first)
	check_eq(first.turns, 1, "clicking a tile turns it a quarter (hovered %s)" % [p.hovered_part])
	first.nudge(p, -1)
	check_eq(first.turns, 0, "nudging turns it back")
	(grid.tiles[5] as PipeTile).press(p)
	check_eq((grid.tiles[5] as PipeTile).turns, 1, "fixed tiles don't turn")
	await _set_pipes(FOUNTAIN_CLICKS)
	check(grid.connects(), "joined from main to II")
	check(not GameState.get_flag(&"pipes_connected"), "a trickle won't fill the fountain")
	await tap(p, &"back")
	await tree.create_timer(1.2).timeout
	check((node("FeedPipe/Trickle") as FlagMover).done, "a trickle from the fountain spout")
	p.inventory.add(item("valve_wheel"))
	_hold(p, &"valve_wheel")
	var stem: ItemSocket = node("ValveStem")
	await _stand(p, Vector3(3.4, 0, 1.62), stem.global_position)
	check(p.focused == stem, "looking at the valve stem (focus %s)" % [p.focused])
	await tap(p, &"interact")
	check(GameState.get_flag(&"valve_fitted"), "valve wheel fitted: full pressure")
	check(GameState.get_flag(&"pipes_connected"), "full pressure through II: the fountain fills")
	var before := (grid.tiles[6] as PipeTile).turns
	(grid.tiles[6] as PipeTile).press(p)
	check_eq((grid.tiles[6] as PipeTile).turns, before, "solved pipes lock")
	var key: Pickup = node("IronFlower/OrchidKey")
	await tree.create_timer(4.8).timeout
	check((node("IronFlower/Petal5") as FlagMover).done, "the iron flower opens")
	check(key.is_pickable(), "orchid key inside the flower")


func test_valve_first_then_route() -> void:
	await _to_greenhouse()
	GameState.set_flag(&"valve_fitted")
	await frames(2)
	await _set_pipes(BEDS_CLICKS)
	check(not GameState.get_flag(&"pipes_connected"), "pipe I isn't the fountain")
	await _set_pipes(FOUNTAIN_CLICKS)
	check(GameState.get_flag(&"pipes_connected"), "routed to II with the valve on: solved")


func test_orchid_house_and_the_last_card() -> void:
	await _to_greenhouse()
	GameState.set_flag(&"pipes_connected")
	await tree.create_timer(0.2).timeout
	var p := player(0)
	var key: Pickup = node("IronFlower/OrchidKey")
	await _stand(p, Vector3(1.2, 0.0, 12.0), key.global_position)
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
	await _stand(p, Vector3(3.6, 0, 1.05), scarab.global_position)
	check(p.focused == scarab, "scarab on the pump house shelf in reach (focus %s)" % [p.focused])


func test_greenhouse_solo_playthrough() -> void:
	InputRouter.reset()
	main().start_game(1, true)
	await frames(3)
	await _to_greenhouse()
	var p := player(0)
	p.global_position = Vector3(-6.5, 0.0, 13.75)
	await physics_frames(4)
	p.global_position = Vector3(-6.5, 0.0, 8.3)
	await physics_frames(4)
	check(GameState.get_flag(&"pond_drained"), "solo drains the pond")
	await tree.create_timer(0.3).timeout
	(node("PruningShears") as Pickup).press(p)
	var thrash: WhackGame = node("Briars/Thrash")
	_hold(p, &"pruning_shears")
	(node("Briars/Snip") as WhackStart).press(p)
	check(thrash.running, "solo: the briars thrash")
	thrash.time_scale = 3.0
	await _swat_shoots(p, thrash)
	check(GameState.get_flag(&"briars_cut"), "briars cut solo")
	(node("Courtyard/HedgeMaze/Cherub/PumpKey") as Pickup).press(p)
	(node("PumpLock") as ItemSocket).press(p)
	check(GameState.get_flag(&"pump_unlocked"), "solo: the maze key opens the pump house")
	await _solve_maze()
	await tree.create_timer(1.9).timeout
	(node("MazeStand/Drawer/SprinklerRose") as Pickup).press(p)
	(node("MarigoldBed/Socket") as ItemSocket).press(p)
	await _set_pipes(BEDS_CLICKS)
	check(GameState.get_flag(&"beds_watered"), "solo: the marigold bed sprays")
	await _solve_clock()
	await tree.create_timer(1.3).timeout
	(node("ClockPedestal/ValveWheel") as Pickup).press(p)
	(node("ValveStem") as ItemSocket).press(p)
	check(GameState.get_flag(&"valve_fitted"), "valve on")
	await _set_pipes(FOUNTAIN_CLICKS)
	check(GameState.get_flag(&"pipes_connected"), "pipes joined to the fountain solo")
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
	p.global_position = Vector3(-6.5, 0.0, 13.75)
	await physics_frames(4)
	p.global_position = Vector3(-1.0, 0, 2.6)
	await physics_frames(4)
	var grid: PipeGrid = node("PipePanel/Pipes")
	grid.tiles[3].press(p)
	(node("MazeStand/MarbleMaze/Maze") as TiltMaze).tilt("S")
	await tree.create_timer(0.8).timeout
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
	check_eq((node("MazeStand/MarbleMaze/Maze") as TiltMaze).marble_cell, Vector2i(1, 2), "the marble stays put")
