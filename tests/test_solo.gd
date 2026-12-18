extends TestCase


func _start_solo() -> void:
	InputRouter.reset()
	main().start_game(1, true)
	await frames(3)
	await physics_frames(2)


func test_solo_game_is_full_screen() -> void:
	await _start_solo()
	check_eq(main().players.size(), 1, "one body in solo")
	check(GameState.solo, "GameState.solo set")
	check(not main().views[1].visible, "second view hidden")


func test_solo_can_solve_lockbox() -> void:
	await _start_solo()
	var p := player(0)
	var box: CombinationLockbox = level().get_node("Lockbox")
	await stand_before(p, box)
	await tap(p, &"interact")
	for i in box.dials.size():
		await aim_cursor_at(p, box.dials[i])
		for n in box.code[i]:
			await tap(p, &"nudge_right")
	check(box.is_solved, "solo player opens the lockbox")


func test_test_partner_swap_control() -> void:
	await _start_solo()
	var m := main()
	m.set_test_partner(true)
	await frames(2)
	check_eq(m.players.size(), 2, "partner body spawned")
	check(m.views[1].visible, "split screen shown")

	var a := player(0)
	var b := player(1)
	var a_start := a.global_position
	var b_start := b.global_position
	m.swap_control()
	check(b.input == InputRouter.player(0), "controls moved to body 2")
	b.input.v_move = Vector2(0, 1)
	await physics_frames(20)
	b.input.v_move = Vector2.ZERO
	await physics_frames(2)
	check(b.global_position.distance_to(b_start) > 0.3, "controlled body moves")
	check(a.global_position.distance_to(a_start) < 0.01, "idle body stays put (moved %s, from %s to %s)" % [a.global_position.distance_to(a_start), a_start, a.global_position])

	m.set_test_partner(false)
	await frames(2)
	check_eq(m.players.size(), 1, "partner removed")
	check(a.input == InputRouter.player(0), "control returns to body 1")
	check(not m.views[1].visible, "back to full screen")


func test_idle_body_keeps_inspecting() -> void:
	await _start_solo()
	var m := main()
	m.set_test_partner(true)
	await frames(2)
	var box: CombinationLockbox = level().get_node("Lockbox")
	await stand_before(player(0), box)
	await tap(player(0), &"interact")
	m.swap_control()
	await frames(5)
	check_eq(player(0).state, Player.State.INSPECT, "body 1 stays at the lockbox after swap")
	check_eq(box.occupant, player(0), "lockbox still held by body 1")
