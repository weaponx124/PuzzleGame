class_name Inspectable
extends Interactable
## An object the player zooms into (like a puzzle box). While inspecting, the camera
## moves to a close-up view and the player drives an on-screen cursor to work the
## PuzzleParts beneath this node. One player at a time; the partner can watch.

## Camera position for the close-up, in this node's local space.
@export var view_offset := Vector3(0, 0.3, 0.6)
## Point the close-up camera looks at, in local space.
@export var focus_offset := Vector3.ZERO

var occupant: Node = null


func can_interact(player: Node) -> bool:
	return occupant == null or occupant == player


func interact(player: Node) -> void:
	if can_interact(player):
		player.begin_inspect(self)


func get_hint(using_mouse: bool) -> String:
	if occupant != null:
		return "Your partner is using this"
	return ("[E / Click] " if using_mouse else "(A) ") + prompt


func get_view_transform() -> Transform3D:
	var eye := to_global(view_offset)
	var focus := to_global(focus_offset)
	return Transform3D(Basis.IDENTITY, eye).looking_at(focus, Vector3.UP)
