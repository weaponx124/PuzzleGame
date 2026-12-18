extends TestCase


func test_take_reward_from_solved_lockbox() -> void:
	var p := player(0)
	var box: CombinationLockbox = node("Lockbox")
	await inspect(p, box)
	check(p.pick_part(p.view.camera.unproject_position(box.reward.global_position)) == null,
		"reward can't be taken through the closed lid")
	await solve_lockbox()
	await click_part(p, box.reward)
	check(p.inventory.has(&"brass_gear"), "gear taken from the open box")
	check_eq(p.inventory.held_item().id, &"brass_gear", "new item is held")


func test_pickup_while_walking() -> void:
	var p := player(0)
	var pick := Pickup.spawn(item("brass_key"), level(), Vector3(0, 0, 0.5))
	await frames(2)
	p.global_position = Vector3(0, 0, 1.2)
	await physics_frames(2)
	p.face_point(pick.global_position)
	await frames(2)
	check_eq(p.focused, pick, "dropped item is focusable")
	await tap(p, &"interact")
	check(p.inventory.has(&"brass_key"), "walk-mode pickup")
	check(not is_instance_valid(pick) or pick.is_queued_for_deletion(), "pickup removed from world")


func test_give_item_to_partner() -> void:
	var a := player(0)
	var b := player(1)
	a.inventory.add(item("brass_gear"))
	a.global_position = Vector3(0, 0, 1.0)
	b.global_position = Vector3(0, 0, -0.3)
	await physics_frames(2)
	a.face_point(b.global_position + Vector3(0, 1.2, 0))
	await frames(2)
	check(a.focused is HandoffTarget, "looking at partner focuses the handoff")
	await tap(a, &"interact")
	check(a.inventory.is_empty(), "giver no longer has it")
	check(b.inventory.has(&"brass_gear"), "partner received it")


func test_cannot_give_with_empty_hands() -> void:
	var a := player(0)
	var b := player(1)
	b.global_position = Vector3(0, 0, -0.3)
	a.global_position = Vector3(0, 0, 1.0)
	await physics_frames(2)
	a.face_point(b.global_position + Vector3(0, 1.2, 0))
	await frames(2)
	check(a.focused == null or not a.focused.can_interact(a), "nothing to give")


func test_drop_and_partner_picks_up() -> void:
	var a := player(0)
	var b := player(1)
	a.inventory.add(item("poem"))
	a.global_position = Vector3(0, 0, 0.8)
	a.face_point(Vector3(0, 1.0, -1.0))
	await physics_frames(2)
	await tap(a, &"back")
	check(a.inventory.is_empty(), "dropped")
	var dropped: Pickup = null
	for c in level().get_children():
		if c is Pickup:
			dropped = c
	check(dropped != null, "pickup spawned in the world")
	if dropped == null:
		return
	check(dropped.global_position.y < 0.1, "lies on the floor")
	a.global_position = Vector3(-2, 0, 1.5)  # step aside
	b.global_position = dropped.global_position + Vector3(0, 0, 0.9)
	await physics_frames(2)
	b.face_point(dropped.global_position)
	await frames(2)
	await tap(b, &"interact")
	check(b.inventory.has(&"poem"), "partner picked it up")


func test_drop_against_wall_stays_in_room() -> void:
	var a := player(0)
	a.inventory.add(item("brass_key"))
	a.global_position = Vector3(2.6, 0, 0.5)  # facing the east wall, 0.4 m away
	a.face_point(Vector3(4, 1.0, 0.5))
	await physics_frames(2)
	await tap(a, &"back")
	for c in level().get_children():
		if c is Pickup:
			check(c.global_position.x < 3.0, "item not dropped inside the wall")


func test_examine_turns_and_cycles_items() -> void:
	var p := player(0)
	p.inventory.add(item("brass_gear"))
	p.inventory.add(item("poem"))
	await frames(1)
	await tap(p, &"inventory")
	check_eq(p.state, Player.State.EXAMINE, "inventory button examines held item")
	check_eq(p.examine_stage.get_child_count(), 1, "item model shown")
	var before := p.examine_stage.global_basis
	p.input.v_down[&"interact"] = true
	await frames(2)
	for i in 8:
		p.input.v_cursor = Vector2(15, 5)
		await frames(1)
	p.input.v_down[&"interact"] = false
	await frames(2)
	check(not p.examine_stage.global_basis.is_equal_approx(before), "drag turns the item")
	var held_before := p.inventory.held_item()
	await tap(p, &"nudge_right")
	check(p.inventory.held_item() != held_before, "nudge switches to the other item")
	await tap(p, &"back")
	check_eq(p.state, Player.State.WALK, "back puts it away")
	check(not p.examine_stage.visible, "model hidden again")


func test_socket_rejects_wrong_item_and_accepts_right_one() -> void:
	var p := player(0)
	var clock: Inspectable = node("ClockPanel")
	var socket: ItemSocket = node("ClockPanel/GearSocket")
	p.inventory.add(item("poem"))
	await inspect(p, clock)
	await click_part(p, socket)
	check(socket.placed == null, "poem rejected")
	check(p.inventory.has(&"poem"), "rejected item kept")
	check(p.message.contains("doesn't fit"), "player told why")
	p.inventory.add(item("brass_gear"))
	await click_part(p, socket)
	check(socket.placed != null, "gear placed")
	check(not p.inventory.has(&"brass_gear"), "gear used up")
	check(GameState.get_flag(&"gear_placed"), "flag set")
