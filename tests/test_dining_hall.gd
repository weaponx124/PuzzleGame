extends TestCase
## The fifth area: the Dining Hall and the butler's pantry. The photograph (what's been moved?) →
## large gear → gear train → dumbwaiter → the butler's seating notes → place cards → starting
## handle; the telegraph and the Morse chart → bureau → R.'s letter; the shadow sculpture → wine
## cabinet → marbles; then the bell engine.

const DINING := "res://scenes/levels/dining_hall.tscn"
const SEATING := ["Lord Whitlock", "Countess Vane", "the Vicar", "Mr. Rook", "Lady Whitlock", "Colonel Bly",
	"Miss Finch", "Professor Hale"]
const TUNE := [2, 0, 3, 1, 2]  ## owl, cog, lyre, orchid, owl


func _to_dining() -> void:
	main().change_level(DINING)
	await frames(3)
	await physics_frames(2)


func _start_solo() -> void:
	InputRouter.reset()
	main().start_game(1, true)
	await frames(3)
	await _to_dining()


func _hold(p: Player, id: StringName) -> void:
	for i in p.inventory.size():
		if p.inventory.items[i].id == id:
			p.inventory.held = i


func _put_back_moved() -> void:
	for o in (node("Moved") as MovedSet).objects():
		if o.moved:
			o.press(null)


func _seat_guests() -> void:
	var plan: SeatingPlan = node("Seating")
	for i in SEATING.size():
		var want: String = SEATING[i]
		if plan.guest_at(i) == want:
			continue
		var card: PlaceCard
		for c in plan.cards:
			if c.guest == want:
				card = c
		plan.swap(card, plan.card_at(i))
	await frames(2)


func _gear_train(order: Array) -> void:
	var board: GearBoard = node("GearCase/Board")
	for k in order.size():
		board.pegs[k + 1].place(item("gear_" + String(order[k])))
	await frames(2)


func _set_gates_for(engine: BellEngine, bell: int) -> void:
	engine.gate("A").right = bell >= 2
	if bell < 2:
		engine.gate("B").right = bell == 1
	else:
		engine.gate("C").right = bell == 3


func _ring_tune(engine: BellEngine, tune: Array, scale := 6.0) -> void:
	engine.time_scale = scale
	_set_gates_for(engine, tune[0])
	var on_rang := func(_bell: int, _right: bool) -> void:
		if engine.progress < tune.size():
			_set_gates_for(engine, tune[engine.progress])
	engine.rang.connect(on_rang)
	(node("BellEngine/Start") as EngineStart).press(null)
	var guard := 0
	while engine.running and guard < 400:
		await frames(2)
		guard += 1
	engine.rang.disconnect(on_rang)


func test_greenhouse_garden_door_leads_to_dining_hall() -> void:
	main().change_level("res://scenes/levels/greenhouse.tscn")
	await frames(3)
	var a := player(0)
	var b := player(1)
	a.global_position = Vector3(10.4, 0, 7.7)
	b.global_position = Vector3(10.4, 0, 8.3)
	await physics_frames(5)
	check(level().scene_file_path.ends_with("greenhouse.tscn"), "the garden door stays shut until R.'s card is read")
	var card: Readable = node("PrizePlinth/FinalCard")
	check("dining hall" in card.text, "R.'s card points to the dining hall")
	check(not "end of the current build" in card.text, "the greenhouse is no longer the end")
	GameState.set_flag(&"greenhouse_card_read")
	a.global_position = Vector3(9.0, 0, 8.0)
	await physics_frames(3)
	a.global_position = Vector3(10.4, 0, 7.7)
	await physics_frames(5)
	await frames(3)
	check_eq(level().scene_file_path, DINING, "both at the garden door: into the dining hall")


func test_seating_rules_have_one_answer() -> void:
	await _to_dining()
	var plan: SeatingPlan = node("Seating")
	check_eq(Array(plan.solution), SEATING, "the plan's answer")
	check_eq(plan.cards.size(), 8, "eight place cards")
	for i in 8:
		check(plan.guest_at(i) != SEATING[i], "seat %d starts wrong" % i)
	var a: Readable = node("SeatingLetter")
	var b: Readable = node("Dumbwaiter/Car/ButlerNotes")
	check("nearest the fire" in a.text and "window side" in a.text, "her Ladyship's note")
	check("sideboard side" in b.text, "the butler's notes")


func test_photograph_hunt_opens_the_sideboard() -> void:
	await _to_dining()
	var p := player(0)
	var set_: MovedSet = node("Moved")
	check_eq(set_.remaining(), 4, "four things moved since the photograph")
	var gear: Pickup = node("Sideboard/Drawer/LargeGear")
	check(not gear.is_pickable(), "the large gear is shut in the drawer")
	check(not gear.get_node("Visual").visible, "and can't be seen through it")
	var decoy: MovedObject = node("Moved/Chair0")
	decoy.press(p)
	check(not decoy.found, "a chair that hasn't moved stays put")
	check_eq(set_.remaining(), 4, "decoys don't count")
	var chair: MovedObject = node("Moved/Chair2")
	await walk_to(p, chair, 1.1, 0.5)
	p.face_point(chair.global_position + Vector3(0, 0.5, 0))
	await frames(2)
	check(p.focused == chair, "the turned chair can be clicked while walking (focus %s)" % [p.focused])
	await tap(p, &"interact")
	check(chair.found, "the chair turns back round")
	await tree.create_timer(1.0).timeout
	check(chair.rotation_degrees.distance_to(chair.home_rotation) < 1.0, "facing the table again")
	_put_back_moved()
	check(GameState.get_flag(&"photo_matched"), "everything as in the photograph")
	await tree.create_timer(1.8).timeout
	check(gear.is_pickable(), "the sideboard drawer slides open on the large gear")
	check(gear.get_node("Visual").visible, "shown once it opens")


func test_gear_train_needs_the_right_sizes() -> void:
	await _to_dining()
	var board: GearBoard = node("GearCase/Board")
	check_eq(board.pegs.size(), 5, "five pegs")
	await _gear_train(["medium", "small", "medium"])
	board.crank(PI)
	check(not GameState.get_flag(&"gears_turned"), "a medium gear first doesn't reach")
	check_eq(board.reach()[0], 0, "only the crank's gear turns")
	await _gear_train(["large", "large", "medium"])
	check(board.reach()[1], "two large gears side by side jam")
	board.crank(PI)
	check(not GameState.get_flag(&"gears_turned"), "a jam turns nothing")
	await _gear_train(["large", "small", "medium"])
	check_eq(board.reach(), [4, false], "large, small, medium: the train reaches the end")
	var p := player(0)
	await inspect(p, node("GearCase"))
	check(p.inspecting == node("GearCase"), "close up on the gears")
	# The headless test view is too narrow to show the whole board, so turn the crank directly.
	(node("GearCase/Board/Crank") as GearCrank).nudge(p, 2)
	check(GameState.get_flag(&"gears_turned"), "turning the crank turns the last gear")
	await tap(p, &"back")
	await tree.create_timer(2.6).timeout
	var notes: Readable = node("Dumbwaiter/Car/ButlerNotes")
	var ring: Pickup = node("Dumbwaiter/Car/NapkinRing")
	check(ring.is_pickable(), "the dumbwaiter comes up with the napkin ring")
	p.global_position = Vector3(8.2, 0, 0.0)
	await physics_frames(2)
	p.face_point(notes.global_position)
	await frames(2)
	check(p.focused == notes or p.focused == ring, "the dumbwaiter's shelf is in reach (focus %s)" % [p.focused])


func test_gear_pegs_take_and_give_back_gears() -> void:
	await _to_dining()
	var p := player(0)
	var peg: GearPeg = node("GearCase/Board/Peg1")
	p.inventory.add(item("gear_medium"))
	peg.press(p)
	check(peg.placed != null and peg.placed.id == &"gear_medium", "a gear goes on the peg")
	check(not p.inventory.has(&"gear_medium"), "out of the hands")
	p.inventory.add(item("gear_large"))
	peg.press(p)
	check_eq(peg.placed.id, &"gear_large", "swapped for the large gear")
	check(p.inventory.has(&"gear_medium"), "the medium comes back")
	p.inventory.held = -1
	peg.press(p)
	check(peg.placed == null, "taken off with empty hands")
	check(p.inventory.has(&"gear_large"), "back in the pocket")
	p.inventory.add(item("ticker_tape"))
	peg.press(p)
	check(peg.placed == null, "only gears go on the pegs")


func test_seating_plan_opens_the_epergne() -> void:
	await _to_dining()
	var p := player(0)
	var plan: SeatingPlan = node("Seating")
	var handle: Pickup = node("Epergne/StartingHandle")
	check(not handle.is_pickable(), "the handle is under the lid")
	var a := plan.card_at(0)
	var b := plan.card_at(1)
	var ga := a.guest
	await walk_to(p, a, 0.9, 0.0)
	p.face_point(a.global_position)
	await frames(2)
	check(p.focused == a, "a place card can be clicked while walking (focus %s)" % [p.focused])
	await tap(p, &"interact")
	check(plan.selected == a, "picked up")
	b.press(p)
	check_eq(plan.guest_at(1), ga, "click another card: they swap seats")
	plan.shift(plan.card_at(1), 1)
	check_eq(plan.guest_at(2), ga, "nudge moves a card one seat round")
	await _seat_guests()
	check(GameState.get_flag(&"seating_done"), "every guest in their place")
	check(not plan.card_at(0).can_use(), "the cards stay put once right")
	await tree.create_timer(2.0).timeout
	check(handle.is_pickable(), "the epergne opens on the starting handle")


func test_telegraph_coop_taps_without_tape() -> void:
	await _to_dining()
	var tg: Telegraph = node("Telegraph")
	check_eq(Telegraph.encode("BELL"), "-... . .-.. .-..", "BELL in Morse")
	tg.time_scale = 20.0
	await walk_to(player(0), tg, 0.8, 0.1)
	check(player(0).focused == tg, "the telegraph lever works while walking (focus %s)" % [player(0).focused])
	await tap(player(0), &"interact")
	check(tg.playing, "tapping")
	await tg.finished
	check(GameState.get_flag(&"telegraph_heard"), "heard it out")
	check(get_tree_dropped(&"ticker_tape").is_empty(), "two players: no tape, someone has to watch")


func get_tree_dropped(id: StringName) -> Array:
	return tree.get_nodes_in_group(&"dropped").filter(func(n: Node) -> bool: return n is Pickup and (n as Pickup).item.id == id)


func test_telegraph_prints_tape_solo() -> void:
	await _start_solo()
	var tg: Telegraph = node("Telegraph")
	tg.time_scale = 20.0
	tg.press(player(0))
	await tg.finished
	check_eq(get_tree_dropped(&"ticker_tape").size(), 1, "solo: a ticker tape to carry to the chart")
	tg.press(player(0))
	await tg.finished
	check_eq(get_tree_dropped(&"ticker_tape").size(), 1, "only one tape at a time")
	var tape: Pickup = get_tree_dropped(&"ticker_tape")[0]
	tape.press(player(0))
	tg.press(player(0))
	await tg.finished
	check(get_tree_dropped(&"ticker_tape").is_empty(), "none while one is in the pocket")


func test_wire_is_shifted_one_place_per_room_robbed() -> void:
	await _to_dining()
	var tg: Telegraph = node("Telegraph")
	check_eq(tg.message, "FIPP", "R. never wires plain")
	var lock: CodeLock = node("Bureau/BureauLock/Lock")
	var wheels: PackedStringArray = lock.dials[0].symbols
	var plain := ""
	for ch in tg.message:
		plain += char((ch.unicode_at(0) - 65 - 4 + 26) % 26 + 65)
	check_eq(plain, "BELL", "four rooms robbed before: four places back")
	var off := false
	for ch in tg.message:
		off = off or not wheels.has(ch)
	check(off, "the wire as tapped can't be dialled")
	var pad: Readable = node("TelegraphDesk/ClerkPad")
	check("one place for" in pad.text and "already emptied" in pad.text, "the clerk's pad gives the rule, not the count")
	check(not ("BELL" in pad.text) and not ("four" in pad.text), "and not the answer")


func test_bureau_opens_on_the_wired_word() -> void:
	await _to_dining()
	var letter: Readable = node("Bureau/RLetter")
	check(not GameState.get_flag(&"bureau_open"), "the bureau starts locked")
	var lock: CodeLock = node("Bureau/BureauLock/Lock")
	var word := ""
	for i in 4:
		lock.dials[i].value = lock.code[i]
		word += lock.dials[i].symbols[lock.code[i]]
	check_eq(word, "BELL", "the dials spell the telegraph's word")
	lock._check()
	check(GameState.get_flag(&"bureau_open"), "BELL opens the bureau")
	check("order I robbed you" in letter.text, "R.'s letter gives the tune")


func test_shadow_sculpture_and_wine_cabinet() -> void:
	await _to_dining()
	var sc: Swivel = node("ShadowSet/Sculpture")
	var p := player(0)
	await walk_to(p, sc, 0.9, 0.4)
	p.face_point(sc.global_position + Vector3(0, 0.4, 0))
	await frames(2)
	check(p.focused == sc, "the sculpture turns while walking (focus %s)" % [p.focused])
	# The bars' shadows on the east wall: only at the target angle do they fall where the digits are.
	var spread_at := func() -> float:
		var lamp: Vector3 = (node("ShadowLamp") as Node3D).global_position
		var hi := -INF
		var lo := INF
		for b in sc.get_node("Turn").get_children():
			if not String(b.name).begins_with("Bar"):
				continue
			var c: Vector3 = (b as Node3D).global_position
			var t := (8.99 - lamp.x) / (c.x - lamp.x)
			var hit := lamp + (c - lamp) * t
			hi = maxf(hi, hit.z)
			lo = minf(lo, hit.z)
		return hi - lo
	sc.step = sc.target
	await frames(2)
	var right: float = spread_at.call()
	check(right < 1.3, "at the right angle the shadow is three digits wide (%.2f m)" % right)
	sc.step = sc.target + 6
	await frames(2)
	var wrong: float = spread_at.call()
	check(absf(wrong - right) > 0.2, "turned away, the bars scatter (%.2f vs %.2f)" % [wrong, right])
	sc.step = sc.target - 1
	await tap(p, &"interact")
	check(GameState.get_flag(&"shadow_aligned"), "turned to the mark, the sculpture settles")
	var pad: Keypad = node("WineCabinet/WineLock/Keypad")
	check_eq(pad.code, "742", "the shadow's digits")
	for ch in "742✓":
		pad.key_pressed(ch, p)
	check(GameState.get_flag(&"wine_open"), "the wine cabinet opens")
	await tree.create_timer(1.6).timeout
	check((node("WineCabinet/Marbles") as Pickup).is_pickable(), "marbles inside")


func test_bell_engine_wants_handle_and_marbles() -> void:
	await _to_dining()
	var engine: BellEngine = node("BellEngine")
	check_eq(Array(engine.tune), TUNE, "owl, cog, lyre, orchid, owl")
	var start: EngineStart = node("BellEngine/Start")
	start.press(player(0))
	check(not engine.running, "won't start without its handle and marbles")
	(node("BellEngine/Start/Handle/HandleSocket") as ItemSocket).place(item("starting_handle"))
	start.press(player(0))
	check(not engine.running, "still no marbles")
	(node("BellEngine/MarbleSocket") as ItemSocket).place(item("marbles"))
	check(engine.is_ready(), "ready")
	# A wrong bell stops the run and the lamps go out.
	engine.time_scale = 6.0
	_set_gates_for(engine, TUNE[0])
	var failed := [false]
	engine.failed.connect(func() -> void: failed[0] = true)
	var rang_first := [false]
	engine.rang.connect(func(_b: int, _r: bool) -> void:
		if not rang_first[0]:
			rang_first[0] = true
			_set_gates_for(engine, 3))  # the second marble rings the lyre instead of the cog
	start.press(player(0))
	check(engine.running, "the marbles start to drop")
	var guard := 0
	while engine.running and guard < 300:
		await frames(2)
		guard += 1
	check(failed[0], "a wrong bell stops the run")
	check_eq(engine.progress, 0, "and the tune starts again")
	check(not GameState.get_flag(&"bells_rung"), "not solved")


func test_bell_engine_plays_the_tune() -> void:
	await _to_dining()
	var engine: BellEngine = node("BellEngine")
	(node("BellEngine/Start/Handle/HandleSocket") as ItemSocket).place(item("starting_handle"))
	(node("BellEngine/MarbleSocket") as ItemSocket).place(item("marbles"))
	await _ring_tune(engine, TUNE)
	check(GameState.get_flag(&"bells_rung"), "R.'s tune on the bell engine")
	check(not engine.gate("A").can_use(), "the gates lock once it's played")
	await tree.create_timer(2.6).timeout
	var card: Readable = node("BellEngine/FinalCard")
	var p := player(0)
	p.global_position = card.global_position + Vector3(0.1, 0, 0.75)
	p.global_position.y = 0.0
	await physics_frames(2)
	p.face_point(card.global_position)
	await frames(2)
	check(p.focused == card, "the card is in reach (focus %s)" % [p.focused])


func test_three_valuables() -> void:
	await _to_dining()
	var loot := 0
	for n in level().find_children("*", "Pickup", true, false):
		var pk := n as Pickup
		if pk.item and pk.item.loot_value > 0:
			loot += 1
	check_eq(loot, 3, "three valuables in the dining hall")


func test_every_puzzle_has_a_hint() -> void:
	await _to_dining()
	var done := []
	for h in level().get_node("Hints").get_children():
		var hint := h as Hint
		check(hint.get_node_or_null(hint.spot) != null, "%s hint has a spot" % hint.name)
		done.append(String(hint.done_flag))
	for f in ["photo_matched", "gears_turned", "seating_done", "bureau_open", "wine_open", "bells_rung"]:
		check(f in done, "a hint for %s" % f)


func test_dining_hall_solo_playthrough() -> void:
	await _start_solo()
	var p := player(0)
	check(GameState.solo, "solo")
	_put_back_moved()
	await tree.create_timer(1.8).timeout
	for path in ["Sideboard/Drawer/LargeGear", "MediumGear", "SmallGear"]:
		(node(path) as Pickup).press(p)
	var board: GearBoard = node("GearCase/Board")
	for k in 3:
		_hold(p, [&"gear_large", &"gear_small", &"gear_medium"][k])
		board.pegs[k + 1].press(p)
	(node("GearCase/Board/Crank") as GearCrank).press(p)
	check(GameState.get_flag(&"gears_turned"), "solo: the gear train turns")
	await _seat_guests()
	await tree.create_timer(2.0).timeout
	(node("Epergne/StartingHandle") as Pickup).press(p)
	_hold(p, &"starting_handle")
	(node("BellEngine/Start/Handle/HandleSocket") as ItemSocket).press(p)
	var tg: Telegraph = node("Telegraph")
	tg.time_scale = 20.0
	tg.press(p)
	await tg.finished
	check_eq(get_tree_dropped(&"ticker_tape").size(), 1, "solo: the tape")
	var lock: CodeLock = node("Bureau/BureauLock/Lock")
	for i in 4:
		lock.dials[i].value = lock.code[i]
	lock._check()
	var sc: Swivel = node("ShadowSet/Sculpture")
	while not sc.is_right():
		sc.press(p)
	var pad: Keypad = node("WineCabinet/WineLock/Keypad")
	for ch in "742✓":
		pad.key_pressed(ch, p)
	await tree.create_timer(1.6).timeout
	(node("WineCabinet/Marbles") as Pickup).press(p)
	_hold(p, &"marbles")
	(node("BellEngine/MarbleSocket") as ItemSocket).press(p)
	var engine: BellEngine = node("BellEngine")
	check(engine.is_ready(), "solo: handle and marbles in")
	await _ring_tune(engine, TUNE)
	check(GameState.get_flag(&"bells_rung"), "a solo player rings the tune (slower marbles)")
