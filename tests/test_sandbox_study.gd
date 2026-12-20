extends TestCase
## The toolkit sandbox (the previous Study, scenes/levels/test_room.tscn): the letter and the globe puzzle box, the bookcase and the Whitlock arms, the
## portrait, the magic lantern and the clock on the exit door.


func _hold(p: Player, id: StringName) -> void:
	for i in p.inventory.size():
		if p.inventory.items[i].id == id:
			p.inventory.held = i


func _start_solo() -> void:
	InputRouter.reset()
	main().start_game(1, true)
	await frames(3)
	await physics_frames(2)


func _turn_globe_to(p: Player, globe: GlobeBox, target: int) -> void:
	await aim_cursor_at(p, globe.spin)
	for i in globe.steps:
		if globe.value == target:
			break
		await tap(p, &"nudge_right")
	await tree.create_timer(0.3).timeout


func _light_lantern(p: Player) -> MagicLantern:
	var lantern: MagicLantern = node("MagicLantern")
	p.inventory.add(item("oil_lamp"))
	p.inventory.add(item("lantern_slide"))
	await inspect(p, lantern)
	_hold(p, &"oil_lamp")
	await click_part(p, lantern.lamp_socket)
	_hold(p, &"lantern_slide")
	await click_part(p, lantern.slide_socket)
	return lantern


func test_web_opens_several_puzzles_at_once() -> void:
	var titles: Array = main().active_hints().map(func(h: Hint) -> String: return h.title)
	for t in ["The lockbox", "The globe", "The magic lantern", "The door out"]:
		check(titles.has(t), "%s is open from the start: %s" % [t, titles])
	check(not titles.has("The bookcase"), "the bookcase waits for the riddle card")


func test_letter_names_the_city() -> void:
	var p := player(0)
	var letter: Readable = node("Letter")
	p.global_position = Vector3(-0.36, 0, -1.05)
	await physics_frames(2)
	p.face_point(letter.global_position)
	await frames(2)
	check_eq(p.focused, letter, "letter on the desk focused")
	await tap(p, &"interact")
	check_eq(p.state, Player.State.READ, "reading the letter")
	check(letter.text.contains("city of canals"), "the letter names the city")


func test_globe_opens_only_at_venice() -> void:
	var p := player(0)
	var globe: GlobeBox = node("GlobeBox")
	var card: Pickup = node("GlobeBox/RiddleCard")
	await inspect(p, globe)
	check_eq(p.state, Player.State.INSPECT, "close-up of the globe")
	await click_part(p, globe.knob)
	check(not globe.is_open, "the catch holds with the wrong city in front")
	check(p.message.contains("won't give"), "told the catch holds")
	await aim_cursor_at(p, card)
	check(p.hovered_part != card, "card not reachable inside the closed globe")
	await _turn_globe_to(p, globe, globe.target_step)
	check_eq(globe.value, globe.target_step, "spun round to Venice by nudging")
	await click_part(p, globe.knob)
	check(globe.is_open, "the pole knob lifts the lid")
	check(GameState.get_flag(&"globe_open"), "flag set")
	await tree.create_timer(1.8).timeout
	await click_part(p, card)
	check(p.inventory.has(&"riddle_card"), "riddle card taken from inside")
	await click_part(p, node("GlobeBox/Astrolabe"))
	check_eq(GameState.take, 220, "the astrolabe is loot")


func test_globe_spins_by_dragging() -> void:
	var p := player(0)
	var globe: GlobeBox = node("GlobeBox")
	await inspect(p, globe)
	var before := globe.value
	await drag_part(p, globe.spin, Vector2(-160, 0))
	await tree.create_timer(0.3).timeout
	check(globe.value != before, "dragging spins the globe (%d -> %d)" % [before, globe.value])
	check(absf(wrapf(globe.spin.rotation.y + globe.value * TAU / globe.steps, -PI, PI)) < 0.01, "snaps to a step")


func test_bookcase_wrong_order_resets_right_order_opens() -> void:
	var p := player(0)
	var case: Bookcase = node("Bookcase")
	var lamp: Pickup = node("Bookcase/Lamp")
	await inspect(p, case)
	check_eq(p.state, Player.State.INSPECT, "close-up of the bookcase")
	for i in [3, 1, 5, 4]:  # the right books, wrong order
		await click_part(p, case.levers[i].get_node("Spine"))
	check(not case.is_solved, "wrong order does not open")
	await tree.create_timer(1.1).timeout
	check(case.levers.all(func(l: Bookcase.BookLever) -> bool: return not l.out), "all books thump back")
	await click_part(p, case.levers[0].get_node("Spine"))
	await click_part(p, case.levers[0].get_node("Spine"))
	check(not case.levers[0].out and case.pulled.is_empty(), "a pulled book can be pushed back")
	for i in case.code:
		await click_part(p, case.levers[i].get_node("Spine"))
	check(case.is_solved, "red key, blue moon, green star, black anchor opens it")
	check(GameState.get_flag(&"shelf_open"), "flag set")
	await tap(p, &"back")
	await tree.create_timer(1.8).timeout
	await walk_to(p, case, 0.9, -0.85)
	p.face_point(lamp.global_position)
	await frames(2)
	check_eq(p.focused, lamp, "lamp in the open cupboard")
	await tap(p, &"interact")
	check(p.inventory.has(&"oil_lamp"), "lamp taken")


func test_closed_cupboard_hides_the_lamp() -> void:
	var p := player(0)
	var lamp: Pickup = node("Bookcase/Lamp")
	await walk_to(p, node("Bookcase"), 0.9, -0.85)
	p.face_point(lamp.global_position)
	await frames(2)
	check(p.focused != lamp, "doors shut: the lamp can't be taken")


func test_books_work_with_nudge() -> void:
	var p := player(0)
	var case: Bookcase = node("Bookcase")
	await inspect(p, case)
	await aim_cursor_at(p, case.levers[2].get_node("Spine"))
	await tap(p, &"nudge_right")
	check(case.levers[2].out, "nudge pulls a book")
	await tap(p, &"nudge_left")
	check(not case.levers[2].out, "nudge the other way pushes it back")


func test_arms_painting_can_be_studied() -> void:
	var p := player(0)
	await inspect(p, node("Arms"))
	check_eq(p.state, Player.State.INSPECT, "close-up of the arms above the fireplace")


func test_portrait_swings_to_show_the_cameo() -> void:
	var p := player(0)
	var portrait: Swing = node("Portrait")
	var cameo: Pickup = node("Cameo")
	await walk_to(p, node("NicheBack"), 0.9, 0.0)
	p.face_point(cameo.global_position)
	await frames(2)
	check(p.focused != cameo, "the cameo is hidden behind the portrait")
	p.face_point(portrait.global_position + Vector3(0.3, 0.4, 0))
	await frames(2)
	check_eq(p.focused, portrait, "portrait focused")
	await tap(p, &"interact")
	await tree.create_timer(0.8).timeout
	check(portrait.is_open and GameState.get_flag(&"portrait_open"), "it swings open")
	p.face_point(cameo.global_position)
	await frames(2)
	check_eq(p.focused, cameo, "cameo in the niche")
	await tap(p, &"interact")
	check_eq(GameState.take, 160, "cameo is loot")


func test_drawer_holds_the_slide() -> void:
	var slide: Pickup = node("DeskDrawer/Moving/Slide")
	check_eq(slide.item.id, &"lantern_slide", "the desk drawer holds the lantern slide")


func test_lantern_lights_and_focuses() -> void:
	var p := player(0)
	var pic: MeshInstance3D = node("Projection")
	check(not pic.visible, "nothing on the wall yet")
	var lantern := await _light_lantern(p)
	check(GameState.get_flag(&"lamp_placed") and GameState.get_flag(&"slide_placed"), "lamp and slide fitted")
	check(lantern.lit and GameState.get_flag(&"projector_lit"), "the lantern lights")
	check(pic.visible, "a picture on the east wall")
	check(lantern.blur_level() > 2, "badly out of focus to begin with")
	await aim_cursor_at(p, lantern.focus)
	for i in 12:
		if lantern.blur_level() == 0:
			break
		await tap(p, &"nudge_right")
	check_eq(lantern.blur_level(), 0, "focus wheel brings it sharp")
	check(GameState.get_flag(&"projector_focused"), "focused flag")


func test_lantern_wheel_view_cannot_see_the_wall() -> void:
	var p := player(0)
	var lantern: MagicLantern = node("MagicLantern")
	await inspect(p, lantern)
	var cam: Camera3D = p.view.camera
	check(not cam.is_position_in_frustum(node("Projection").global_position), "the operator can't see the picture")


func test_door_clock_opens_the_exit() -> void:
	var p := player(0)
	var hands: ClockHands = node("ExitDoor/DoorClock/Hands")
	await inspect(p, node("ExitDoor/DoorClock"))
	check_eq(p.state, Player.State.INSPECT, "close-up of the door's clock")
	await aim_cursor_at(p, hands)
	check_eq(p.hovered_part, hands, "hands under the cursor")
	for i in 14:
		await tap(p, &"nudge_left")
	check_eq(hands.time_text(), "10:50", "set to ten to eleven")
	check(not GameState.get_flag(&"exit_open"), "turning the hands alone doesn't open it")
	await click_part(p, hands.crown)
	check(GameState.get_flag(&"exit_open"), "pressing the crown sets the time: the door unlocks")
	await tree.create_timer(2.6).timeout
	check((node("ExitDoor") as FlagMover).done, "and swings open")


func test_door_clock_drag_turns_the_hands() -> void:
	var p := player(0)
	var hands: ClockHands = node("ExitDoor/DoorClock/Hands")
	await inspect(p, node("ExitDoor/DoorClock"))
	await drag_part(p, hands, Vector2(140, 0))
	check(hands.minutes > 0, "dragging turns the hands forward (%s)" % hands.time_text())
	check(not GameState.get_flag(&"exit_open"), "wrong time keeps it shut")


func test_two_players_share_the_finale() -> void:
	# One fits the lamp and works the wheel; the other watches the wall and works the door.
	var a := player(0)
	var b := player(1)
	var lantern := await _light_lantern(a)
	await aim_cursor_at(a, lantern.focus)
	while lantern.blur_level() > 0:
		await tap(a, &"nudge_right")
	b.global_position = Vector3(0.6, 0, 0.3)
	b.face_point(node("Projection").global_position)
	await physics_frames(2)
	check(b.view.camera.is_position_in_frustum(node("Projection").global_position), "the partner sees the picture")
	var hands: ClockHands = node("ExitDoor/DoorClock/Hands")
	await inspect(b, node("ExitDoor/DoorClock"))
	await aim_cursor_at(b, hands)
	for i in 14:
		await tap(b, &"nudge_left")
	hands.crown.press(b)
	check(GameState.get_flag(&"exit_open"), "door opens")


func test_progress_survives_save_and_load() -> void:
	var globe: GlobeBox = node("GlobeBox")
	globe.step(globe.target_step - globe.value)
	globe.try_open(null)
	var case: Bookcase = node("Bookcase")
	case.toggle(3)
	case.toggle(5)
	var lantern: MagicLantern = node("MagicLantern")
	lantern.focus.value = 5
	(node("ExitDoor/DoorClock/Hands") as ClockHands).set_minutes(300)
	(node("Portrait") as Swing).toggle(null)
	await frames(2)
	main().save_now()
	var data: Dictionary = SaveSystem.read()
	main().start_game(2, true, data)
	await frames(3)
	await physics_frames(2)
	globe = node("GlobeBox")
	case = node("Bookcase")
	check(globe.is_open, "globe still open")
	check_eq(case.pulled, [3, 5] as Array[int], "pulled books still out")
	check(case.levers[3].out and case.levers[5].out and not case.levers[1].out, "books where they were left")
	check_eq((node("MagicLantern") as MagicLantern).focus.value, 5, "focus wheel kept")
	check_eq((node("ExitDoor/DoorClock/Hands") as ClockHands).minutes, 300, "door clock kept")
	check((node("Portrait") as Swing).is_open, "portrait still swung open")


func test_solo_player_finishes_the_finale() -> void:
	await _start_solo()
	var p := player(0)
	var lantern := await _light_lantern(p)
	await aim_cursor_at(p, lantern.focus)
	while lantern.blur_level() > 0:
		await tap(p, &"nudge_right")
	await tap(p, &"back")
	check_eq(p.state, Player.State.WALK, "steps back from the wheel")
	check((node("Projection") as MeshInstance3D).visible, "the picture stays on the wall")
	var hands: ClockHands = node("ExitDoor/DoorClock/Hands")
	await inspect(p, node("ExitDoor/DoorClock"))
	await aim_cursor_at(p, hands)
	for i in 14:
		await tap(p, &"nudge_left")
	hands.crown.press(p)
	check(GameState.get_flag(&"exit_open"), "solo player opens the door")



func test_rival_card_waits_behind_the_door() -> void:
	GameState.set_flag(&"exit_open")
	await tree.create_timer(2.8).timeout
	var p := player(0)
	var card: Readable = node("ExitDoor/RivalCard")
	p.global_position = card.global_position + card.global_basis.z * 0.7 - Vector3(0, card.global_position.y, 0)
	await physics_frames(2)
	p.face_point(card.global_position)
	await frames(2)
	check_eq(p.focused, card, "the open door shows the rival's card")
	await tap(p, &"interact")
	check(GameState.get_flag(&"study_card_read"), "read it")
