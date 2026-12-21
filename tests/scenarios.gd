extends TestCase
## Named setups used by tools/capture.sh to render screenshots for visual review.


func run(scenario: String, scene_tree: SceneTree) -> void:
	tree = scene_tree
	await frames(3)
	if scenario.begins_with("gadget") or scenario == "reading":
		main().change_level("res://scenes/levels/gadget_room.tscn")
		await frames(3)
	elif scenario.begins_with("music"):
		main().change_level("res://scenes/levels/music_room.tscn")
		await frames(3)
	elif scenario.begins_with("new_study"):
		main().change_level("res://scenes/levels/study.tscn")
		await frames(3)
	elif scenario.begins_with("greenhouse"):
		main().change_level("res://scenes/levels/greenhouse.tscn")
		await frames(3)
	elif scenario.begins_with("dining"):
		main().change_level("res://scenes/levels/dining_hall.tscn")
		await frames(3)
	if scenario.begins_with("closeups_"):
		await _closeups(scenario.trim_prefix("closeups_"))
		return
	var lockbox: Node3D = level().get_node_or_null("Lockbox")
	var L := level()
	match scenario:
		"new_study":  # from the door: desk and telephone ahead; P2 looks at the west wall
			player(0).global_position = Vector3(1.0, 0, 1.9)
			player(0).face_point(Vector3(0.2, 1.0, -2.4))
			player(1).global_position = Vector3(0.8, 0, 0.2)
			player(1).face_point(Vector3(-3.0, 1.3, -0.2))
			await physics_frames(2)
			await frames(4)
		"new_study_letter":  # P1 reads the letter on the desk; P2 at the globe
			L.get_node("Letter").interact(player(0))
			await inspect(player(1), L.get_node("GlobeBox"))
			await tree.create_timer(2.6).timeout
			await frames(2)
		"new_study_east":  # P1 at the curio shelves and globe; P2 at the pinboard and vent
			player(0).global_position = Vector3(0.6, 0, -0.4)
			player(0).face_point(Vector3(2.0, 1.2, -2.5))
			player(1).global_position = Vector3(1.0, 0, 0.2)
			player(1).face_point(Vector3(3.0, 0.9, 0.1))
			await physics_frames(2)
			await frames(4)
		"new_study_door":  # P1 by the fire looking at the door; P2 close up on the door clock
			player(0).global_position = Vector3(0.4, 0, 0.0)
			player(0).face_point(Vector3(-0.2, 1.1, 2.4))
			player(1).global_position = Vector3(1.2, 0, 1.55)
			player(1).face_point(Vector3(1.2, 1.35, 2.39))
			await physics_frames(2)
			await frames(4)
		"new_study_clocks":  # P1 close up on the door clock (its crown); P2 at the globe
			await inspect(player(0), L.get_node("ExitDoor/DoorClock"))
			await inspect(player(1), L.get_node("GlobeBox"))
			await tree.create_timer(2.6).timeout
			await frames(2)
		"new_study_phone":  # P1 answering R.'s call; P2 at the lockbox lid
			var phone: Telephone = L.get_node("PhoneStand/Telephone")
			await inspect(player(0), L.get_node("PhoneStand"))
			await click_part(player(0), phone.get_node("Handset"))
			await inspect(player(1), lockbox)
			await tree.create_timer(1.2).timeout
		"new_study_paintings":  # P1 circling differences on the copy; P2 looking at the original
			var pic: SpotDifference = L.get_node("Forgery/Door/Picture")
			await inspect(player(0), L.get_node("Forgery"))
			await click_part(player(0), pic.spots[0])
			await click_part(player(0), pic.spots[2])
			await inspect(player(1), L.get_node("Original"))
			await tree.create_timer(0.6).timeout
		"new_study_note":  # P1 at the pinboard with three corners pinned; P2 at the open vent
			for i in 3:
				L.get_node("Pinboard/Note/Slot%d/Socket" % i).place(item("note_piece_%d" % i))
			(L.get_node("Pinboard/Note/Slot0/Turner") as NoteTurner).press(player(0))
			GameState.set_flag(&"vent_open", true)
			await inspect(player(0), L.get_node("Pinboard"))
			await walk_to(player(1), L.get_node("Vent"), 1.0, 0.0)
			await tree.create_timer(1.6).timeout
		"new_study_mouse":  # P1 at the mouse hole (mouse nested, lever A down); P2 reading the blueprint
			(L.get_node("MouseHole/Nest") as ItemSocket).place(item("clockwork_mouse"))
			(L.get_node("MouseHole/LeverA") as Lever)._set_amount(1.0)
			await inspect(player(0), L.get_node("MouseHole"))
			await inspect(player(1), L.get_node("MousePlan"))
			await tree.create_timer(0.6).timeout
		"new_study_mouse_out":  # the mouse pops out of the vent; P2 sees it from across the room
			(L.get_node("MouseHole/Nest") as ItemSocket).place(item("clockwork_mouse"))
			for j in ["A", "C"]:
				(L.get_node("MouseHole/Lever" + j) as Lever)._set_amount(1.0)
			var wind: MouseRun = L.get_node("MouseHole/Wind")
			wind.speed = 40.0
			player(0).global_position = Vector3(2.0, 0, 0.95)
			player(0).face_point(Vector3(2.95, 0.2, 0.95))
			player(1).global_position = Vector3(-0.6, 0, 1.4)
			player(1).face_point(Vector3(1.6, 0.3, -1.6))
			await physics_frames(2)
			wind.run()
			var t := 0.0
			while wind.running and t < 6.0:
				await tree.create_timer(0.05).timeout
				t += 0.05
			# Hold the mouse where it popped out, for the picture.
			var runner: Node3D = L.get_node("MouseRunner")
			runner.global_transform = (L.get_node("MouseWays/Vent") as Node3D).global_transform
			runner.visible = true
			await frames(3)
		"new_study_solved":  # the celebration as the door opens
			GameState.set_flag(&"exit_open", true)
			player(0).global_position = Vector3(1.0, 0, 0.6)
			player(0).face_point(Vector3(1.2, 1.2, 2.5))
			await tree.create_timer(0.5).timeout
		"music":  # from the trapdoor: organ ahead, and the west wall
			player(0).global_position = Vector3(2.2, 0, 2.6)
			player(0).face_point(Vector3(-0.6, 1.4, -3.2))
			player(1).global_position = Vector3(1.0, 0, 0.5)
			player(1).face_point(Vector3(-3.6, 1.0, 0.3))
			await physics_frames(2)
			await frames(4)
		"music_harp":  # P1 at the harp, P2 at the gramophone with its needle fitted
			L.get_node("Gramophone/NeedleSocket").place(item("gramophone_needle"))
			await inspect(player(0), L.get_node("Harp"))
			await aim_cursor_at(player(0), L.get_node("Harp/Strings/String2"))
			await inspect(player(1), L.get_node("Gramophone"))
			await aim_cursor_at(player(1), L.get_node("Gramophone/Crank"))
		"music_harp_song":  # P1 studies the painting of the harp's song; P2 sees where it hangs in the parlour
			await inspect(player(0), L.get_node("HarpSong"))
			player(1).global_position = Vector3(-6.6, 0, 0.0)
			player(1).face_point(Vector3(-5.5, 1.4, -3.5))
			await tree.create_timer(1.5).timeout
			await frames(2)
		"music_piano":  # P1 at the open piano keys, P2 at the bird print
			GameState.set_flag(&"fallboard_open")
			await tree.create_timer(1.5).timeout
			await inspect(player(0), L.get_node("PianoKeys"))
			await inspect(player(1), L.get_node("BirdPrint"))
		"music_hunt":  # P1 at the bench memory cards (two turned up), P2 at the parlour's mantel clock; harp case open
			GameState.set_flag(&"harp_solved")
			await inspect(player(0), L.get_node("Bench/BenchLock"))
			(L.get_node("Bench/BenchLock/Cards/Card1") as PairsCard).set_up(true, false)
			(L.get_node("Bench/BenchLock/Cards/Card4") as PairsCard).set_up(true, false)
			player(1).global_position = Vector3(-7.4, 0, -0.4)
			player(1).face_point(Vector3(-8.6, 1.55, -0.4))
			await tree.create_timer(1.0).timeout
			await frames(2)
		"music_locked":  # the piano fallboard shut, the harp case shut
			player(0).global_position = Vector3(2.6, 0, -0.6)
			player(0).face_point(Vector3(3.45, 0.78, -0.6))
			player(1).global_position = Vector3(-2.4, 0, -1.9)
			player(1).face_point(Vector3(-3.2, 0.3, -2.5))
			await physics_frames(2)
			await frames(4)
		"music_east":
			player(0).global_position = Vector3(1.2, 0, -0.4)
			player(0).face_point(Vector3(3.6, 0.8, 0.0))
			player(1).global_position = Vector3(-1.5, 0, 1.0)
			player(1).face_point(Vector3(2.9, 1.0, -3.6))
			await physics_frames(2)
			await frames(4)
		"music_box":  # P1 at the music box mid-tune, P2 at the organ
			L.get_node("MusicBox/CylinderBed").place(item("music_cylinder"))
			L.get_node("MusicBox/Winder/Crank/KeyHole").place(item("winding_key"))
			await inspect(player(0), L.get_node("MusicBox"))
			(L.get_node("MusicBox/Winder") as MusicBox).play()
			await inspect(player(1), L.get_node("OrganKeys"))
			await tree.create_timer(1.0).timeout
			await frames(2)
		"music_bench":  # opened: bench, cabinet drawer, portrait, conservatory doors
			for f in [&"bench_open", &"cabinet_unlocked", &"portrait_moved", &"organ_solved"]:
				GameState.set_flag(f)
			(L.get_node("Cabinet/Drawer") as Drawer).nudge(player(0), 1)
			(L.get_node("PortraitSlide") as Swing).nudge(player(1), 1)
			player(0).global_position = Vector3(1.9, 0, 0.6)
			player(0).face_point(Vector3(3.3, 0.6, 0.6))
			player(1).global_position = Vector3(-5.8, 0, 0.2)
			player(1).face_point(Vector3(-4.2, 1.5, -1.2))
			await tree.create_timer(2.5).timeout
			await frames(2)
		"music_parlour":  # P1 in the archway looking into the parlour; P2 by the card table facing the portrait wall
			player(0).global_position = Vector3(-3.2, 0, 1.8)
			player(0).face_point(Vector3(-8.0, 1.2, -0.6))
			player(1).global_position = Vector3(-7.4, 0, 0.6)
			player(1).face_point(Vector3(-4.2, 1.3, -1.6))
			await physics_frames(2)
			await frames(4)
		"dining":  # from the door: the table and the bell engine; P2 looks at the fireplace and the chart
			player(0).global_position = Vector3(-3.7, 0, 2.6)
			player(0).face_point(Vector3(1.0, 1.0, -2.6))
			player(1).global_position = Vector3(0.6, 0, 2.6)
			player(1).face_point(Vector3(-4.8, 1.2, 0.6))
			await physics_frames(2)
			await frames(4)
		"dining_photo":  # the old photograph: everything in its place, seen from beside the frame
			for o in (L.get_node("Moved") as MovedSet).objects():
				if o.moved:
					o.position = o.home_position
					o.rotation_degrees = o.home_rotation
			player(1).global_position = Vector3(7.5, 0, -0.5)
			player(0).global_position = Vector3(4.4, 0, 2.3)
			player(0).face_point(Vector3(-2.2, 0.75, -0.6))
			await physics_frames(2)
			await frames(8)
			main().views[0].snap_camera()
			for i in 6:
				await tree.process_frame
			await RenderingServer.frame_post_draw
			main().views[0].viewport.get_texture().get_image().save_png("res://captures/dining_photo_raw.png")
		"dining_east":  # P1 at the engine and bureau; P2 at the photograph by the pantry door
			player(0).global_position = Vector3(1.4, 0, 0.6)
			player(0).face_point(Vector3(2.6, 1.3, -3.3))
			player(1).global_position = Vector3(2.6, 0, 1.4)
			player(1).face_point(Vector3(5.0, 1.5, 1.6))
			await physics_frames(2)
			await frames(4)
		"dining_pantry":  # P1 in the pantry doorway (gears, telegraph); P2 at the sculpture and its shadow
			player(0).global_position = Vector3(5.6, 0, 0.2)
			player(0).face_point(Vector3(7.4, 1.2, -3.3))
			player(1).global_position = Vector3(6.0, 0, -0.2)
			player(1).face_point(Vector3(9.0, 1.5, -1.7))
			await physics_frames(2)
			await frames(4)
		"dining_clerk":  # P1 looks down at the telegraph desk (pad, card); P2 reads the clerk's pad
			player(0).global_position = Vector3(8.2, 0, -2.3)
			player(0).face_point(Vector3(8.4, 0.78, -3.25))
			L.get_node("TelegraphDesk/ClerkPad").interact(player(1))
			await physics_frames(2)
			await tree.create_timer(1.0).timeout
			await frames(2)
		"dining_shadow":  # the sculpture turned to its mark: the digits on the east wall
			var sc := L.get_node("ShadowSet/Sculpture") as Swivel
			sc.step = sc.target
			player(0).global_position = Vector3(6.2, 0, 0.3)
			player(0).face_point(Vector3(9.0, 1.5, -1.7))
			player(1).global_position = Vector3(7.8, 0, 0.4)
			player(1).face_point(Vector3(9.0, 1.5, -1.9))
			await physics_frames(2)
			await frames(6)
		"dining_solved":  # cards seated, the epergne open, the engine's prize door open
			for f in [&"photo_matched", &"seating_done", &"gears_turned", &"bureau_open", &"wine_open", &"bells_rung"]:
				GameState.set_flag(f)
			player(0).global_position = Vector3(-1.6, 0, 1.9)
			player(0).face_point(Vector3(-0.4, 0.8, 0.0))
			player(1).global_position = Vector3(1.8, 0, -1.6)
			player(1).face_point(Vector3(1.6, 0.6, -3.2))
			await tree.create_timer(3.0).timeout
			await frames(2)
		"music_glasses":  # P1 at the glasses, tapping one quickly (the water shouldn't balloon); P2 at the card table
			await inspect(player(0), L.get_node("DrinksCabinet"))
			await inspect(player(1), L.get_node("CardTable"))
			var g: TuneGlass = L.get_node("DrinksCabinet/Glasses/Glass0")
			for i in 8:
				g.press(player(0))
				await tree.create_timer(0.05).timeout
			await tree.create_timer(0.15).timeout
			await frames(2)
		"music_cardnote":  # P1 hovering Lady W.'s note in the card-table close-up; P2 has clicked it open
			await inspect(player(0), L.get_node("CardTable"))
			await inspect(player(1), L.get_node("CardTable"))
			await aim_cursor_at(player(0), L.get_node("CardTable/NoteText/Read"))
			(L.get_node("CardTable/NoteText/Read") as NotePart).press(player(1))
			await tree.create_timer(2.6).timeout
			await frames(2)
		"music_portrait":  # P1 at the portrait, shut; P2 at the same spot after it swings open
			player(0).global_position = Vector3(-5.4, 0, -0.3)
			player(0).face_point(Vector3(-4.2, 1.45, -1.0))
			player(1).global_position = Vector3(-5.6, 0, 0.1)
			player(1).face_point(Vector3(-4.2, 1.45, -1.0))
			await physics_frames(2)
			await frames(4)
		"music_portrait_open":
			(L.get_node("PortraitSlide") as Swing).nudge(player(1), 1)
			player(0).global_position = Vector3(-5.4, 0, -0.3)
			player(0).face_point(Vector3(-4.2, 1.45, -1.0))
			player(1).global_position = Vector3(-5.6, 0, -1.6)
			player(1).face_point(Vector3(-4.2, 1.45, -0.9))
			await tree.create_timer(1.5).timeout
			await frames(2)
		"music_parlour_close":  # P1 at the glasses, P2 at the card table; clock set, cabinet open
			GameState.set_flag(&"parlour_clock_set")
			GameState.set_flag(&"portrait_moved")
			await inspect(player(0), L.get_node("DrinksCabinet"))
			await aim_cursor_at(player(0), L.get_node("DrinksCabinet/Glasses/Glass1"))
			await inspect(player(1), L.get_node("CardTable"))
			await tree.create_timer(2.6).timeout
			await frames(2)
		"music_mantel":  # P1 at the set mantel clock, door open on the key; P2 at the bird print
			GameState.set_flag(&"parlour_clock_set")
			GameState.set_flag(&"glasses_tuned")
			(L.get_node("PortraitSlide") as Swing).nudge(player(1), 1)
			player(0).global_position = Vector3(-7.6, 0, -0.4)
			player(0).face_point(Vector3(-8.6, 1.4, -0.4))
			player(1).global_position = Vector3(-5.6, 0, -0.6)
			player(1).face_point(Vector3(-4.2, 1.5, -1.0))
			await tree.create_timer(2.8).timeout
			await frames(2)
		"music_clock_close":  # P1 close up on the mantel clock and its crown
			await inspect(player(0), L.get_node("MantelClock"))
			await tree.create_timer(2.6).timeout
			await frames(2)
		"music_gramophone":  # P1 at the gramophone close up (speed knob, record label); P2 looks over the pond stones
			GameState.set_flag(&"needle_fitted")
			await inspect(player(0), L.get_node("Gramophone"))
			await tree.create_timer(2.6).timeout
			await frames(2)
		"music_cabinet":  # the drinks cabinet open on the needle tin
			GameState.set_flag(&"glasses_tuned")
			player(0).global_position = Vector3(-6.6, 0, -2.0)
			player(0).face_point(Vector3(-6.6, 0.4, -3.2))
			player(1).global_position = Vector3(-5.0, 0, 2.6)
			player(1).face_point(Vector3(-8.0, 1.0, 1.0))
			await tree.create_timer(2.8).timeout
			await frames(2)
		"greenhouse":  # from the door: pond and fountain; P2 looks at the pump house and orchid house
			player(0).global_position = Vector3(-2.2, 0, 3.4)
			player(0).face_point(Vector3(-0.5, 1.0, -2.5))
			player(1).global_position = Vector3(-1.3, 0, 0.6)
			player(1).face_point(Vector3(3.4, 1.2, -1.0))
			await physics_frames(2)
			await frames(4)
		"greenhouse_yard":  # from the gate: the fountain, glasshouse beyond; P2 looks at the maze and gazebo
			player(0).global_position = Vector3(-0.6, 0, 19.6)
			player(0).face_point(Vector3(-1.0, 1.2, 4.0))
			player(1).global_position = Vector3(-1.5, 0, 13.5)
			player(1).face_point(Vector3(8.0, 1.0, 14.0))
			await physics_frames(2)
			await frames(4)
		"greenhouse_stones":  # both players by the lily pond, looking down at the carved stepping stones
			player(0).global_position = Vector3(-6.5, 0, 15.2)
			player(0).face_point(Vector3(-6.5, 0.0, 12.6))
			player(1).global_position = Vector3(-6.5, 0, 6.6)
			player(1).face_point(Vector3(-7.4, 0.0, 9.6))
			await physics_frames(2)
			await frames(4)
		"greenhouse_almanac":  # P1 reads the almanac; P2 reads the marigold label
			L.get_node("PottingBench/Almanac").interact(player(0))
			GameState.set_flag(&"beds_watered")
			L.get_node("MarigoldBed/MarigoldLabel").interact(player(1))
			await tree.create_timer(1.0).timeout
			await frames(2)
		"greenhouse_gnomes":  # P1 by Sleepy looking up at the gazebo's cockerel; P2 by the Reader and the shadows
			player(0).global_position = Vector3(-3.0, 0, 9.0)
			player(0).face_point(Vector3(8.5, 6.4, 18.4))
			player(1).global_position = Vector3(-0.4, 0, 17.6)
			player(1).face_point(Vector3(-2.4, 0.3, 18.6))
			await physics_frames(2)
			await frames(4)
		"greenhouse_west":  # the pond and the potting shed; P2 at the gnomes
			player(0).global_position = Vector3(-1.5, 0, 14.0)
			player(0).face_point(Vector3(-7.5, 0.8, 11.5))
			player(1).global_position = Vector3(-0.5, 0, 18.5)
			player(1).face_point(Vector3(-7.0, 1.0, 16.5))
			await physics_frames(2)
			await frames(4)
		"greenhouse_deck":  # P1 up on the gazebo deck looking over the maze; P2 inside the maze
			player(0).global_position = Vector3(8.0, 2.25, 17.4)
			player(0).face_point(Vector3(6.0, 0.0, 10.0))
			player(1).global_position = Vector3(4.4, 0, 13.3)
			player(1).face_point(Vector3(4.4, 1.0, 9.0))
			await physics_frames(2)
			await frames(4)
		"greenhouse_north":  # the flower clock and the briars on the trellis; P2 at the planting plan
			player(0).global_position = Vector3(0.4, 0, -1.6)
			player(0).face_point(Vector3(1.0, 1.0, -3.6))
			player(1).global_position = Vector3(1.15, 0, 2.75)
			player(1).face_point(Vector3(1.15, 1.5, 3.97))
			await physics_frames(2)
			await frames(4)
		"greenhouse_briars":  # the briars thrashing: both players swatting shoots
			var thrash: WhackGame = L.get_node("Briars/Thrash")
			thrash.start()
			thrash.time_scale = 0.001
			thrash.hits = 3
			for i in [1, 2, 5, 6]:
				(thrash.targets[i] as WhackTarget).pop(30.0)
			player(0).global_position = Vector3(1.2, 0, -2.4)
			player(0).face_point(Vector3(1.55, 1.1, -3.6))
			player(1).global_position = Vector3(0.3, 0, -1.9)
			player(1).face_point(Vector3(1.55, 1.2, -3.6))
			await physics_frames(2)
			await tree.create_timer(0.6).timeout
			await frames(2)
		"greenhouse_maze":  # P1 at the marble maze; P2 at the marigold bed, its sprinkler spraying
			(L.get_node("MarigoldBed/Socket") as ItemSocket).place(load("res://items/sprinkler_rose.tres"))
			GameState.set_flag(&"beds_flowing")
			(L.get_node("MazeStand/MarbleMaze/Maze") as TiltMaze).tilt("S")
			await inspect(player(0), L.get_node("MazeStand/MarbleMaze"))
			player(1).global_position = Vector3(-2.1, 0, 2.7)
			player(1).face_point(Vector3(-3.5, 0.6, 1.4))
			await tree.create_timer(4.5).timeout
			await frames(2)
		"greenhouse_drained":  # pond drained, briars cut, flower clock open
			for f in [&"pond_drained", &"briars_cut", &"flower_clock_open"]:
				GameState.set_flag(f)
			player(0).global_position = Vector3(-1.4, 0, -0.2)
			player(0).face_point(Vector3(-2.8, 0.0, -0.6))
			player(1).global_position = Vector3(0.5, 0, -2.2)
			player(1).face_point(Vector3(0.4, 0.6, -3.1))
			await tree.create_timer(8.0).timeout
			await frames(2)
		"greenhouse_pipes":  # P1 at the pipework with water on; P2 at the flower clock
			GameState.set_flag(&"briars_cut")
			GameState.set_flag(&"valve_fitted")
			await inspect(player(0), L.get_node("PipePanel"))
			await inspect(player(1), L.get_node("FlowerClock"))
			await tree.create_timer(0.5).timeout
			await frames(2)
		"greenhouse_bloom":  # water in the fountain: the iron flower opens; orchid house unlocked
			GameState.set_flag(&"pipes_connected")
			GameState.set_flag(&"orchid_unlocked")
			player(0).global_position = Vector3(-0.6, 0, 1.95)
			player(0).face_point(Vector3(0.2, 1.3, 0.3))
			player(1).global_position = Vector3(2.6, 0, 0.2)
			player(1).face_point(Vector3(3.45, 0.9, -2.6))
			await tree.create_timer(5.0).timeout
			await frames(2)
		"gadget":
			player(0).face_point(Vector3(0, 1.3, -3))
			player(1).face_point(Vector3(-3.2, 1.6, 0.4))
		"gadget_obs":  # P1 by the safe looking west down the room (the playtest view)
			player(0).global_position = Vector3(0.6, 0, -1.6)
			player(0).face_point(Vector3(-2.5, 0.9, -0.6))
			player(1).global_position = Vector3(1.8, 0, 1.6)
			player(1).face_point(Vector3(-1.5, 1.4, -2.8))
			await tree.create_timer(2.5).timeout
			await frames(2)
		"gadget_back":
			await walk_to(player(0), L.get_node("MirrorC"), 0.0, 1.4)
			player(0).face_point(Vector3(-2.0, 1.0, 2.8))
			await walk_to(player(1), L.get_node("MirrorB"), -0.8, 0.9)
			player(1).face_point(Vector3(2.6, 1.4, 0.4))
		"gadget_rings":
			await inspect(player(0), L.get_node("RingCabinet"))
			var sig: SequenceGame = L.get_node("RingCabinet/Signal")
			sig.pressed(0)
			player(1).global_position = Vector3(-1.4, 0, -1.0)
			player(1).face_point(Vector3(-1.7, 2.1, 2.95))
			await tree.create_timer(0.5).timeout
			await aim_cursor_at(player(0), L.get_node("RingCabinet/Signal/Button1"))
		"gadget_scope":
			L.get_node("Cradle").place(item("spyglass"))
			# Stand at the eyepiece (the default approach would put P1 behind the east wall).
			player(0).global_position = Vector3(1.8, 0, 0.4)
			player(0).face_point(Vector3(2.6, 1.45, 0.4))
			await physics_frames(2)
			await tap(player(0), &"interact")
			player(0).view.snap_camera()
			await inspect(player(1), L.get_node("SafePanel"))
			await aim_cursor_at(player(1), L.get_node("SafePanel/Keypad/Key_7"))
			await tree.create_timer(2.6).timeout
			await frames(2)
		"gadget_tiles":
			GameState.set_flag(&"vault_open")
			await inspect(player(0), L.get_node("TilePuzzle"))
			player(1).global_position = Vector3(0.4, 0, -2.2)
			player(1).face_point(Vector3(0, 0.7, -4.1))
			await tree.create_timer(4.0).timeout
			await frames(2)
		"gadget_bench":
			player(0).global_position = Vector3(-1.6, 0, 1.4)
			player(0).face_point(Vector3(-1.9, 0.9, 2.6))
			player(1).global_position = Vector3(-0.8, 0, 1.6)
			player(1).face_point(Vector3(-2.2, 0.9, 2.6))
			await physics_frames(2)
			await frames(4)
		"crew", "crew_walk", "crew_look":
			player(0).global_position = Vector3(0.3, 0, 1.2)
			player(1).global_position = Vector3(-0.3, 0, -0.9)
			player(0).face_point(Vector3(-0.3, 1.2 if scenario != "crew_look" else 0.1, -0.9))
			player(1).face_point(Vector3(0.3, 1.9 if scenario != "crew_look" else 3.5, 1.2))
			if scenario == "crew_walk":
				player(0).input.v_move = Vector2(-1, 0.3)
				player(1).input.v_move = Vector2(0.6, 0)
			await tree.create_timer(0.6).timeout
			await frames(2)
		"pockets":
			var a := player(0)
			for id in ["lens", "brass_tube", "riddle_card", "brass_key", "brass_gear"]:
				a.inventory.add(item(id))
			a.inventory.held = 0
			player(1).inventory.add(item("pocket_watch"))
			player(1).inventory.add(item("brass_key"))
			a.input.using_mouse = true
			await tap(a, &"inventory")
			player(1).inventory.add(item("lens"))
			player(1).input.using_mouse = false  # P2 walks: the hotbar under the hint
			await tree.create_timer(0.3).timeout
			await frames(2)
		"gadget_chart":
			L.get_node("Cradle").place(item("spyglass"))
			await inspect(player(0), L.get_node("StarChart"))
			await inspect(player(1), L.get_node("TelescopeView"))
		"gadget_safe":
			GameState.set_flag(&"keypad_open")
			await tree.create_timer(2.0).timeout
			await inspect(player(0), L.get_node("SafePanel"))
			player(1).global_position = Vector3(-1.9, 0, 1.55)
			player(1).face_point(Vector3(-2.9, 1.25, 1.5))
			L.get_node("Lamp/LampSocket").place(item("arc_lamp"))
			await physics_frames(2)
			await frames(2)
		"gadget_seal":
			L.get_node("VaultDoor/Seal").place(item("signet_ring"))
			player(0).global_position = Vector3(0.4, 0, -1.9)
			player(0).face_point(Vector3(0.35, 1.2, -2.86))
			player(1).global_position = Vector3(-1.45, 0, 1.75)
			player(1).face_point(Vector3(-1.4, 0.0, 2.8))
			await physics_frames(2)
			await frames(2)
		"gadget_beam":
			L.get_node("Lamp/LampSocket").place(item("arc_lamp"))
			L.get_node("VaultDoor/Seal").place(item("signet_ring"))
			L.get_node("MirrorA").step = 3
			L.get_node("MirrorB").step = 1
			L.get_node("MirrorC").step = 1
			await tree.create_timer(3.5).timeout
			player(0).global_position = Vector3(0.9, 0, 0.6)
			player(0).face_point(Vector3(1.0, 1.1, -1.8))
			player(1).global_position = Vector3(-2.6, 0, 2.3)
			player(1).face_point(Vector3(2.0, 1.2, 1.5))
			await physics_frames(2)
			await frames(2)
		"reading":
			await stand_before(player(0), L.get_node("CallingCard"))
			await tap(player(0), &"interact")
			L.get_node("Crest").interact(player(1))
			player(1).end_inspect()
			player(1).open_journal()
		"study_fire":
			player(0).global_position = Vector3(1.2, 0, -0.6)
			player(0).face_point(Vector3(-1.4, 0.7, 2.2))
			player(1).global_position = Vector3(1.0, 0, 1.4)
			player(1).face_point(Vector3(-2.8, 1.0, -0.4))
			await physics_frames(2)
			await frames(2)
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
			# P1 has placed the gear; compartment open with the key. P2 examines the riddle card.
			player(0).inventory.add(item("brass_gear"))
			await inspect(player(0), level().get_node("ClockPanel"))
			await click_part(player(0), level().get_node("ClockPanel/GearSocket"))
			await tree.create_timer(1.8).timeout
			await aim_cursor_at(player(0), level().get_node("ClockPanel/BrassKey"))
			player(1).inventory.add(item("riddle_card"))
			await tap(player(1), &"inventory")
		"drawer":
			GameState.set_flag(&"drawer_unlocked")
			level().get_node("Keyhole").place(item("brass_key"))
			var drawer: Drawer = level().get_node("DeskDrawer")
			drawer._animate_to(1.0)
			await tree.create_timer(0.6).timeout
			await walk_to(player(0), drawer, 0.75, -0.1)
			player(0).face_point(drawer.get_node("Moving/Slide").global_position)
			player(1).inventory.add(item("brass_gear"))
			await tap(player(1), &"inventory")
			player(1).examine_stage.rotate_x(-0.6)
			player(1).examine_stage.rotate_y(0.5)
		"globe", "globe_open":
			var globe: GlobeBox = level().get_node("GlobeBox")
			if scenario == "globe_open":
				globe.step(globe.target_step - globe.value)
				await tree.create_timer(0.3).timeout
				globe.try_open(null)
				await tree.create_timer(1.8).timeout
			await inspect(player(0), globe)
			player(1).global_position = Vector3(-0.36, 0, -1.05)
			await physics_frames(2)
			player(1).face_point(level().get_node("Letter").global_position)
			await frames(2)
			await tap(player(1), &"interact")
		"bookcase", "bookcase_open":
			var case: Bookcase = level().get_node("Bookcase")
			if scenario == "bookcase_open":
				for i in case.code:
					case.toggle(i)
				await tree.create_timer(1.8).timeout
				await walk_to(player(0), case, 1.1, -0.6)
			else:
				case.toggle(0)
				case.toggle(3)
				await tree.create_timer(0.4).timeout
				await inspect(player(0), case)
			await walk_to(player(1), level().get_node("Arms"), 1.3, 0.0)
		"lantern", "lantern_blur":
			var lantern: MagicLantern = level().get_node("MagicLantern")
			lantern.lamp_socket.place(item("oil_lamp"))
			lantern.slide_socket.place(item("lantern_slide"))
			if scenario == "lantern":
				lantern.focus.value = lantern.focus_target
				lantern._refresh()
			await inspect(player(0), lantern)
			player(1).global_position = Vector3(0.4, 0, 0.2)
			player(1).face_point(Vector3(2.94, 1.5, 0.55))
			await tree.create_timer(0.5).timeout
		"door_clock":
			var hands: ClockHands = level().get_node("ExitDoor/DoorClock/Hands")
			hands.set_minutes(600)  # ten o'clock; the crown isn't pressed
			await inspect(player(0), level().get_node("ExitDoor/DoorClock"))
			player(1).global_position = Vector3(-1.0, 0, 0.6)
			player(1).face_point(Vector3(-1.3, 1.9, 2.47))
		"portrait":
			var portrait: Swing = level().get_node("Portrait")
			portrait.toggle(null)
			await tree.create_timer(0.8).timeout
			player(0).global_position = Vector3(-0.8, 0, -1.3)
			player(0).face_point(Vector3(-1.0, 1.7, -2.5))
			player(1).global_position = Vector3(1.0, 0, 0.0)
			player(1).face_point(Vector3(-0.15, 1.1, 0.55))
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


## Every close-up in a room, one screenshot each (P1's half of the screen), to
## captures/closeups/<room>_<node>.png. Rooms: study, gadget, music, greenhouse, dining.
func _closeups(room: String) -> void:
	var scenes := {"study": "study", "gadget": "gadget_room", "music": "music_room", "greenhouse": "greenhouse", "dining": "dining_hall"}
	main().change_level("res://scenes/levels/%s.tscn" % scenes[room])
	await frames(4)
	var phone := level().get_node_or_null("PhoneStand/Telephone") as Telephone
	if phone:
		phone.ringing = false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/closeups"))
	var p := player(0)
	for n in level().find_children("*", "Inspectable", true, false):
		var ins := n as Inspectable
		if ins.view_fov > 0.0:
			continue
		ins.occupant = null
		p.inspecting = ins
		p.state = Player.State.INSPECT
		ins.occupant = p
		p.view.snap_camera()
		for i in 12:
			await tree.process_frame
		await RenderingServer.frame_post_draw
		var img: Image = p.view.viewport.get_texture().get_image()
		var nm := String(level().get_path_to(ins)).replace("/", "_")
		img.save_png("res://captures/closeups/%s_%s.png" % [room, nm])
		ins.occupant = null
	p.inspecting = null
	p.state = Player.State.WALK
