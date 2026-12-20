extends TestCase
## Crouching: a toggle that lowers the eye and the body so low puzzles (the Study vent) are
## comfortable to work, and that won't stand you up into a desk.

const STUDY := "res://scenes/levels/study.tscn"


func _enter() -> void:
	main().change_level(STUDY)
	await frames(4)
	await physics_frames(2)
	(node("PhoneStand/Telephone") as Telephone).ringing = false


func _shape(p: Player) -> CapsuleShape3D:
	return p.body_shape.shape as CapsuleShape3D


func test_crouch_lowers_eye_and_body() -> void:
	await _enter()
	var p := player(0)
	check(is_equal_approx(p.head.position.y, Player.STAND_EYE), "standing eye height")
	await tap(p, &"crouch")
	check(p.crouching, "crouch button crouches")
	await tree.create_timer(0.5).timeout
	check(is_equal_approx(p.head.position.y, Player.CROUCH_EYE), "eye drops")
	check(is_equal_approx(_shape(p).height, Player.CROUCH_HEIGHT), "capsule shrinks")
	check(is_equal_approx(_shape(player(1)).height, Player.STAND_HEIGHT), "the partner's capsule doesn't")
	check(p.avatar.crouching, "the partner sees a crouch")
	await tap(p, &"crouch")
	check(not p.crouching, "again stands up")
	await tree.create_timer(0.5).timeout
	check(is_equal_approx(p.head.position.y, Player.STAND_EYE), "eye back up")


func test_crouched_walk_is_slower() -> void:
	await _enter()
	var p := player(0)
	await tap(p, &"crouch")
	await tree.create_timer(0.4).timeout
	p.input.v_move = Vector2(0, 1)
	# (Polled: under load a few physics frames can pass before the walk starts.)
	var v := 0.0
	for i in 30:
		await physics_frames(1)
		v = Vector2(p.velocity.x, p.velocity.z).length()
		if v > 0.01:
			break
	p.input.v_move = Vector2.ZERO
	check(is_equal_approx(v, p.move_speed * Player.CROUCH_SPEED), "creeps at half speed (%.2f m/s)" % v)


func test_no_standing_up_under_a_low_ceiling() -> void:
	await _enter()
	var p := player(0)
	await tap(p, &"crouch")
	await tree.create_timer(0.4).timeout
	var lid := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.5, 0.1, 1.5)
	cs.shape = box
	lid.add_child(cs)
	level().add_child(lid)
	lid.global_position = p.global_position + Vector3.UP * 1.3
	await physics_frames(2)
	await tap(p, &"crouch")
	check(p.crouching, "stays down with something overhead")
	lid.queue_free()
	await physics_frames(2)
	await tap(p, &"crouch")
	check(not p.crouching, "stands once there's room")


func test_crouch_prompt_by_low_things() -> void:
	await _enter()
	var p := player(0)
	await walk_to(p, node("MouseHole"), 0.9)
	await frames(2)
	check(p.focused != null, "the mouse hole is in focus")
	var huds := p.view.find_children("*", "PlayerHud", true, false)
	check(not huds.is_empty(), "found the HUD")
	if huds.is_empty():
		return
	var hud: PlayerHud = huds[0]
	check("Crouch" in hud.hint.text, "a low puzzle suggests crouching: " + hud.hint.text)
	await tap(p, &"crouch")
	await frames(2)
	check(not ("Crouch" in hud.hint.text), "not once you're down")
