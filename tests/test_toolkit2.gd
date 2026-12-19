extends TestCase
## Toolkit 2 features: ping, reading, journal, loot, combining, hold-to-toggle, hints,
## level exits, save and load.

const GADGET := "res://scenes/levels/gadget_room.tscn"


func _to_gadget() -> void:
	main().change_level(GADGET)
	await frames(3)
	await physics_frames(2)


func test_ping_marks_spot_one_per_player() -> void:
	var a := player(0)
	a.face_point(node("Lockbox").global_position)
	await physics_frames(1)
	await tap(a, &"ping")
	var pings := tree.get_nodes_in_group(&"pings")
	check_eq(pings.size(), 1, "one ping placed")
	if pings.size() == 1:
		check(pings[0].global_position.distance_to(node("Lockbox").global_position) < 0.4, "ping lands on what you look at")
	await tap(a, &"ping")
	await frames(1)
	check_eq(tree.get_nodes_in_group(&"pings").size(), 1, "a new ping replaces your old one")
	await tap(player(1), &"ping")
	check_eq(tree.get_nodes_in_group(&"pings").size(), 2, "each player has their own ping")


func test_read_note_adds_journal_entry() -> void:
	await _to_gadget()
	var p := player(0)
	var card: Node3D = node("CallingCard")
	await stand_before(p, card)
	await tap(p, &"interact")
	check_eq(p.state, Player.State.READ, "reading the card")
	check_eq(p.reading_title, "Calling card", "card title shown")
	check(GameState.has_journal("read:" + String(card.get_path())), "card copied to the journal")
	await tap(p, &"back")
	check_eq(p.state, Player.State.WALK, "put the card down")
	await tap(player(1), &"journal")
	check_eq(player(1).state, Player.State.JOURNAL, "partner opens the shared journal")
	check_eq(GameState.journal[player(1).journal_index].title, "Calling card", "partner sees the clue")
	await tap(player(1), &"journal")
	check_eq(player(1).state, Player.State.WALK, "journal closes")


func test_inspect_clue_goes_to_journal() -> void:
	await _to_gadget()
	await inspect(player(0), node("Crest"))
	check(GameState.journal.any(func(e: Dictionary) -> bool: return e.title == "The Whitlock crest"), "crest clue recorded")


func test_loot_adds_to_take_not_pockets() -> void:
	await _to_gadget()
	var p := player(0)
	var watch: Pickup = node("PocketWatch")
	watch.press(p)
	await frames(2)
	check_eq(GameState.take, 180, "watch value added to the take")
	check(p.inventory.is_empty(), "loot doesn't fill your pockets")
	check(GameState.taken_pickups.get(GADGET, []).has("PocketWatch"), "taken pickup remembered for saves")
	check(level().get_node_or_null("PocketWatch") == null, "watch gone from the room")


func test_combine_lens_and_tube_into_spyglass() -> void:
	var p := player(0)
	p.inventory.add(item("lens"))
	p.inventory.add(item("brass_tube"))
	await tap(p, &"inventory")
	check_eq(p.state, Player.State.INVENTORY, "pockets open")
	await tap(p, &"combine")
	check_eq(p.inventory.size(), 1, "two items became one")
	check(p.inventory.has(&"spyglass"), "made a spyglass")
	await tap(p, &"combine")
	check_eq(p.inventory.size(), 1, "spyglass combines with nothing")


func test_hold_toggle_keeps_lever_down() -> void:
	await lever_rig()
	Settings.hold_toggle = true
	var p := player(0)
	var lever: Lever = node("LeverPanel/Lever")
	await inspect(p, node("LeverPanel"))
	await drag_part(p, lever, Vector2(0, 260))
	await frames(3)
	check(lever.is_on, "lever stays down after letting go of the button")
	check(p.dragging_part == lever, "still gripping")
	await tap(p, &"interact")
	await frames(20)
	check(p.dragging_part == null, "second press lets go")
	check(not lever.is_on, "spring lever returns")


func test_hints_follow_progress() -> void:
	await _to_gadget()
	var titles := func() -> Array:
		return main().active_hints().map(func(h: Hint) -> String: return h.title)
	var t: Array = titles.call()
	check(t.has("The signal panel") and t.has("The wall safe"), "open puzzles have hints: %s" % [t])
	check(not t.has("The beam"), "locked puzzles don't")
	GameState.set_flag(&"lamp_fitted")
	t = titles.call()
	check(t.has("The beam") and not t.has("The wall lamp"), "hints move on with the puzzle: %s" % [t])
	var h: Hint = main().active_hints().filter(func(x: Hint) -> bool: return x.title == "The beam")[0]
	h.reveal_next()
	check_eq(h.revealed().size(), 1, "one tier revealed")
	check_eq(GameState.hints_used, 1, "hint counted")


func test_pause_menu_hints_page() -> void:
	main().open_pause(0)
	main().show_pause_page("hints")
	await frames(2)
	check(main().pause_pages.hints.visible, "hints page shown")
	var buttons: Array = main().hints_list.get_children().filter(func(c: Node) -> bool: return c is Button)
	check(buttons.size() > 0, "a reveal button per open puzzle")
	if buttons.size() > 0:
		buttons[0].pressed.emit()
		await frames(2)
		check_eq(GameState.hints_used, 1, "pressing reveals a hint")
	main().resume()


func test_level_exit_needs_everyone() -> void:
	GameState.set_flag(&"exit_open")
	await frames(2)
	var a := player(0)
	var b := player(1)
	a.inventory.add(item("brass_gear"))
	GameState.add_loot(item("silver_snuffbox"))
	a.global_position = Vector3(1.4, 0, 2.05)
	await physics_frames(5)
	check_eq(level().scene_file_path, "res://scenes/levels/test_room.tscn", "one player alone doesn't leave")
	b.global_position = Vector3(1.1, 0, 1.9)
	await physics_frames(5)
	await frames(3)
	check_eq(level().scene_file_path, GADGET, "both inside: on to the next room")
	check(a.inventory.is_empty(), "pockets emptied between rooms")
	check_eq(GameState.take, 120, "loot carries over")
	check(a.get_parent() == level() and b.get_parent() == level(), "players moved into the new room")
	check(SaveSystem.exists(), "saved on arrival")


func test_save_and_continue() -> void:
	await _to_gadget()
	var a := player(0)
	var b := player(1)
	GameState.set_flag(&"rings_open")
	(node("PocketWatch") as Pickup).press(a)
	(node("MirrorA") as Mirror).step = 3
	b.inventory.add(item("lens"))
	a.inventory.add(item("brass_tube"))
	a.drop_held()
	a.global_position = Vector3(1.0, 0, 0.5)
	await physics_frames(2)
	main().save_now()
	var data := SaveSystem.read()
	check(not data.is_empty(), "save written")

	main().start_game(2, true, data)
	await frames(3)
	await physics_frames(2)
	check_eq(level().scene_file_path, GADGET, "back in the same room")
	check(GameState.get_flag(&"rings_open"), "flags restored")
	check_eq(GameState.take, 180, "take restored")
	check(level().get_node_or_null("PocketWatch") == null, "taken loot stays taken")
	check_eq((node("MirrorA") as Mirror).step, 3, "part state restored")
	check((node("RingCabinet/CubbyDoor") as FlagMover).done, "revealed things stay revealed")
	check(player(1).inventory.has(&"lens"), "pockets restored")
	var dropped: Array = tree.get_nodes_in_group(&"dropped").filter(func(n: Node) -> bool: return n is Pickup and n.item.id == &"brass_tube")
	check_eq(dropped.size(), 1, "dropped item back on the floor")
	check(player(0).global_position.distance_to(Vector3(1.0, 0, 0.5)) < 0.2, "player position restored")


func test_two_player_save_continues_solo() -> void:
	await _to_gadget()
	player(0).inventory.add(item("lens"))
	player(1).inventory.add(item("brass_tube"))
	main().save_now()
	InputRouter.reset()
	main().start_game(1, true, SaveSystem.read())
	await frames(3)
	check_eq(main().players.size(), 1, "solo")
	check(player(0).inventory.has(&"lens") and player(0).inventory.has(&"brass_tube"), "partner's pockets merged into yours")


func test_autosave_after_progress() -> void:
	check(not SaveSystem.exists(), "no save yet")
	GameState.set_flag(&"lockbox_open")
	await tree.create_timer(main().AUTOSAVE_DELAY + 0.3).timeout
	check(SaveSystem.exists(), "autosaved shortly after progress")


func test_replay_room_rolls_back() -> void:
	solve_lockbox()
	await tree.create_timer(0.5).timeout
	var study := level().scene_file_path
	GameState.set_flag(&"exit_open")
	(node("Snuffbox") as Pickup).press(player(0))
	check_eq(GameState.take, 120, "snuffbox taken")
	await _to_gadget()
	GameState.set_flag(&"rings_open")
	check_eq(main().room_starts.keys(), [study, GADGET], "both rooms listed in the order reached")
	main().save_now()
	check(SaveSystem.read().get("room_starts", {}).has(GADGET), "room starts are saved")

	main().replay_room(GADGET)
	await frames(3)
	check_eq(level().scene_file_path, GADGET, "still in the gadget room")
	check(not GameState.get_flag(&"rings_open"), "gadget room progress undone")
	check(GameState.get_flag(&"exit_open"), "study progress kept")
	check_eq(GameState.take, 120, "earlier loot kept")

	main().replay_room(study)
	await frames(3)
	await physics_frames(2)
	check_eq(level().scene_file_path, study, "back in the study")
	check(not GameState.get_flag(&"exit_open"), "study progress undone")
	check_eq(GameState.take, 0, "study loot returned")
	check(level().get_node_or_null("Snuffbox") != null, "snuffbox back on the table")
	check_eq(main().room_starts.keys(), [study], "later rooms dropped from the list")
	check_eq(main().mode, main().Mode.PLAYING, "game unpaused")


func test_new_heist_from_pause() -> void:
	GameState.set_flag(&"exit_open")
	main().save_now()
	main().open_pause(0)
	main().new_heist()
	await frames(3)
	check(not GameState.get_flag(&"exit_open"), "fresh state")
	check_eq(main().player_count, 2, "same players")
	check_eq(main().mode, main().Mode.PLAYING, "playing")


func test_restart_page_lists_rooms() -> void:
	await _to_gadget()
	main().open_pause(0)
	main().show_pause_page("restart")
	var labels: Array = []
	for c in main().restart_page.get_children():
		if c is Button:
			labels.append((c as Button).text)
	check(labels.has("Replay The Study") and labels.has("Replay The Gadget Room"), "rooms listed: %s" % [labels])
	main().resume()
