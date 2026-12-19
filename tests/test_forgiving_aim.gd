extends TestCase
## Using things shouldn't need pixel-perfect aim: a crosshair a little off a keyhole still
## finds it, and so does a close-up cursor just past the edge of a small part.


func test_crosshair_a_little_off_still_finds_the_socket() -> void:
	main().change_level("res://scenes/levels/greenhouse.tscn")
	await frames(3)
	var p := player(0)
	var stem: ItemSocket = node("ValveStem")
	p.global_position = Vector3(3.4, 0, 1.62)
	await physics_frames(2)
	# Aim about three degrees beside it.
	p.face_point(stem.global_position + Vector3(0, 0, 0.055))
	await physics_frames(1)
	await frames(2)
	check(p.focused == stem, "three degrees off: still the valve stem (focus %s)" % [p.focused])
	p.face_point(stem.global_position + Vector3(0, 0, 0.6))
	await physics_frames(1)
	await frames(2)
	check(p.focused != stem, "but not from well away (focus %s)" % [p.focused])


func test_cursor_just_off_a_small_part_still_picks_it() -> void:
	main().change_level("res://scenes/levels/greenhouse.tscn")
	await frames(3)
	var p := player(0)
	await inspect(p, node("MazeStand/MarbleMaze"))
	check_eq(p.state, Player.State.INSPECT, "inspecting the maze")
	var knob: TiltKnob = node("MazeStand/MarbleMaze/KnobS")
	await aim_cursor_at(p, knob)
	check(p._pick_at(p.cursor) == knob, "dead on the knob")
	var pos := p.cursor
	while p._pick_at(pos) == knob and pos.y < p.cursor.y + 200:
		pos.y += 1.0
	pos.y += 4.0 * p.view.size.y / 1080.0
	check(p._pick_at(pos) != knob, "just past the knob's edge, an exact pick misses")
	check(p.pick_part(pos) == knob, "but the forgiving pick still finds it")
