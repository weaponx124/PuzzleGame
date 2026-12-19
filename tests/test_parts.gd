extends TestCase


func test_clock_compartment_gives_key_only_after_gear() -> void:
	var p := player(0)
	var clock: Inspectable = node("ClockPanel")
	var key: Pickup = node("ClockPanel/BrassKey")
	await inspect(p, clock)
	await aim_cursor_at(p, key)
	check(p.hovered_part != key, "key not reachable while compartment is shut")
	p.inventory.add(item("brass_gear"))
	await click_part(p, node("ClockPanel/GearSocket"))
	await tree.create_timer(1.6).timeout
	check((node("ClockPanel/CompartmentDoor") as FlagMover).done, "compartment opened")
	await click_part(p, key)
	check(p.inventory.has(&"brass_key"), "key taken")


func test_drawer_locked_until_key_used() -> void:
	var p := player(0)
	var drawer: Drawer = node("DeskDrawer")
	await walk_to(p, drawer, 0.7)
	check_eq(p.focused, drawer, "drawer focused while walking")
	await tap(p, &"interact")
	await frames(25)
	check(not drawer.is_open, "locked drawer stays shut")
	check(p.message.contains("locked"), "player told it's locked")

	var keyhole: ItemSocket = node("Keyhole")
	p.inventory.add(item("brass_key"))
	await walk_to(p, keyhole, 0.7)
	check_eq(p.focused, keyhole, "keyhole focused")
	await tap(p, &"interact")
	check(GameState.get_flag(&"drawer_unlocked"), "key unlocks drawer")

	await walk_to(p, drawer, 0.7)
	await tap(p, &"interact")
	await tree.create_timer(0.5).timeout
	check(drawer.is_open, "drawer opens")


func test_closed_drawer_hides_its_contents() -> void:
	var p := player(0)
	var slide: Pickup = node("DeskDrawer/Moving/Slide")
	await walk_to(p, node("DeskDrawer"), 0.7)
	p.face_point(slide.global_position)
	await frames(2)
	check(p.focused != slide, "can't take the slide through the closed drawer")
	GameState.set_flag(&"drawer_unlocked")
	(node("DeskDrawer") as Drawer)._animate_to(1.0)
	await tree.create_timer(0.5).timeout
	p.face_point(slide.global_position)
	await frames(2)
	check_eq(p.focused, slide, "slide reachable once open")


func test_drawer_drag_in_closeup() -> void:
	# Drawers also work by dragging; exercise via direct part calls.
	var drawer: Drawer = node("DeskDrawer")
	GameState.set_flag(&"drawer_unlocked")
	drawer.begin_drag(player(0))
	for i in 10:
		drawer.drag(player(0), Vector2(0, 30))
	drawer.end_drag(player(0))
	await tree.create_timer(0.5).timeout
	check(drawer.is_open, "dragging pulls it open")


func test_button_press_animates_and_signals() -> void:
	await lever_rig()
	var p := player(0)
	var button: PushButton = node("ButtonPanel/Button")
	var count := [0]
	button.pressed.connect(func(_pl: Node) -> void: count[0] += 1)
	await inspect(p, node("ButtonPanel"))
	await click_part(p, button)
	check_eq(count[0], 1, "button pressed once")


func test_spring_lever_returns_when_released_in_coop() -> void:
	await lever_rig()
	var p := player(0)
	var lever: Lever = node("LeverPanel/Lever")
	await inspect(p, node("LeverPanel"))
	await drag_part(p, lever, Vector2(0, 260), 10, false)
	check(lever.is_on, "lever on while held")
	p.input.v_down[&"interact"] = false
	await tree.create_timer(0.4).timeout
	check(not lever.is_on, "springs back when released")
	check(not lever.latched, "no latch in co-op")


func test_two_part_lock_needs_both_players() -> void:
	await lever_rig()
	var a := player(0)
	var b := player(1)
	var lever: Lever = node("LeverPanel/Lever")
	await inspect(b, node("ButtonPanel"))
	await click_part(b, node("ButtonPanel/Button"))
	check(not GameState.get_flag(&"rig_open"), "button alone does nothing")
	check(b.message != "", "presser gets feedback")

	await inspect(a, node("LeverPanel"))
	await drag_part(a, lever, Vector2(0, 260), 10, false)  # keep holding
	check(lever.is_on, "A holds the lever")
	await click_part(b, node("ButtonPanel/Button"))
	check(GameState.get_flag(&"rig_open"), "exit opens with both")
	a.input.v_down[&"interact"] = false
	await frames(2)


func test_lever_toggle_by_click_when_not_spring() -> void:
	await lever_rig()
	var lever: Lever = node("LeverPanel/Lever")
	lever.spring_return = false
	var p := player(0)
	await inspect(p, node("LeverPanel"))
	await click_part(p, lever)
	await tree.create_timer(0.3).timeout
	check(lever.is_on, "click throws a normal lever")
	await tap(p, &"nudge_left")
	await tree.create_timer(0.3).timeout
	check(not lever.is_on, "nudge throws it back")


func test_flag_mover_already_set_snaps() -> void:
	GameState.set_flag(&"exit_open")
	var door: FlagMover = node("ExitDoor")
	await tree.create_timer(2.6).timeout
	check(door.done, "door opened")
	check(absf(door.rotation_degrees.y - 95.0) < 1.0, "door at open angle")
