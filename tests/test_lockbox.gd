extends TestCase


func _lockbox() -> CombinationLockbox:
	return level().get_node("Lockbox")


func test_focus_and_inspect() -> void:
	var p := player(0)
	var box := _lockbox()
	await stand_before(p, box)
	check_eq(p.focused, box, "centre dot focuses the lockbox")
	await tap(p, &"interact")
	check_eq(p.state, Player.State.INSPECT, "interact enters inspect")
	check_eq(box.occupant, p, "lockbox is occupied by P1")
	await tap(p, &"back")
	check_eq(p.state, Player.State.WALK, "back exits inspect")
	check(box.occupant == null, "lockbox released")


func test_partner_cannot_take_occupied_box() -> void:
	var box := _lockbox()
	await stand_before(player(0), box)
	await tap(player(0), &"interact")
	await stand_before(player(1), box, 1.2)
	await tap(player(1), &"interact")
	check_eq(player(1).state, Player.State.WALK, "P2 stays walking while P1 inspects")


func test_nudge_dials_to_code_opens_box() -> void:
	var p := player(0)
	var box := _lockbox()
	await stand_before(p, box)
	await tap(p, &"interact")
	for i in box.dials.size():
		var d: Dial = box.dials[i]
		await aim_cursor_at(p, d)
		check_eq(p.hovered_part, d, "cursor hovers dial %d" % (i + 1))
		for n in box.code[i]:
			await tap(p, &"nudge_right")
		check_eq(d.value, box.code[i], "dial %d set by nudging" % (i + 1))
	check(box.is_solved, "correct code solves the box")
	check(GameState.get_flag(&"lockbox_open"), "solved flag set")


func test_drag_turns_dial() -> void:
	var p := player(0)
	var box := _lockbox()
	await stand_before(p, box)
	await tap(p, &"interact")
	var d: Dial = box.dials[0]
	await aim_cursor_at(p, d)
	p.input.v_down[&"interact"] = true
	await frames(2)
	check_eq(p.dragging_part, d, "press on dial starts drag")
	for i in 10:
		p.input.v_cursor = Vector2(18, 0)  # ~0.22 rad per frame
		await frames(1)
	p.input.v_down[&"interact"] = false
	await frames(2)
	check(p.dragging_part == null, "release ends drag")
	check_eq(d.value, 3, "dragging ~2.2 rad lands on 3")


func test_wrong_code_stays_locked() -> void:
	var box := _lockbox()
	box.dials[0].value = 4
	box.dials[1].value = 1
	box.dials[2].value = 3
	box._on_dial_changed()
	check(not box.is_solved, "wrong code does not open")


func test_dial_lights_its_current_number() -> void:
	var d: Dial = _lockbox().dials[0]
	d.value = 3
	check(d._labels.size() == d.positions, "a label per position")
	check(d._labels[3].scale.x > 1.1, "the set number is enlarged")
	check(is_equal_approx(d._labels[0].scale.x, 1.0), "the others are not")
	d.nudge(player(0), 1)
	await tree.create_timer(0.4).timeout
	check(d._labels[4].scale.x > 1.1 and is_equal_approx(d._labels[3].scale.x, 1.0),
		"the light follows a nudge")
