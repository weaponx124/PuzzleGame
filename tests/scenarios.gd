extends TestCase
## Named setups used by tools/capture.sh to render screenshots for visual review.


func run(scenario: String, scene_tree: SceneTree) -> void:
	tree = scene_tree
	await frames(3)
	var lockbox: Node3D = level().get_node("Lockbox")
	match scenario:
		"overview":
			player(0).face_point(lockbox.global_position)
			player(1).face_point(Vector3(2.9, 1.5, -0.4))
		"inspect":
			await stand_before(player(0), lockbox)
			await tap(player(0), &"interact")
			player(1).face_point(lockbox.global_position + Vector3(0, 0.1, 0))
			await aim_cursor_at(player(0), lockbox.get_node("Dial2"))
		"solved":
			await stand_before(player(0), lockbox)
			await tap(player(0), &"interact")
			for i in 3:
				lockbox.dials[i].value = lockbox.code[i]
			lockbox._on_dial_changed()
			await tree.create_timer(1.6).timeout
			await aim_cursor_at(player(0), lockbox.get_node("Dial3"))
			player(1).face_point(lockbox.global_position)
		"solo":
			main().start_game(1, true)
			await frames(3)
			player(0).face_point(level().get_node("Lockbox").global_position)
		"solo_partner":
			main().start_game(1, true)
			await frames(3)
			main().set_test_partner(true)
			await frames(2)
			var box: Node3D = level().get_node("Lockbox")
			await stand_before(player(0), box)
			await tap(player(0), &"interact")
			main().swap_control()
			player(1).face_point(box.global_position)
		"clock":
			# P1 has placed the gear; compartment open with the key. P2 examines the poem.
			player(0).inventory.add(item("brass_gear"))
			await inspect(player(0), level().get_node("ClockPanel"))
			await click_part(player(0), level().get_node("ClockPanel/GearSocket"))
			await tree.create_timer(1.8).timeout
			await aim_cursor_at(player(0), level().get_node("ClockPanel/BrassKey"))
			player(1).inventory.add(item("poem"))
			await tap(player(1), &"inventory")
		"drawer":
			GameState.set_flag(&"drawer_unlocked")
			level().get_node("Keyhole").place(item("brass_key"))
			var drawer: Drawer = level().get_node("DeskDrawer")
			drawer._animate_to(1.0)
			await tree.create_timer(0.6).timeout
			await walk_to(player(0), drawer, 0.75, -0.1)
			player(0).face_point(drawer.get_node("Moving/Poem").global_position)
			player(1).inventory.add(item("brass_gear"))
			await tap(player(1), &"inventory")
			player(1).examine_stage.rotate_x(-0.6)
			player(1).examine_stage.rotate_y(0.5)
		"together":
			await inspect(player(0), level().get_node("LeverPanel"))
			await drag_part(player(0), level().get_node("LeverPanel/Lever"), Vector2(0, 260), 10, false)
			await inspect(player(1), level().get_node("ButtonPanel"))
			await aim_cursor_at(player(1), level().get_node("ButtonPanel/Button"))
		"exit":
			GameState.set_flag(&"exit_open")
			await tree.create_timer(2.6).timeout
			player(0).global_position = Vector3(-1.0, 0, -0.5)
			player(0).face_point(Vector3(1.2, 1.0, 2.5))
			player(1).global_position = Vector3(1.0, 0, -1.0)
			player(1).face_point(Vector3(1.8, 1.4, -2.5))
		_:
			push_error("unknown scenario: " + scenario)
	for v in main().views:
		v.snap_camera()
