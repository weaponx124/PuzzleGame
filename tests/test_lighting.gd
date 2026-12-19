extends TestCase
## The lighting pass: close-ups bring up a soft key light; open puzzles
## sit in pools of light that fade when they're solved.

const STUDY := "res://scenes/levels/study.tscn"


func _enter() -> void:
	main().change_level(STUDY)
	await frames(4)
	await physics_frames(2)
	(node("PhoneStand/Telephone") as Telephone).ringing = false


func test_closeup_lantern() -> void:
	await _enter()
	var p := player(0)
	var v: PlayerView = p.view
	check(not v.key_light.visible, "no lantern while walking")
	await inspect(p, node("Lockbox"))
	await tree.create_timer(0.6).timeout
	check(v.key_light.visible and is_equal_approx(v.key_light.light_energy, PlayerView.CLOSEUP_LIGHT),
		"the lantern comes up in a close-up")
	check(not player(1).view.key_light.visible, "only for the player in the close-up")
	await tap(p, &"back")
	await tree.create_timer(0.6).timeout
	check(not v.key_light.visible, "lantern down after")


func test_open_puzzles_sit_in_pools_of_light() -> void:
	await _enter()
	await frames(3)
	var pl: PuzzleLights = level().puzzle_lights
	var lockbox: OmniLight3D = pl.lights.get(node("Lockbox"))
	var vent: OmniLight3D = pl.lights.get(node("MouseHole"))
	check(lockbox != null and vent != null, "a light over each puzzle")
	if lockbox == null or vent == null:
		return
	check(is_equal_approx(lockbox.light_energy, PuzzleLights.ENERGY), "the open lockbox is lit")
	check_eq(vent.light_energy, 0.0, "the mouse hole waits for the lockbox: dark")
	check(lockbox.global_position.y > (node("Lockbox") as Node3D).global_position.y, "the light hangs above it")
	GameState.set_flag(&"lockbox_open")
	await tree.create_timer(PuzzleLights.FADE_SEC + 0.4).timeout
	check(lockbox.light_energy < 0.01, "solved: its light fades away")
	check(vent.light_energy > PuzzleLights.ENERGY - 0.01, "and the mouse hole, now in play, lights up")
