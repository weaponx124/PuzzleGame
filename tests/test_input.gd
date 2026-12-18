extends TestCase


func test_claim_assigns_keyboard_then_controller() -> void:
	InputRouter.reset()
	InputRouter.start_claim(0, 0.0)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_SPACE
	key.keycode = KEY_SPACE
	key.pressed = true
	Input.parse_input_event(key)
	await frames(3)
	check_eq(InputRouter.player(0).device, InputRouter.KBM, "keyboard press claims KBM for P1")

	InputRouter.start_claim(1, 0.0)
	Input.parse_input_event(key)  # KBM already owned by P1: must be ignored
	await frames(3)
	check_eq(InputRouter.player(1).device, InputRouter.NONE, "P2 cannot take P1's keyboard")

	var pad := InputEventJoypadButton.new()
	pad.device = 0
	pad.button_index = JOY_BUTTON_A
	pad.pressed = true
	Input.parse_input_event(pad)
	await frames(3)
	check_eq(InputRouter.player(1).device, 0, "controller press claims controller 0 for P2")
	check(not InputRouter.player(1).using_mouse, "P2 shows controller prompts")


func test_switch_device_frees_old_one() -> void:
	InputRouter.reset()
	InputRouter.assign(0, InputRouter.KBM)
	InputRouter.assign(1, 0)
	check(not InputRouter.assign(1, InputRouter.KBM), "cannot steal a device in use")
	InputRouter.assign(0, 1)  # P1 picks up a second controller
	check(InputRouter.assign(1, InputRouter.KBM), "keyboard is free once P1 moved off it")


func test_held_button_is_suppressed_after_claim() -> void:
	var p := player(0)
	p.input.v_down[&"interact"] = true
	await frames(2)
	check(p.input.is_down(&"interact"), "virtual button reads as down")
	p.input.suppress_held()
	await frames(2)
	check(not p.input.is_down(&"interact"), "held button ignored after suppress")
	p.input.v_down[&"interact"] = false
	await frames(2)
	p.input.v_down[&"interact"] = true
	await frames(1)
	check(p.input.just_pressed(&"interact"), "fresh press after release registers")


func test_pause_and_resume() -> void:
	var p := player(1)
	await tap(p, &"pause")
	check(tree.paused, "P2 pause pauses the game")
	check_eq(main().paused_by, 1, "pause owned by P2")
	await tap(p, &"back")
	check(not tree.paused, "back resumes")
