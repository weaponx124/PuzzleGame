extends TestCase
## The second room, a puzzle web split by a glass partition: the signal lamp (workshop side) and
## its buttons (observatory side) give the tube, the tile puzzle the lens, and they meet through
## the pass-through hatch; the telescope and the star chart (workshop) give the code for the safe
## (observatory), which opens the partition door; the workbench parts make the arc lamp; mirrors
## light the vault eye and the safe's signet ring sets the seal.


func _to_gadget() -> void:
	main().change_level("res://scenes/levels/gadget_room.tscn")
	await frames(3)
	await physics_frames(2)


## Watch the lamp's lenses: record each colour as it lights up.
func _watch_lamp(game: SequenceGame) -> Array:
	var seen := []
	var lamp := node("SignalLamp")
	var lit := {}
	var t := 0.0
	while game.playing or t < 0.5:
		for i in 4:
			var m := (lamp.get_node("Lens%d" % i) as MeshInstance3D).get_active_material(0) as StandardMaterial3D
			var on := m.emission_energy_multiplier > 2.0
			if on and not lit.get(i, false):
				seen.append(i)
			lit[i] = on
		await frames(1)
		t += get_process_delta()
	return seen


func get_process_delta() -> float:
	return tree.root.get_process_delta_time()


func _press(p: Player, game: SequenceGame, i: int) -> void:
	await click_part(p, game.buttons[i])


func test_signal_lamp_game() -> void:
	await _to_gadget()
	var p := player(0)
	var game: SequenceGame = node("RingCabinet/Signal")
	game.time_scale = 4.0
	await inspect(p, node("RingCabinet"))
	check(not (node("RingCabinet/BrassTube") as Pickup).is_pickable(), "tube locked away")
	check_eq(game.buttons.size(), 4, "four coloured buttons")
	await _press(p, game, 0)
	check(game.started and game.playing, "the first press starts the signal")
	var seen := await _watch_lamp(game)
	check_eq(seen, [2, 0, 3], "round one: three flashes on the lamp")
	var btn_mat := (game.buttons[2].get_node("Cap") as MeshInstance3D).get_active_material(0) as StandardMaterial3D
	check(btn_mat.emission_energy_multiplier < 1.0, "in co-op the buttons stay dark: the partner must call it")
	# A wrong press buzzes and replays the round.
	await _press(p, game, 1)
	check(game.playing or game.pos == 0, "a wrong colour starts the round again")
	await tree.create_timer(1.6).timeout
	for r in game.rounds.size():
		while game.playing:
			await frames(1)
		for k in game.rounds[r]:
			await _press(p, game, game.sequence[k])
		await tree.create_timer(0.4).timeout
	check(GameState.get_flag(&"rings_open"), "three rounds open the cubby")
	await tree.create_timer(1.5).timeout
	check((node("RingCabinet/BrassTube") as Pickup).is_pickable(), "tube can be taken")


func test_signal_lamp_solo_lights_the_buttons() -> void:
	InputRouter.reset()
	main().start_game(1, true)
	await frames(3)
	await _to_gadget()
	var game: SequenceGame = node("RingCabinet/Signal")
	game.time_scale = 4.0
	game.pressed(0)
	var lit_button := false
	while game.playing:
		var m := (game.buttons[game.sequence[0]].get_node("Cap") as MeshInstance3D).get_active_material(0) as StandardMaterial3D
		lit_button = lit_button or m.emission_energy_multiplier > 2.0
		await frames(1)
	check(lit_button, "solo: the buttons flash along with the lamp")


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
	check(absf(p.view.camera.fov - 4.5) < 0.01, "telescope zooms in")
	check(GameState.journal.any(func(e: Dictionary) -> bool: return "planet signs" in String(e.text)), "plaque reading noted")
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
	check(not (node("Lamp/Beam") as LightEmitter).is_on(), "the safe has nothing to do with the lamp")
	check((node("SafePanel/SignetRing") as Pickup).is_pickable(), "ring inside is reachable")
	check((node("SafePanel/Monocle") as Pickup).is_pickable(), "monocle inside is reachable")
	check_eq((node("SafePanel/SignetRing") as Pickup).item.loot_value, 0, "the ring is a key, not loot")


func test_star_chart_maps_plaque_signs() -> void:
	await _to_gadget()
	var p := player(0)
	await inspect(p, node("StarChart"))
	check(p.inspecting == node("StarChart"), "chart can be studied")
	check(GameState.journal.any(func(e: Dictionary) -> bool: return "counted outward" in String(e.text)), "chart noted")


func _look_from(p: Player, stand: Vector3, target: Node3D) -> void:
	p.global_position = stand
	p.velocity = Vector3.ZERO
	p.face_point(target.global_position)
	await physics_frames(3)
	await frames(2)


func test_workbench_parts_make_arc_lamp() -> void:
	await _to_gadget()
	var p := player(0)
	var beam: LightEmitter = node("Lamp/Beam")
	check(not beam.is_on(), "lamp starts empty and dark")
	# Each part can be spotted and taken while walking round the bench.
	for pair in [["Clutter/CarbonRods", Vector3(-0.95, 0, 1.95)], ["Clutter/Reflector", Vector3(-1.2, 0, 1.7)], ["Clutter/BatteryCell", Vector3(-0.52, 0, 2.1)]]:
		var part: Pickup = node(pair[0])
		await _look_from(p, pair[1], part)
		check(p.focused == part, "%s in sight (focus %s)" % [part.name, p.focused])
		await tap(p, &"interact")
		check(not is_instance_valid(part) or part.is_queued_for_deletion() or not part.visible, "%s taken" % [pair[0]])
	check_eq(p.inventory.items.size(), 3, "three parts in pockets")
	p.inventory.held = _index_of(p, &"carbon_rods")
	check(p.combine_held(), "rods + reflector")
	p.inventory.held = _index_of(p, &"arc_lamp_head")
	check(p.combine_held(), "head + battery")
	check_eq(p.inventory.items.size(), 1, "one arc lamp")
	check_eq(String(p.inventory.held_item().id), "arc_lamp", "holding the arc lamp")
	(node("Lamp/LampSocket") as ItemSocket).press(p)
	check(GameState.get_flag(&"lamp_fitted"), "lamp fitted")
	check(beam.is_on(), "beam on")
	check(not GameState.get_flag(&"vault_open"), "the beam alone does not open the vault")


func _index_of(p: Player, id: StringName) -> int:
	for i in p.inventory.items.size():
		if p.inventory.items[i].id == id:
			return i
	return -1


func test_vault_needs_eye_and_seal() -> void:
	await _to_gadget()
	var p := player(0)
	GameState.set_flag(&"eye_lit")
	await frames(2)
	check(not GameState.get_flag(&"vault_open"), "eye alone is not enough")
	p.inventory.add(item("signet_ring"))
	(node("VaultDoor/Seal") as ItemSocket).press(p)
	check(GameState.get_flag(&"seal_set"), "ring set in the seal")
	check(GameState.get_flag(&"vault_open"), "eye + seal open the vault")


func test_mirrors_route_beam_to_vault() -> void:
	await _to_gadget()
	GameState.set_flag(&"lamp_fitted")
	GameState.set_flag(&"seal_set")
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
	p.global_position = Vector3(-2.1, 0, -1.3)  # out of the beam
	await tree.create_timer(0.4).timeout  # let the last turn finish
	await physics_frames(3)
	var steps := [node("MirrorA").step, node("MirrorB").step, node("MirrorC").step]
	check_eq(steps, [3, 1, 1], "mirrors turned by clicking")
	check(beam.lit_target != null, "beam reaches the vault eye (%s)" % [beam.segments])
	check(GameState.get_flag(&"eye_lit"), "eye lit")
	check(GameState.get_flag(&"vault_open"), "vault opens (seal already set)")


func test_body_blocks_beam() -> void:
	await _to_gadget()
	GameState.set_flag(&"lamp_fitted")
	GameState.set_flag(&"seal_set")
	node("MirrorA").step = 3
	node("MirrorB").step = 1
	node("MirrorC").step = 5
	var beam: LightEmitter = node("Lamp/Beam")
	player(0).global_position = Vector3(0.0, 0, 1.5)
	player(1).global_position = Vector3(-2.1, 0, -1.3)
	await physics_frames(3)
	check(beam.lit_target == null, "a player standing in the beam blocks it")
	check_eq(beam.segments.size(), 1, "beam stops at the body")
	player(0).global_position = Vector3(-2.1, 0, 0.6)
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
	(node("BenchDrawer") as Drawer).interact(p)
	await tree.create_timer(0.8).timeout
	check((node("BenchDrawer/Moving/Lens") as Pickup).is_pickable(), "the lens is in the drawer")


func test_gadget_room_solo_playthrough() -> void:
	InputRouter.reset()
	main().start_game(1, true)
	await frames(3)
	await _to_gadget()
	var p := player(0)
	# Ring lock and tile puzzle: the two halves of the spyglass.
	GameState.set_flag(&"rings_open", true)  # the signal game (tested above)
	var tiles: SlidingTiles = node("TilePuzzle/Tiles")
	tiles.grid = PackedInt32Array([0, 1, 2, 3, 4, 5, 6, -1, 7])
	tiles.move_tile(7)
	await frames(2)
	(node("BenchDrawer") as Drawer).interact(p)
	await tree.create_timer(0.8).timeout
	(node("RingCabinet/BrassTube") as Pickup).press(p)
	(node("BenchDrawer/Moving/Lens") as Pickup).press(p)
	check(p.combine_held(), "combined (pockets %s)" % [p.inventory.items.map(func(i: ItemDef) -> StringName: return i.id)])
	(node("Cradle") as ItemSocket).press(p)
	check(GameState.get_flag(&"telescope_ready"), "telescope fixed solo")
	# Safe: plaque signs through the telescope, read with the star chart.
	var pad: Keypad = node("SafePanel/Keypad")
	for k in ["1", "8", "6", "7", "✓"]:
		pad.key_pressed(k, p)
	check(GameState.get_flag(&"keypad_open"), "safe opened solo")
	await tree.create_timer(1.5).timeout
	(node("SafePanel/SignetRing") as Pickup).press(p)
	# Workbench parts: the arc lamp.
	for path in ["Clutter/CarbonRods", "Clutter/Reflector", "Clutter/BatteryCell"]:
		(node(path) as Pickup).press(p)
	p.inventory.held = _index_of(p, &"carbon_rods")
	check(p.combine_held(), "arc lamp head")
	p.inventory.held = _index_of(p, &"arc_lamp_head")
	check(p.combine_held(), "arc lamp")
	(node("Lamp/LampSocket") as ItemSocket).press(p)
	check(GameState.get_flag(&"lamp_fitted"), "lamp fitted solo")
	# Finale: steer the beam, set the seal.
	for pair in [["MirrorA", 3], ["MirrorB", 3], ["MirrorC", 7]]:
		for n in pair[1]:
			(node(pair[0]) as Mirror).press(p)
	p.global_position = Vector3(-2.1, 0, -1.3)
	await tree.create_timer(0.4).timeout
	await physics_frames(3)
	check(GameState.get_flag(&"eye_lit"), "eye lit solo")
	check(not GameState.get_flag(&"vault_open"), "still sealed")
	p.inventory.held = _index_of(p, &"signet_ring")
	(node("VaultDoor/Seal") as ItemSocket).press(p)
	check(GameState.get_flag(&"vault_open"), "vault opened solo")


func _blocked_crossing(p: Player, from_z: float, to_z: float) -> float:
	p.global_position = Vector3(1.0, 0, from_z)
	p.velocity = Vector3.ZERO
	await physics_frames(2)
	p.face_point(Vector3(1.0, 1.6, to_z * 10.0))
	p.input.v_move = Vector2(0, 1)
	await tree.create_timer(1.2).timeout
	p.input.v_move = Vector2.ZERO
	await physics_frames(2)
	return p.global_position.z


func test_partition_splits_the_room_until_the_safe_opens() -> void:
	await _to_gadget()
	var a := player(0)
	var b := player(1)
	check(level().get_node("Spawns/Spawn1").global_position.z > -0.3, "player 1 starts in the workshop")
	check(level().get_node("Spawns/Spawn2").global_position.z < -0.3, "player 2 starts in the observatory")
	b.global_position = Vector3(-2.1, 0, -1.6)
	check(not GameState.get_flag(&"partition_open"), "the partition door starts shut")
	var z := await _blocked_crossing(a, 0.6, -2.0)
	check(z > -0.3, "the glass keeps the workshop side out (z %.2f)" % z)
	GameState.set_flag(&"keypad_open")
	await frames(2)
	check(GameState.get_flag(&"partition_open"), "the safe opens the partition door")
	await tree.create_timer(2.5).timeout
	a.global_position = Vector3(0.0, 0, 0.6)
	a.velocity = Vector3.ZERO
	await physics_frames(2)
	a.face_point(Vector3(0.0, 1.6, -3.0))
	a.input.v_move = Vector2(0, 1)
	await tree.create_timer(1.0).timeout
	a.input.v_move = Vector2.ZERO
	check(a.global_position.z < -0.6, "then you walk through to the observatory (z %.2f)" % a.global_position.z)


func test_pass_hatch_hands_things_through_the_glass() -> void:
	await _to_gadget()
	var a := player(0)
	var b := player(1)
	a.inventory.add(item("brass_tube"))
	var south: PassHatch = node("Partition/PassHatch/South")
	var north: PassHatch = node("Partition/PassHatch/North")
	await walk_to(a, south, 0.7, 0.17)
	check(a.focused == south, "the hatch on your own side is in reach (focus %s)" % [a.focused])
	await tap(a, &"interact")
	check(not a.inventory.has(&"brass_tube"), "the tube goes into the hatch")
	await frames(2)
	var dropped := level().find_children("Dropped_*", "Pickup", true, false)
	check_eq(dropped.size(), 1, "it waits on the far tray")
	if dropped.size() == 1:
		var pk := dropped[0] as Pickup
		check(pk.global_position.z < -0.3, "on the observatory side (z %.2f)" % pk.global_position.z)
		await walk_to(b, north, 0.7, 0.17)
		b.face_point(pk.global_position)
		await frames(2)
		check(b.focused == pk, "the partner sees it on their tray (focus %s)" % [b.focused])
		await tap(b, &"interact")
		check(b.inventory.has(&"brass_tube"), "and takes it")


func test_partition_open_from_the_start_solo() -> void:
	InputRouter.reset()
	main().start_game(1, true)
	await frames(3)
	await _to_gadget()
	check(GameState.get_flag(&"partition_open"), "solo: the partition door is open from the start")


func test_beam_crosses_the_glass() -> void:
	await _to_gadget()
	GameState.set_flag(&"lamp_fitted")
	node("MirrorA").step = 3
	node("MirrorB").step = 1
	node("MirrorC").step = 1
	player(0).global_position = Vector3(-2.1, 0, 0.6)
	player(1).global_position = Vector3(-2.1, 0, -1.3)
	await physics_frames(3)
	var beam: LightEmitter = node("Lamp/Beam")
	check(beam.lit_target != null, "the beam passes through the partition to the vault eye (%s)" % [beam.segments])
