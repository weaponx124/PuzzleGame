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
