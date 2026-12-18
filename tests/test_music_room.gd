extends TestCase
## The third room: portrait and cabinet, bird-dial bench, music box, organ duet.

const MUSIC := "res://scenes/levels/music_room.tscn"
const TUNE := [4, 2, 3, 1, 2, 0]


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


func test_bird_dials_open_the_bench() -> void:
	await _to_music()
	var p := player(0)
	var lock: CodeLock = node("Bench/BenchLock/Lock")
	check_eq(lock.code, PackedInt32Array([1, 4, 3]), "owl 1, nightingale 4, lark 3")
	check(not (node("Bench/MusicCylinder") as Pickup).is_pickable(), "cylinder shut in the bench")
	await inspect(p, node("Bench/BenchLock"))
	check_eq(p.state, Player.State.INSPECT, "inspecting the bench lock")
	for i in 3:
		var dial: Dial = lock.dials[i]
		await _aim_dial(p, dial)
		check(p.hovered_part == dial, "cursor on dial %d (got %s)" % [i + 1, p.hovered_part])
		for n in lock.code[i]:
			await tap(p, &"nudge_right")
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


func test_programme_gives_the_bird_numbers() -> void:
	await _to_music()
	var prog: Readable = node("MusicStand/Desk/Programme")
	for want in ["Lark", "three", "Owl", "one", "Nightingale", "four"]:
		check(want in prog.text, "programme mentions %s" % want)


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


func _play_tune(p: Player) -> void:
	var keys: NoteKeys = node("OrganKeys/Keys")
	for n in TUNE:
		await click_part(p, keys.keys[n])


func test_organ_needs_bellows_held() -> void:
	await _to_music()
	var a := player(0)
	var b := player(1)
	await inspect(a, node("OrganKeys"))
	await _play_tune(a)
	check(not GameState.get_flag(&"organ_solved"), "no air: the organ stays silent")
	await inspect(b, node("Bellows"))
	var lever: Lever = node("Bellows/Lever")
	await drag_part(b, lever, Vector2(0, 260), 10, false)
	check(GameState.get_flag(&"bellows_on"), "partner pumps the bellows")
	await _play_tune(a)
	check(GameState.get_flag(&"organ_solved"), "tune played with air in the pipes")
	b.input.v_down[&"interact"] = false
	await tree.create_timer(0.5).timeout
	check(not lever.latched, "two players: the lever springs back")
	await tree.create_timer(2.5).timeout
	var door: FlagMover = node("ConservatoryDoorL")
	check(door.done, "conservatory doors open")


func test_wrong_notes_dont_open() -> void:
	await _to_music()
	GameState.set_flag(&"bellows_on")
	var keys: NoteKeys = node("OrganKeys/Keys")
	for n in [0, 1, 2, 3, 4, 5]:
		keys.key_pressed(n, null)
	check(not GameState.get_flag(&"organ_solved"), "a scale isn't the tune")
	for n in [5, 4, 2, 3, 1, 2, 0]:  # a wrong start, then the tune
		keys.key_pressed(n, null)
	check(GameState.get_flag(&"organ_solved"), "the last six notes count")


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
	var lock: CodeLock = node("Bench/BenchLock/Lock")
	for i in 3:
		lock.dials[i].value = lock.code[i]
	lock._check()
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
	# Solo: the bellows lever latches, so one person can pump and then play.
	await inspect(p, node("Bellows"))
	var lever: Lever = node("Bellows/Lever")
	await drag_part(p, lever, Vector2(0, 260))
	await tree.create_timer(0.4).timeout
	check(lever.latched, "bellows lever latches solo")
	check(GameState.get_flag(&"bellows_on"), "air stays on")
	await tap(p, &"back")
	await inspect(p, node("OrganKeys"))
	await _play_tune(p)
	check(GameState.get_flag(&"organ_solved"), "solo player opens the conservatory")


func test_save_and_continue_in_music_room() -> void:
	await _to_music()
	var a := player(0)
	(node("MusicBox/CylinderBed") as ItemSocket).place(item("music_cylinder"))
	(node("MusicBox/Winder/Crank/KeyHole") as ItemSocket).place(item("winding_key"))
	(node("PortraitSlide") as Drawer).nudge(a, 1)
	(node("SilverBaton") as Pickup).press(a)
	var lock: CodeLock = node("Bench/BenchLock/Lock")
	for i in 3:
		lock.dials[i].value = lock.code[i]
	lock._check()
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
