class_name Inspectable
extends Interactable
## An object the player zooms into (like a puzzle box). While inspecting, the camera
## moves to a close-up view and the player drives an on-screen cursor to work the
## PuzzleParts beneath this node. One player at a time; the partner can watch.

## Camera position for the close-up, in this node's local space.
@export var view_offset := Vector3(0, 0.3, 0.6)
## Point the close-up camera looks at, in local space.
@export var focus_offset := Vector3.ZERO
## Camera field of view in the close-up (0 = normal). Small values zoom, e.g. a telescope.
@export var view_fov := 0.0
## Can't be inspected until this flag is set; locked_hint says why.
@export var requires_flag: StringName
@export var locked_hint := "Not yet"
## Recorded in the shared journal the first time someone inspects this.
@export var clue_title := ""
@export_multiline var clue_text := ""

var occupant: Node = null


func is_unlocked() -> bool:
	return requires_flag == &"" or bool(GameState.get_flag(requires_flag))


func can_interact(player: Node) -> bool:
	return is_unlocked() and (occupant == null or occupant == player)


func interact(player: Node) -> void:
	if can_interact(player):
		if clue_text != "":
			GameState.add_journal("clue:" + String(get_path()), clue_title if clue_title != "" else prompt, clue_text)
		player.begin_inspect(self)


func get_hint(player: Node) -> String:
	if not is_unlocked():
		return locked_hint
	if occupant != null and occupant != player:
		return "Your partner is using this"
	return glyph(player) + prompt


func get_view_transform() -> Transform3D:
	var eye := to_global(view_offset)
	var focus := to_global(focus_offset)
	return Transform3D(Basis.IDENTITY, eye).looking_at(focus, Vector3.UP)
