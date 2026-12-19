extends TestCase
## The third room, a puzzle web: portrait → cabinet → winding key; bird silhouettes + programme +
## bird print → bench → cylinder; needles → gramophone → hummed phrase → harp → fallboard key;
## music box tune → organ and piano duet → conservatory.

const MUSIC := "res://scenes/levels/music_room.tscn"
const TUNE := [4, 2, 3, 1, 2, 0]
const HARP := [2, 4, 0, 3]


func _to_music() -> void:
	main().change_level(MUSIC)
	await frames(3)
	if main().players.size() > 1:
		player(1).global_position = Vector3(-1.0, 0, 2.6)  # out of the way of the spawn spots
	await physics_frames(2)


func _aim_dial(p: Player, dial: Node3D) -> void:
	p.view.snap_camera()
	p.cursor = p.view.camera.unproject_position(dial.global_position + dial.global_basis.z * 0.02)
	await frames(2)


func test_vault_ladder_leads_upstairs() -> void:
	main().change_level("res://scenes/levels/gadget_room.tscn")
	await frames(3)
	GameState.set_flag(&"vault_open")
	await tree.create_timer(3.5).timeout  # the vault door swings open
	var a := player(0)
	var b := player(1)
	a.global_position = Vector3(-0.4, 0, -3.5)
	b.global_position = Vector3(0.45, 0, -3.6)
	await physics_frames(5)
	check(level().scene_file_path.ends_with("gadget_room.tscn"), "nobody leaves before reading the last card")
	await stand_before(a, node("FinalCard"), 0.55)
	await tap(a, &"interact")
	check_eq(a.state, Player.State.READ, "reading the card in the vault")
	check(GameState.get_flag(&"final_card_read"), "reading it marks it read")
	await physics_frames(5)
	check(level().scene_file_path.ends_with("gadget_room.tscn"), "not whisked away mid-read")
	await tap(a, &"back")
	await physics_frames(5)
	await frames(3)
	check_eq(level().scene_file_path, MUSIC, "both in the vault: up the ladder to the music room")


func test_portrait_hides_cabinet_key() -> void:
	await _to_music()
	var p := player(0)
	var key: Pickup = node("CabinetKey")
	check(not key.is_pickable(), "key hidden behind the portrait")
	await walk_to(p, node("PortraitSlide"), 0.9, 0.0)
	await tap(p, &"interact")
	await tree.create_timer(0.5).timeout
	check(GameState.get_flag(&"portrait_moved"), "portrait slides aside")
	key.press(p)
	check(p.inventory.has(&"cabinet_key"), "took the cabinet key")
	var drawer: Drawer = node("Cabinet/Drawer")
	check(not drawer.can_use(), "cabinet drawer locked")
	await walk_to(p, node("Cabinet/Drawer/Moving/Keyhole"), 0.7, 0.0)
	await tap(p, &"interact")
	check(GameState.get_flag(&"cabinet_unlocked"), "key turns in the keyhole (focus %s)" % [p.focused])
	await physics_frames(2)
	await tap(p, &"interact")
	await tree.create_timer(0.5).timeout
	check(GameState.get_flag(&"cabinet_open"), "drawer slides open")
	(node("Cabinet/Drawer/Moving/WindingKey") as Pickup).press(p)
	check(p.inventory.has(&"winding_key"), "winding key from the drawer")


func _solve_cards() -> void:
	var g: PairsGame = node("Bench/BenchLock/Cards")
	for c in g.cards:
		c.matched = true
		c.set_up(true, false)
	GameState.set_flag(&"bench_open", true)


func test_bench_memory_cards() -> void:
	await _to_music()
	var p := player(0)
	var g: PairsGame = node("Bench/BenchLock/Cards")
	g.time_scale = 4.0
	check_eq(g.cards.size(), 6, "six cards: three shapes, three names")
	check(not (node("Bench/MusicCylinder") as Pickup).is_pickable(), "cylinder shut in the bench")
	await inspect(p, node("Bench/BenchLock"))
	check_eq(p.state, Player.State.INSPECT, "inspecting the bench")
	# A wrong pair turns back over.
	var a: PairsCard = g.cards[0]
	var wrong: PairsCard
	for c in g.cards:
		if c.pair != a.pair:
			wrong = c
			break
	await click_part(p, a)
	check(a.face_up, "a click turns a card over")
	await click_part(p, wrong)
	check(wrong.face_up, "the second card turns over")
	# (Polled: under load the headless run can lag behind real-time timers.)
	var waited := 0.0
	while (a.face_up or wrong.face_up or g.busy) and waited < 4.0:
		await tree.create_timer(0.1).timeout
		waited += 0.1
	check(not a.face_up and not wrong.face_up, "a wrong pair flips back")
	# Every shape with its name.
	for c in g.cards:
		if c.matched:
			continue
		var mate: PairsCard
		for d in g.cards:
			if d != c and d.pair == c.pair:
				mate = d
		# (The headless test view is only a few pixels wide, so outer cards are pressed directly.)
		c.press(p)
		mate.press(p)
		await frames(2)
		check(c.matched and mate.matched, "%s pair stays up" % c.pair)
	await frames(2)
	check(GameState.get_flag(&"bench_open"), "bench unlocks")
	await tap(p, &"back")
	await tree.create_timer(1.8).timeout
	check((node("Bench/MusicCylinder") as Pickup).is_pickable(), "cylinder can be taken")
	await walk_to(p, node("Bench/MusicCylinder"), 0.7, 0.0)
	p.face_point(node("Bench/MusicCylinder").global_position)
	await frames(2)
	await tap(p, &"interact")
	check(p.inventory.has(&"music_cylinder"), "took the cylinder from the open bench (focus %s)" % [p.focused])


func test_programme_points_at_the_bench_and_print() -> void:
	await _to_music()
	var prog: Readable = node("MusicStand/Desk/Programme")
	for want in ["Lark", "Owl", "Nightingale", "shape", "name", "print"]:
		check(want in prog.text, "programme mentions %s" % want)
	var p := player(0)
	await inspect(p, node("BirdPrint"))
	check(p.inspecting == node("BirdPrint"), "the bird print can be studied")
	check(GameState.has_journal("clue:" + String(level().get_path_to(node("BirdPrint")))) or GameState.journal.any(func(e: Dictionary) -> bool: return "nightingale" in String(e.text)), "print noted")


func test_music_box_needs_cylinder_and_key() -> void:
	await _to_music()
	var p := player(0)
	var box: MusicBox = node("MusicBox/Winder")
	await inspect(p, node("MusicBox"))
	check(not box.is_pickable(), "no crank until the winding key is fitted")
	p.inventory.add(item("winding_key"))
	await click_part(p, node("MusicBox/Winder/Crank/KeyHole"))
	check(GameState.get_flag(&"crank_fitted"), "winding key fitted")
	check(box.is_pickable(), "now the key can be turned")
	await click_part(p, box)
	check(not box.playing, "nothing plays without a cylinder")
	p.inventory.add(item("music_cylinder"))
	await click_part(p, node("MusicBox/CylinderBed"))
	check(GameState.get_flag(&"cylinder_placed"), "cylinder in its cradle")
	await click_part(p, box)
	check(box.playing, "winding it plays the tune")
	await tree.create_timer(box.note_gap * TUNE.size() + 0.8).timeout
	check(GameState.get_flag(&"tune_heard"), "the tune was heard")
	var entry: Array = GameState.journal.filter(func(e: Dictionary) -> bool: return e.title == "The music box tune")
	check_eq(entry.size(), 1, "tune written to the journal")
	if entry.size() == 1:
		check("Amethyst, Emerald, Sapphire, Amber, Emerald, Ruby" in String(entry[0].text), "jewels named in order")
	var pearls: Pickup = node("MusicBox/TuneDrawer/PearlNecklace")
	check(pearls.is_pickable(), "the little drawer's pearls are reachable")
	await click_part(p, pearls)
	check_eq(GameState.take, 220, "pearls added to the take")


func test_needles_and_gramophone_play_the_record() -> void:
	await _to_music()
	var p := player(0)
	var crank: Gramophone = node("Gramophone/Crank")
	check(not crank.can_use(), "no needle, no music")
	player(1).global_position = Vector3(1.5, 0, 0.5)
	p.global_position = Vector3(-1.2, 0, 2.15)
	p.velocity = Vector3.ZERO
	p.face_point(node("Needles").global_position)
	await physics_frames(2)
	await frames(2)
	p.face_point(node("Needles").global_position)
	await physics_frames(2)
	await frames(2)
	check(p.focused == node("Needles"), "needle tin spotted on the mantel (focus %s)" % [p.focused])
	await tap(p, &"interact")
	check(p.inventory.has(&"gramophone_needle"), "took the needles")
	await inspect(p, node("Gramophone"))
	await click_part(p, node("Gramophone/NeedleSocket"))
	check(GameState.get_flag(&"needle_fitted"), "needle on the tone arm")
	await click_part(p, crank)
	check(crank.playing, "the record plays")
	await tree.create_timer(crank.duration + 0.5).timeout
	check(GameState.get_flag(&"record_heard"), "record heard")
	check(GameState.journal.any(func(e: Dictionary) -> bool: return "hums four notes" in String(e.text)), "transcript in the journal")


func test_harp_answers_to_the_hummed_phrase() -> void:
	await _to_music()
	var p := player(0)
	var harp: HarpStrings = node("Harp/Strings")
	check_eq(harp.strings.size(), 5, "five coloured strings")
	check(not (node("HarpCase/FallboardKey") as Pickup).is_pickable(), "key shut in the case")
	await inspect(p, node("Harp"))
	for i in [0, 1, 2]:  # a wrong start
		await click_part(p, harp.strings[i])
	for i in HARP:
		await click_part(p, harp.strings[i])
	await tree.create_timer(1.2).timeout
	check(GameState.get_flag(&"harp_solved"), "the phrase opens the harp's case")
	await tap(p, &"back")
	await tree.create_timer(0.8).timeout
	(node("HarpCase/FallboardKey") as Pickup).press(p)
	check(p.inventory.has(&"fallboard_key"), "fallboard key")
	(node("PianoKeys/Fallboard/Keyhole") as ItemSocket).press(p)
	check(GameState.get_flag(&"fallboard_open"), "fallboard unlocked")


func test_piano_keys_locked_until_fallboard() -> void:
	await _to_music()
	var keys: NoteKeys = node("PianoKeys/Keys")
	check(not keys.has_air(), "fallboard locked over the keys")
	GameState.set_flag(&"fallboard_open")
	check(keys.has_air(), "keys free once it's open")


func _duet(organ_player: Player, piano_player: Player, gap := 0.2) -> void:
	var organ: NoteKeys = node("OrganKeys/Keys")
	var piano: NoteKeys = node("PianoKeys/Keys")
	for k in TUNE.size():
		var row := organ if k % 2 == 0 else piano
		var who := organ_player if k % 2 == 0 else piano_player
		row.keys[TUNE[k]].press(who)
		await tree.create_timer(gap).timeout


func test_duet_needs_both_instruments() -> void:
	await _to_music()
	GameState.set_flag(&"fallboard_open")
	var a := player(0)
	var b := player(1)
	var organ: NoteKeys = node("OrganKeys/Keys")
	for n in TUNE:
		organ.key_pressed(n, a)
	check(not GameState.get_flag(&"organ_solved"), "the organ alone can't play the duet")
	# Played by clicking, one player at each instrument.
	await inspect(a, node("OrganKeys"))
	await inspect(b, node("PianoKeys"))
	check(b.inspecting == node("PianoKeys"), "at the piano (focus %s, inspecting %s)" % [b.focused, b.inspecting])
	var piano: NoteKeys = node("PianoKeys/Keys")
	for k in TUNE.size():
		if k % 2 == 0:
			await click_part(a, organ.keys[TUNE[k]])
			check(a.hovered_part == organ.keys[TUNE[k]], "organ key %d under the cursor (got %s)" % [k, a.hovered_part])
		else:
			await click_part(b, piano.keys[TUNE[k]])
			check(b.hovered_part == piano.keys[TUNE[k]], "piano key %d under the cursor (got %s)" % [k, b.hovered_part])
		check_eq((node("Duet") as Duet).step, k + 1, "duet step")
	await tree.create_timer(1.2).timeout
	check(GameState.get_flag(&"organ_solved"), "organ leads, piano answers: the duet opens the doors")
	await tree.create_timer(2.6).timeout
	check((node("ConservatoryDoorL") as FlagMover).done, "conservatory doors open")


func test_duet_too_slow_in_coop() -> void:
	await _to_music()
	GameState.set_flag(&"fallboard_open")
	var duet: Duet = node("Duet")
	duet.window = 0.3
	await _duet(player(0), player(1), 0.5)
	await tree.create_timer(1.2).timeout
	check(not GameState.get_flag(&"organ_solved"), "too slow between notes: the tune falls apart")
	duet.window = 3.5
	await _duet(player(0), player(1), 0.1)
	await tree.create_timer(1.2).timeout
	check(GameState.get_flag(&"organ_solved"), "in time it works")


func test_wrong_notes_dont_open() -> void:
	await _to_music()
	GameState.set_flag(&"fallboard_open")
	var organ: NoteKeys = node("OrganKeys/Keys")
	var piano: NoteKeys = node("PianoKeys/Keys")
	organ.key_pressed(4, null)
	organ.key_pressed(2, null)  # wrong instrument
	check_eq((node("Duet") as Duet).step, 0, "the piano must answer")
	organ.key_pressed(4, null)
	piano.key_pressed(2, null)
	piano.key_pressed(3, null)  # wrong turn again
	check_eq((node("Duet") as Duet).step, 0, "start again")
	await _duet(null, null, 0.05)
	await tree.create_timer(1.2).timeout
	check(GameState.get_flag(&"organ_solved"), "then the whole duet counts")


func test_three_valuables() -> void:
	await _to_music()
	var loot := 0
	for n in level().find_children("*", "Pickup", true, false):
		var pk := n as Pickup
		if pk.item and pk.item.loot_value > 0:
			loot += 1
	check_eq(loot, 3, "three valuables in the music room")


func test_music_room_solo_playthrough() -> void:
	InputRouter.reset()
	main().start_game(1, true)
	await frames(3)
	await _to_music()
	var p := player(0)
	(node("PortraitSlide") as Drawer).nudge(p, 1)
	await tree.create_timer(0.5).timeout
	(node("CabinetKey") as Pickup).press(p)
	(node("Cabinet/Drawer/Moving/Keyhole") as ItemSocket).press(p)
	(node("Cabinet/Drawer") as Drawer).nudge(p, 1)
	await tree.create_timer(0.5).timeout
	(node("Cabinet/Drawer/Moving/WindingKey") as Pickup).press(p)
	_solve_cards()
	await frames(2)
	(node("Bench/MusicCylinder") as Pickup).press(p)
	check_eq(p.inventory.size(), 2, "carrying cylinder and winding key")
	for i in p.inventory.size():
		if p.inventory.items[i].id == &"winding_key":
			p.inventory.held = i
	(node("MusicBox/Winder/Crank/KeyHole") as ItemSocket).press(p)
	(node("MusicBox/CylinderBed") as ItemSocket).press(p)
	var box: MusicBox = node("MusicBox/Winder")
	box.press(p)
	await tree.create_timer(box.note_gap * TUNE.size() + 0.8).timeout
	check(GameState.get_flag(&"tune_heard"), "tune heard solo")
	# The gramophone and the harp: the fallboard key.
	(node("Needles") as Pickup).press(p)
	(node("Gramophone/NeedleSocket") as ItemSocket).press(p)
	var crank: Gramophone = node("Gramophone/Crank")
	crank.press(p)
	await tree.create_timer(crank.duration + 0.5).timeout
	check(GameState.get_flag(&"record_heard"), "record heard solo")
	var harp: HarpStrings = node("Harp/Strings")
	for i in HARP:
		harp.strings[i].press(p)
	await tree.create_timer(1.6).timeout
	(node("HarpCase/FallboardKey") as Pickup).press(p)
	(node("PianoKeys/Fallboard/Keyhole") as ItemSocket).press(p)
	check(GameState.get_flag(&"fallboard_open"), "fallboard open solo")
	# Solo: no clock on the duet, so one player walks between organ and piano.
	(node("Duet") as Duet).window = 0.01
	await _duet(p, p, 0.1)
	await tree.create_timer(1.2).timeout
	check(GameState.get_flag(&"organ_solved"), "solo player opens the conservatory")


func test_save_and_continue_in_music_room() -> void:
	await _to_music()
	var a := player(0)
	(node("MusicBox/CylinderBed") as ItemSocket).place(item("music_cylinder"))
	(node("MusicBox/Winder/Crank/KeyHole") as ItemSocket).place(item("winding_key"))
	(node("PortraitSlide") as Drawer).nudge(a, 1)
	(node("SilverBaton") as Pickup).press(a)
	_solve_cards()
	await tree.create_timer(0.6).timeout
	main().save_now()
	var data := SaveSystem.read()
	main().start_game(2, true, data)
	await frames(3)
	await physics_frames(2)
	check_eq(level().scene_file_path, MUSIC, "continues in the music room")
	check((node("MusicBox/CylinderBed") as ItemSocket).placed != null, "cylinder still in the box")
	check((node("MusicBox/Winder") as MusicBox).is_pickable(), "winding key still fitted")
	check((node("PortraitSlide") as Drawer).amount > 0.9, "portrait still slid aside")
	check((node("Bench/LidHinge") as FlagMover).done, "bench still open")
	check(level().get_node_or_null("SilverBaton") == null, "baton stays taken")
	check_eq(GameState.take, 90, "baton in the take")
