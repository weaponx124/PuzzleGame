extends TestCase
## The second room: ring lock, spyglass and telescope, keypad safe, mirrors, tiles.


func _to_gadget() -> void:
	main().change_level("res://scenes/levels/gadget_room.tscn")
	await frames(3)
	await physics_frames(2)


func _aim_ring(p: Player, ring: int) -> void:
	var rs: RingStack = node("RingCabinet/Rings")
	var r := rs.outer_radius - ring * rs.ring_width - rs.ring_width * 0.5
	p.view.snap_camera()
	p.cursor = p.view.camera.unproject_position(rs.to_global(Vector3(0, r, 0.02)))
	await frames(2)


func test_ring_lock_spells_owl() -> void:
	await _to_gadget()
	var p := player(0)
	var lock: CodeLock = node("RingCabinet/Rings/Lock")
	await inspect(p, node("RingCabinet"))
	check(not (node("RingCabinet/BrassTube") as Pickup).is_pickable(), "tube locked away")
	for i in 3:
		await _aim_ring(p, i)
		check(p.hovered_part == lock.dials[i], "cursor picks ring %d (got %s)" % [i + 1, p.hovered_part])
		for n in lock.code[i]:
			await tap(p, &"nudge_right")
	await frames(2)
	var word := ""
	for d in lock.dials:
		word += d.symbols[d.value]
	check_eq(word, "OWL", "rings read OWL")
	check(GameState.get_flag(&"rings_open"), "ring lock opens")
	check((node("RingCabinet/BrassTube") as Pickup).is_pickable(), "tube can be taken")


func test_telescope_needs_spyglass_then_zooms() -> void:
	await _to_gadget()
	var p := player(0)
	var scope: Inspectable = node("TelescopeView")
	check(not scope.can_interact(p), "telescope locked without a spyglass")
	p.inventory.add(item("spyglass"))
	await walk_to(p, node("Cradle"), 0.9)
	await tap(p, &"interact")
	check(GameState.get_flag(&"telescope_ready"), "spyglass set in the cradle (focus %s)" % [p.focused])
	check(p.inventory.is_empty(), "spyglass used up")
	await physics_frames(2)
	await tap(p, &"interact")
	check(p.inspecting == scope, "looking through the telescope")
	p.view.snap_camera()
	check(absf(p.view.camera.fov - 3.0) < 0.01, "telescope zooms in")
	check(GameState.journal.any(func(e: Dictionary) -> bool: return "1867" in String(e.text)), "plaque reading noted")
	await tap(p, &"back")
	await tree.create_timer(0.5).timeout
	check(absf(p.view.camera.fov - 70.0) < 0.5, "zoom resets")


func test_keypad_code_opens_safe_and_lamp() -> void:
	await _to_gadget()
	var p := player(0)
	var pad: Keypad = node("SafePanel/Keypad")
	await inspect(p, node("SafePanel"))
	for k in ["1", "2", "3", "4"]:
		await click_part(p, pad.get_node("Key_" + k))
	await click_part(p, pad.get_node("Key_enter"))
	check(not GameState.get_flag(&"keypad_open"), "wrong code rejected")
	for k in ["1", "8", "6", "7", "enter"]:
		await click_part(p, pad.get_node("Key_" + k))
	check(GameState.get_flag(&"keypad_open"), "1867 opens the safe")
	check((node("Lamp/Beam") as LightEmitter).is_on(), "lamp switches on")
	check((node("SafePanel/SignetRing") as Pickup).is_pickable(), "ring inside is reachable")


func test_mirrors_route_beam_to_vault() -> void:
	await _to_gadget()
	GameState.set_flag(&"keypad_open")
	var beam: LightEmitter = node("Lamp/Beam")
	await physics_frames(2)
	check(beam.lit_target == null, "starts unsolved")
	# Turn mirrors by clicking them while walking, like a player would.
	var p := player(0)
	for pair in [["MirrorA", 3], ["MirrorB", 3], ["MirrorC", 7]]:
		var m: Mirror = node(pair[0])
		await walk_to(p, m, 0.9, 1.2)
		for n in pair[1]:
			await tap(p, &"interact")
	p.global_position = Vector3(-2.5, 0, -0.5)  # out of the beam
	await tree.create_timer(0.4).timeout  # let the last turn finish
	await physics_frames(3)
	var steps := [node("MirrorA").step, node("MirrorB").step, node("MirrorC").step]
	check_eq(steps, [3, 1, 1], "mirrors turned by clicking")
	check(beam.lit_target != null, "beam reaches the vault eye (%s)" % [beam.segments])
	check(GameState.get_flag(&"vault_open"), "vault opens")


func test_body_blocks_beam() -> void:
	await _to_gadget()
	GameState.set_flag(&"keypad_open")
	node("MirrorA").step = 3
	node("MirrorB").step = 1
	node("MirrorC").step = 5
	var beam: LightEmitter = node("Lamp/Beam")
	player(0).global_position = Vector3(0.0, 0, 1.5)
	player(1).global_position = Vector3(-2.5, 0, -0.5)
	await physics_frames(3)
	check(beam.lit_target == null, "a player standing in the beam blocks it")
	check_eq(beam.segments.size(), 1, "beam stops at the body")
	player(0).global_position = Vector3(-2.5, 0, 0.5)
	await physics_frames(3)
	check(GameState.get_flag(&"vault_open"), "step aside and it gets through")


func test_tiles_open_bench_drawer() -> void:
	await _to_gadget()
	var tiles: SlidingTiles = node("TilePuzzle/Tiles")
	var p := player(0)
	await inspect(p, node("TilePuzzle"))
	var movable := -1
	for n in 8:
		if tiles.can_move(n):
			movable = n
			break
	var before := tiles.grid.duplicate()
	await click_part(p, tiles.tiles[movable])
	check(tiles.grid != before, "clicking a tile next to the gap slides it")
	tiles.grid = PackedInt32Array([0, 1, 2, 3, 4, 5, 6, -1, 7])
	check(tiles.move_tile(7), "last tile slides home")
	await frames(2)
	check(GameState.get_flag(&"tiles_solved"), "puzzle solved")
	check((node("BenchDrawer") as Drawer).can_use(), "drawer unlocked")


func test_gadget_room_solo_playthrough() -> void:
	InputRouter.reset()
	main().start_game(1, true)
	await frames(3)
	await _to_gadget()
	var p := player(0)
	var lock: CodeLock = node("RingCabinet/Rings/Lock")
	for i in 3:
		lock.dials[i].value = lock.code[i]
	lock._check()
	await frames(2)
	(node("RingCabinet/BrassTube") as Pickup).press(p)
	(node("Lens") as Pickup).press(p)
	check(p.combine_held(), "combined (rings %s, pockets %s)" % [GameState.get_flag(&"rings_open"), p.inventory.items.map(func(i: ItemDef) -> StringName: return i.id)])
	(node("Cradle") as ItemSocket).press(p)
	var pad: Keypad = node("SafePanel/Keypad")
	for k in ["1", "8", "6", "7", "✓"]:
		pad.key_pressed(k, p)
	for pair in [["MirrorA", 3], ["MirrorB", 3], ["MirrorC", 7]]:
		for n in pair[1]:
			(node(pair[0]) as Mirror).press(p)
	p.global_position = Vector3(-2.5, 0, -0.5)
	await tree.create_timer(0.4).timeout
	await physics_frames(3)
	check(GameState.get_flag(&"telescope_ready"), "telescope fixed solo")
	check(GameState.get_flag(&"keypad_open"), "safe opened solo")
	check(GameState.get_flag(&"vault_open"), "vault opened solo")
