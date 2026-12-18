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
		_:
			push_error("unknown scenario: " + scenario)
	for v in main().views:
		v.snap_camera()
