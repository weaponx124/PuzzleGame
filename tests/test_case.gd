class_name TestCase
extends RefCounted
## Base class for automated tests. Each method named test_* runs against a freshly
## reloaded main scene with two scripted (virtual) players.

var tree: SceneTree
var current := ""
var failures: Array[String] = []


func check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append("%s: %s" % [current, msg])


func check_eq(actual: Variant, expected: Variant, msg: String) -> void:
	check(actual == expected, "%s (expected %s, got %s)" % [msg, expected, actual])


func frames(n := 1) -> void:
	for i in n:
		await tree.process_frame


func physics_frames(n := 1) -> void:
	for i in n:
		await tree.physics_frame


func main() -> Node:
	return tree.get_first_node_in_group(&"main")


func player(i: int) -> Player:
	return main().players[i]


func level() -> Level:
	return main().level


## Hold a virtual button for a couple of frames, then release it.
func tap(p: Player, button: StringName) -> void:
	p.input.v_down[button] = true
	await frames(2)
	p.input.v_down[button] = false
	await frames(2)


## Open the inventory panel and hold Back until the selected item drops.
func hold_to_drop(p: Player) -> void:
	if p.state != Player.State.INVENTORY:
		await tap(p, &"inventory")
	p.input.v_down[&"back"] = true
	await tree.create_timer(Player.DROP_HOLD + 0.3).timeout
	p.input.v_down[&"back"] = false
	await frames(2)


## Stand a player `distance` metres in front of a target (on its +Z side) facing it.
func stand_before(p: Player, target: Node3D, distance := 0.9) -> void:
	var t := target.global_position
	var fwd := target.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	p.global_position = Vector3(t.x, 0.0, t.z) + fwd * distance
	p.velocity = Vector3.ZERO
	p.face_point(t + Vector3(0, 0.1, 0))
	await physics_frames(2)
	await frames(2)


## Put the inspect cursor on a node and wait for the hover to register.
func aim_cursor_at(p: Player, node: Node3D) -> void:
	p.view.snap_camera()
	p.cursor = p.view.camera.unproject_position(node.global_position)
	await frames(2)


func item(id: String) -> ItemDef:
	return load("res://items/%s.tres" % id)


func node(path: String) -> Node:
	return level().get_node(path)


## Walk up to a target and look straight at it from `distance` metres along its +Z side.
func walk_to(p: Player, target: Node3D, distance := 0.8, height := 0.0) -> void:
	var t := target.global_position
	var fwd := target.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	p.global_position = Vector3(t.x, 0.0, t.z) + fwd * distance
	p.velocity = Vector3.ZERO
	await physics_frames(2)
	p.face_point(t + Vector3(0, height, 0))
	await physics_frames(1)
	await frames(2)


## Enter an Inspectable's close-up (standing in front of it).
func inspect(p: Player, target: Inspectable) -> void:
	await walk_to(p, target, 0.8)
	await tap(p, &"interact")
	p.view.snap_camera()
	await frames(1)


## Click a part in the current close-up.
func click_part(p: Player, part: Node3D) -> void:
	await aim_cursor_at(p, part)
	await tap(p, &"interact")


## Press-and-drag a part by `total` pixels over `steps` frames, optionally keeping hold.
func drag_part(p: Player, part: Node3D, total: Vector2, steps := 10, release := true) -> void:
	await aim_cursor_at(p, part)
	p.input.v_down[&"interact"] = true
	await frames(2)
	for i in steps:
		p.input.v_cursor = total / steps
		await frames(1)
	if release:
		p.input.v_down[&"interact"] = false
		await frames(2)


func solve_lockbox() -> void:
	var box: CombinationLockbox = node("Lockbox")
	for i in box.dials.size():
		box.dials[i].value = box.code[i]
	box._on_dial_changed()
	await frames(2)


## A HOLD lever on the west wall and a RELEASE button on the east wall of the Study, wired to a
## TwoPartLock that sets `rig_open`. No room uses this pair any more; it keeps the parts tested.
func lever_rig() -> void:
	if level().has_node("LeverPanel"):
		return
	var lever_panel := _rig_panel("LeverPanel", Vector3(-2.95, 1.25, 1.6), 90.0)
	var lever: Lever = (load("res://scenes/props/lever.tscn") as PackedScene).instantiate()
	lever.name = "Lever"
	lever.spring_return = true
	lever.position = Vector3(0, -0.01, 0.04)
	lever_panel.add_child(lever)
	var button_panel := _rig_panel("ButtonPanel", Vector3(2.95, 1.25, 1.75), -90.0)
	var button: PushButton = (load("res://scenes/props/push_button.tscn") as PackedScene).instantiate()
	button.name = "Button"
	button.position = Vector3(0, -0.02, 0.04)
	button_panel.add_child(button)
	var lock := TwoPartLock.new()
	lock.name = "RigLock"
	lock.hold_part = NodePath("../LeverPanel/Lever")
	lock.trigger_part = NodePath("../ButtonPanel/Button")
	lock.solved_flag = &"rig_open"
	level().add_child(lock)
	await frames(2)


func _rig_panel(nm: String, at: Vector3, yaw: float) -> Inspectable:
	var panel := Inspectable.new()
	panel.name = nm
	panel.view_offset = Vector3(0, 0.05, 0.5)
	panel.position = at
	panel.rotation_degrees.y = yaw
	var shell := StaticBody3D.new()
	shell.collision_layer = 3
	shell.collision_mask = 0
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.36, 0.46, 0.04)
	cs.shape = b
	cs.position.z = 0.02
	shell.add_child(cs)
	panel.add_child(shell)
	level().add_child(panel)
	return panel
