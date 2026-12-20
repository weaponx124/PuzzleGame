extends TestCase
## The Study (scenes/levels/study.tscn): the ringing telephone, the switchboard lockbox, the
## clockwork mouse and the vent, spot the difference, the globe, the torn-note pinboard, the call to the town house
## and the door clock. Also the cartoon look's solve celebration.

const STUDY := "res://scenes/levels/study.tscn"


func _enter(count := 2) -> void:
	if count == 1:
		InputRouter.reset()
		main().start_game(1, true)
		await frames(3)
	main().change_level(STUDY)
	await frames(4)
	await physics_frames(2)
	var phone: Telephone = node("PhoneStand/Telephone")
	phone.time_scale = 40.0


func _hold(p: Player, id: StringName) -> void:
	for i in p.inventory.size():
		if p.inventory.items[i].id == id:
			p.inventory.held = i


func _wait_flag(f: StringName, seconds := 6.0) -> void:
	var t := 0.0
	while not GameState.get_flag(f) and t < seconds:
		await tree.create_timer(0.1).timeout
		t += 0.1


func _has(p: Player, id: StringName) -> bool:
	for it in p.inventory.items:
		if (it as ItemDef).id == id:
			return true
	return false


func _take(p: Player, pickup: Pickup) -> void:
	await walk_to(p, pickup, 0.6)
	p.take(pickup)
	await frames(2)


func test_starts_in_the_new_study() -> void:
	await _enter()
	check_eq(level().scene_file_path, STUDY, "the Study loads")
	check_eq(main().FIRST_LEVEL, STUDY, "a new heist starts in the Study")


func test_phone_rings_and_r_talks() -> void:
	await _enter()
	var p := player(0)
	var phone: Telephone = node("PhoneStand/Telephone")
	check(phone.ringing, "the telephone rings as the room starts")
	check_eq((node("PhoneStand") as Inspectable).prompt, "Answer the telephone", "the prompt says to answer")
	await inspect(p, node("PhoneStand"))
	check(not phone.ringing, "picking the telephone up answers it")
	check_eq((node("PhoneStand") as Inspectable).prompt, "Inspect telephone", "back to a plain telephone")
	check(phone.busy, "R. is talking")
	await frames(3)
	check(p.view.hud.subtitle_label.text.begins_with("R.:"), "R.'s words are subtitled (%s)" % p.view.hud.subtitle_label.text)
	check(player(1).view.hud.subtitle_label.text != "", "the partner hears it too")
	await _wait_flag(&"rival_heard")
	check(GameState.get_flag(&"rival_heard"), "the call ends")
	check(GameState.journal.any(func(e: Dictionary) -> bool: return e.id == "call_rival"), "the call is in the journal")


func test_phone_rings_in_spells() -> void:
	await _enter()
	var phone: Telephone = node("PhoneStand/Telephone")
	await tree.create_timer(0.3).timeout
	check(player(0).message.contains("ringing"), "everyone is told the phone is ringing: " + player(0).message)
	phone._bursts = Telephone.BURSTS_PER_SPELL - 1
	phone._ring_timer = 0.0
	await frames(2)
	check(phone._ring_timer > 20.0, "after a few rings it rests (%.1f s)" % phone._ring_timer)
	check(phone.ringing, "but it's still waiting to be answered")
	phone.lift()
	await _wait_flag(&"rival_heard")


func test_switchboard_code_opens_the_lockbox() -> void:
	await _enter()
	var box: CombinationLockbox = node("Lockbox")
	# Owl -> 6, hourglass -> 2, teacup -> 9 on the switchboard (tools/gen_study_minigames.py SB_LINKS).
	check_eq(box.code, PackedInt32Array([6, 2, 9]), "the code is where the owl, hourglass and teacup cords go")
	check(level().get_node_or_null("Switchboard") is Inspectable, "the switchboard can be looked at up close")
	var p := player(0)
	await inspect(p, box)
	for i in 3:
		await aim_cursor_at(p, box.dials[i])
		for k in box.code[i]:
			await tap(p, &"nudge_right")
	await frames(3)
	check(GameState.get_flag(&"lockbox_open"), "6 2 9 opens the lockbox (dials %s)" % [box.dials.map(func(d: Dial) -> int: return d.value)])
	await tree.create_timer(1.2).timeout
	var reward: Pickup = node("Lockbox/Reward")
	check_eq(reward.item.id, &"clockwork_mouse", "it holds a clockwork mouse")
	check(reward.is_pickable(), "which can be taken")
	check((node("Lockbox/NotePiece3") as Pickup).is_pickable(), "and a corner of the note")


func _set_levers(a: bool, b: bool, c: bool) -> void:
	for pair in [["A", a], ["B", b], ["C", c]]:
		var lv: Lever = node("MouseHole/Lever" + String(pair[0]))
		lv._set_amount(1.0 if pair[1] else 0.0)


func _nest_mouse(p: Player) -> void:
	p.inventory.add(item("clockwork_mouse"))
	_hold(p, &"clockwork_mouse")
	await inspect(p, node("MouseHole"))
	await click_part(p, node("MouseHole/Nest"))
	await frames(2)


func test_mouse_routes_follow_the_levers() -> void:
	await _enter()
	var wind: MouseRun = node("MouseHole/Wind")
	var ends := {}
	for a in [false, true]:
		for b in [false, true]:
			for c in [false, true]:
				_set_levers(a, b, c)
				var r := wind.route()
				ends[r[r.size() - 1]] = true
				for place in r:
					check(level().get_node_or_null("MouseWays/" + place) != null, "%s is a marker in the walls" % place)
	check_eq(ends.keys().size(), 4, "the levers can send the mouse to four places: %s" % [ends.keys()])
	_set_levers(false, false, false)
	check_eq(wind.route()[-1], "Trap", "all levers up: straight into the mousetrap")
	_set_levers(true, true, false)
	check_eq(wind.route()[-1], "Fire", "A down, B down: the fireplace")
	_set_levers(true, false, false)
	check_eq(wind.route()[-1], "Pinboard", "A down, B up, C up: the pinboard ledge")
	_set_levers(true, false, true)
	check_eq(wind.route()[-1], "Vent", "A down, B up, C down: the vent")


func test_mouse_runs_to_the_vent() -> void:
	await _enter()
	var p := player(0)
	var wind: MouseRun = node("MouseHole/Wind")
	wind.speed = 30.0
	check(not wind.is_pickable(), "nothing to wind until the mouse is in its nest")
	await _nest_mouse(p)
	check(GameState.get_flag(&"mouse_set"), "the mouse sits in its nest")
	check(not _has(p, &"clockwork_mouse"), "out of the pockets")
	check(wind.is_pickable(), "now it can be wound")
	# A wrong route first: the mousetrap.
	var got := []
	wind.ran.connect(func(e: String) -> void: got.append(e))
	await click_part(p, wind)
	check(wind.running, "clicking winds it and lets it go")
	var t := 0.0
	while wind.running and t < 6.0:
		await tree.create_timer(0.1).timeout
		t += 0.1
	check_eq(got, ["Trap"], "levers all up: the mousetrap")
	check(p.message.contains("SNAP"), "everyone hears about it: " + p.message)
	check(not GameState.get_flag(&"vent_open"), "the vent stays shut")
	check((node("MouseHole/Nest/Anchor") as Node3D).visible, "the mouse is back in its nest")
	# Set the levers by the blueprint, with real clicks: A down, C down.
	await click_part(p, node("MouseHole/LeverA/Handle/Knob"))
	await tree.create_timer(0.4).timeout
	await aim_cursor_at(p, node("MouseHole/LeverC/Handle/Knob"))
	await tap(p, &"nudge_right")
	await tree.create_timer(0.4).timeout
	check((node("MouseHole/LeverA") as Lever).is_on and (node("MouseHole/LeverC") as Lever).is_on,
		"levers A and C are down")
	check_eq(wind.route()[-1], "Vent", "the route now ends at the vent")
	wind.nudge(p, 1)
	var runner: Node3D = node("MouseRunner")
	t = 0.0
	while not runner.visible and t < 6.0:
		await tree.create_timer(0.05).timeout
		t += 0.05
	check(runner.visible, "the mouse pops out")
	var vent_at: Vector3 = (node("MouseWays/Vent") as Node3D).global_position
	check(runner.global_position.distance_to(vent_at) < 0.1,
		"at the vent (%s vs %s)" % [runner.global_position, vent_at])
	await _wait_flag(&"vent_open", 6.0)
	check(GameState.get_flag(&"vent_open"), "the mouse bumps the vent grille open")
	await tree.create_timer(1.0).timeout
	check((node("Vent/Grille") as Node3D).rotation_degrees.x > 45.0, "the grille has swung down")
	check((node("Vent/Cameo") as Pickup).is_pickable(), "the cameo is inside")
	await _take(p, node("Vent/NotePiece0"))
	check(_has(p, &"note_piece_0"), "and a corner of the note")


func test_spot_the_difference() -> void:
	await _enter()
	var p := player(1)
	var pic: SpotDifference = node("Forgery/Door/Picture")
	check_eq(pic.spots.size(), 4, "four differences")
	await inspect(p, node("Forgery"))
	await aim_cursor_at(p, pic.get_node("Miss"))
	# Aim at a plain bit of canvas, well away from any spot.
	p.cursor = p.view.camera.unproject_position(pic.to_global(Vector3(-0.05, -0.18, 0.02)))
	await frames(2)
	await tap(p, &"interact")
	check_eq(pic.found_count(), 0, "a click on the plain canvas is a miss")
	for s in pic.spots:
		await click_part(p, s)
	check(GameState.get_flag(&"forgery_spotted"), "all four found")
	await tree.create_timer(2.6).timeout
	check((node("Forgery/Snuffbox") as Pickup).is_pickable(), "the copy swings open on a snuffbox")
	check((node("Forgery/NotePiece1") as Pickup).is_pickable(), "and a corner of the note")


func test_guessing_jams() -> void:
	await _enter()
	var p := player(0)
	# The globe: three wrong presses are free in the Study; the fourth jams the catch.
	var globe: GlobeBox = node("GlobeBox")
	globe.step(globe.target_step + 1 - globe.value)
	for i in 3:
		globe.try_open(p)
	check(not globe.guard.jammed(), "three wrong tries are free")
	globe.try_open(p)
	check(globe.guard.jammed(), "the fourth jams the catch")
	globe.step(-1)
	check_eq(globe.value, globe.target_step, "turned to the right city")
	globe.try_open(p)
	check(not globe.is_open, "while jammed even the right city won't open it")
	# The forgery: clicking all over the canvas jams the picture too.
	var pic: SpotDifference = node("Forgery/Door/Picture")
	var miss: SpotMiss = pic.get_node("Miss")
	for i in 4:
		miss.press(p)
	check(pic.guard.jammed(), "spamming the canvas jams the picture")
	pic.spots[0].press(p)
	check_eq(pic.found_count(), 0, "a click on a difference doesn't count while jammed")
	GuessGuard.enabled = false
	pic.spots[0].press(p)
	GuessGuard.enabled = true
	check_eq(pic.found_count(), 1, "once it clears, differences can be circled again")


func test_hovering_gives_nothing_away() -> void:
	await _enter()
	var p := player(0)
	var pic: SpotDifference = node("Forgery/Door/Picture")
	check_eq(pic.spots[0].get_hint(p), (pic.get_node("Miss") as SpotMiss).get_hint(p), "spots and plain canvas read the same")


func test_torn_note_pinboard() -> void:
	await _enter()
	var p := player(0)
	var board: NoteBoard = node("Pinboard/Note")
	for i in 4:
		p.inventory.add(item("note_piece_%d" % i))
	await inspect(p, node("Pinboard"))
	for i in 4:
		var turner: NoteTurner = node("Pinboard/Note/Slot%d/Turner" % i)
		check(not turner.is_pickable(), "slot %d can't be turned while empty" % i)
		_hold(p, StringName("note_piece_%d" % i))
		await click_part(p, node("Pinboard/Note/Slot%d/Socket" % i))
		check(turner.is_pickable(), "slot %d: a pinned corner can be turned" % i)
		check(turner.turns != 0, "slot %d: it goes up the wrong way round" % i)
	check(not GameState.get_flag(&"note_whole"), "not solved while pieces are turned")
	for i in 4:
		var turner: NoteTurner = node("Pinboard/Note/Slot%d/Turner" % i)
		var guard := 0
		while turner.turns != 0 and guard < 4:
			await click_part(p, turner)
			guard += 1
		check_eq(turner.turns, 0, "slot %d turned upright" % i)
	await _wait_flag(&"note_whole", 2.0)
	check(GameState.get_flag(&"note_whole"), "the note is whole")
	check(GameState.journal.any(func(e: Dictionary) -> bool: return "P-E-L-L" in String(e.text)), "the name goes in the journal")
	check(not board.turners[0].can_use(), "solved pieces stay put")


func test_torn_note_extra_click_cant_unsolve() -> void:
	await _enter()
	var p := player(0)
	for i in 4:
		p.inventory.add(item("note_piece_%d" % i))
	await inspect(p, node("Pinboard"))
	for i in 4:
		_hold(p, StringName("note_piece_%d" % i))
		await click_part(p, node("Pinboard/Note/Slot%d/Socket" % i))
	for i in 4:
		var turner: NoteTurner = node("Pinboard/Note/Slot%d/Turner" % i)
		if i < 3:
			turner.turns = 0
			turner.apply()
		else:
			turner.turns = 3  # one click from upright
			turner.apply()
	var last: NoteTurner = node("Pinboard/Note/Slot3/Turner")
	# Two quick clicks: the first makes it right, the second lands before the board's pause ends.
	last.press(p)
	last.press(p)
	await _wait_flag(&"note_whole", 2.0)
	check(GameState.get_flag(&"note_whole"), "the note is whole")
	check_eq(last.turns, 0, "the extra click didn't turn the piece away")
	await tree.create_timer(0.4).timeout
	var anchor: Node3D = node("Pinboard/Note/Slot3/Socket/Anchor")
	check(is_zero_approx(wrapf(anchor.rotation_degrees.z, -180.0, 180.0)), "and it rests upright")


func test_dial_the_town_house_and_count_the_cuckoo() -> void:
	await _enter()
	var p := player(0)
	var phone: Telephone = node("PhoneStand/Telephone")
	phone.ringing = false
	await inspect(p, node("PhoneStand"))
	for d in [7, 3, 5, 5]:  # P-E-L-L
		await click_part(p, node("PhoneStand/Telephone/Plate/Hole%d" % d))
		await tree.create_timer(0.7).timeout  # let the dial spin back
	check(phone.busy, "dialling four digits rings through")
	await _wait_flag(&"housekeeper_heard", 8.0)
	check(GameState.get_flag(&"housekeeper_heard"), "Mrs. Pell answers")
	var entry: Array = GameState.journal.filter(func(e: Dictionary) -> bool: return e.id == "call_housekeeper")
	check(entry.size() == 1 and "cuckoo ×6" in String(entry[0].text), "the cuckoo calls six times")
	check(entry.size() == 1 and "an hour fast" in String(entry[0].text), "and Mrs. Pell says it runs an hour fast")


func test_wrong_number_gets_the_operator() -> void:
	await _enter()
	var phone: Telephone = node("PhoneStand/Telephone")
	phone.ringing = false
	for d in [1, 2, 3, 4]:
		phone.dial(d)
	await _wait_flag(&"wrong_heard", 6.0)
	check(GameState.get_flag(&"wrong_heard"), "the operator answers a wrong number")
	check(not GameState.get_flag(&"housekeeper_heard"), "not the housekeeper")


func test_door_clock_opens_at_five() -> void:
	await _enter()
	var p := player(0)
	var hands: ClockHands = node("ExitDoor/DoorClock/Hands")
	check_eq(hands.target, 300, "five o'clock")
	await inspect(p, node("ExitDoor/DoorClock"))
	await aim_cursor_at(p, hands)
	var guard := 0
	while hands.minutes != 300 and guard < 160:
		await tap(p, &"nudge_right")
		guard += 1
	hands.crown.press(p)
	check(GameState.get_flag(&"exit_open"), "the door opens at five")


func test_solving_celebrates() -> void:
	await _enter()
	var cel: Celebration = level().get_node("Celebration")
	var got := []
	cel.celebrated.connect(func(t: String) -> void: got.append(t))
	GameState.set_flag(&"vent_open", true)
	await frames(3)
	check_eq(got, ["The clockwork mouse"], "a solved puzzle is celebrated")
	check(player(0).view.hud.banner_label.text.contains("The clockwork mouse"), "with a banner for each player")
	check(player(1).view.hud.banner_label.text.contains("The clockwork mouse"), "both of them")


func test_every_hint_has_a_spot() -> void:
	await _enter()
	var n := 0
	for h in level().get_node("Hints").get_children():
		var hint := h as Hint
		check(hint.spot != NodePath() and hint.get_node_or_null(hint.spot) != null, "%s has a spot" % hint.name)
		n += 1
	check(n >= 8, "a hint for every puzzle")


func test_three_loot_pickups() -> void:
	await _enter()
	var loot := 0
	for pk in level().find_children("*", "Pickup", true, false):
		if (pk as Pickup).item and (pk as Pickup).item.loot_value > 0:
			loot += 1
	check_eq(loot, 3, "three valuables in the Study")


func test_solo_whole_room() -> void:
	await _enter(1)
	check(GameState.solo, "solo")
	var p := player(0)
	var phone: Telephone = node("PhoneStand/Telephone")
	# R.'s call.
	await inspect(p, node("PhoneStand"))
	await click_part(p, phone.get_node("Handset"))
	await _wait_flag(&"rival_heard")
	await tap(p, &"back")
	# Lockbox: the clockwork mouse and a corner.
	await solve_lockbox()
	await tree.create_timer(1.2).timeout
	await inspect(p, node("Lockbox"))
	await click_part(p, node("Lockbox/Reward"))
	await click_part(p, node("Lockbox/NotePiece3"))
	await tap(p, &"back")
	check(_has(p, &"clockwork_mouse") and _has(p, &"note_piece_3"), "took the mouse and a corner")
	# The mouse: nest it, set the levers, wind it. One player reads the blueprint and works the levers.
	(node("MouseHole/Wind") as MouseRun).speed = 30.0
	await inspect(p, node("MousePlan"))
	await tap(p, &"back")
	_hold(p, &"clockwork_mouse")
	await inspect(p, node("MouseHole"))
	await click_part(p, node("MouseHole/Nest"))
	await click_part(p, node("MouseHole/LeverA/Handle/Knob"))
	await tree.create_timer(0.4).timeout
	await click_part(p, node("MouseHole/LeverC/Handle/Knob"))
	await tree.create_timer(0.4).timeout
	await click_part(p, node("MouseHole/Wind"))
	await _wait_flag(&"vent_open", 6.0)
	await tap(p, &"back")
	check(GameState.get_flag(&"vent_open"), "solo: the mouse opens the vent")
	await tree.create_timer(1.0).timeout
	await _take(p, node("Vent/NotePiece0"))
	# Painting.
	var pic: SpotDifference = node("Forgery/Door/Picture")
	await inspect(p, node("Forgery"))
	for s in pic.spots:
		await click_part(p, s)
	await tap(p, &"back")
	await tree.create_timer(2.6).timeout
	await _take(p, node("Forgery/NotePiece1"))
	# Globe.
	var globe: GlobeBox = node("GlobeBox")
	check(String(node("Letter").text).contains("seven in the morning"), "the letter gives the watch and the bells")
	check_eq(globe.target_step, 5, "noon there at seven in London: five hours, five lines east, Bombay")
	await inspect(p, globe)
	await aim_cursor_at(p, globe.spin)
	for i in globe.steps:
		if globe.value == globe.target_step:
			break
		await tap(p, &"nudge_right")
	await tree.create_timer(0.3).timeout
	await click_part(p, globe.knob)
	await _wait_flag(&"globe_open", 3.0)
	await tap(p, &"back")
	await tree.create_timer(1.5).timeout
	await _take(p, node("GlobeBox/NotePiece2"))
	for i in 4:
		check(_has(p, StringName("note_piece_%d" % i)), "has corner %d" % i)
	# Pinboard.
	await inspect(p, node("Pinboard"))
	for i in 4:
		_hold(p, StringName("note_piece_%d" % i))
		await click_part(p, node("Pinboard/Note/Slot%d/Socket" % i))
		var turner: NoteTurner = node("Pinboard/Note/Slot%d/Turner" % i)
		while turner.turns != 0:
			await click_part(p, turner)
	await _wait_flag(&"note_whole", 2.0)
	await tap(p, &"back")
	check(GameState.get_flag(&"note_whole"), "note whole")
	# Call and door.
	await inspect(p, node("PhoneStand"))
	for d in [7, 3, 5, 5]:  # P-E-L-L
		await click_part(p, node("PhoneStand/Telephone/Plate/Hole%d" % d))
		await tree.create_timer(0.7).timeout  # let the dial spin back
	await _wait_flag(&"housekeeper_heard", 8.0)
	await tap(p, &"back")
	var hands: ClockHands = node("ExitDoor/DoorClock/Hands")
	await inspect(p, node("ExitDoor/DoorClock"))
	await aim_cursor_at(p, hands)
	var guard := 0
	while hands.minutes != 300 and guard < 160:
		await tap(p, &"nudge_right")
		guard += 1
	hands.crown.press(p)
	check(GameState.get_flag(&"exit_open"), "solo player gets out of the Study")
