class_name NoteTurner
extends PuzzlePart
## Turns a placed piece of a NoteBoard: its sibling ItemSocket's Anchor, about its Z axis. Usable
## once that socket is filled (`requires_flag` = the socket's filled_flag); its layer-2 hitbox
## only switches on then, so it doesn't shadow the empty socket. Starts `start_turns` quarter
## turns out; the board is solved when every turner is back at 0.

@export var socket_path: NodePath = ^"../Socket"
@export var start_turns := 1

var turns := 0
var _tween: Tween


func _ready() -> void:
	add_to_group(&"persist")
	turns = start_turns
	if requires_flag != &"" and not GameState.get_flag(requires_flag):
		GameState.flag_changed.connect(_on_flag)
	apply()


func _on_flag(f: StringName, v: Variant) -> void:
	if f == requires_flag and v:
		apply()
		_board().check()


func is_pickable() -> bool:
	return enabled and is_unlocked()


func get_hint(player: Node) -> String:
	return glyph(player) + "Turn the piece"


func press(_player: Node) -> void:
	_turn(1)


func nudge(_player: Node, steps: int) -> void:
	_turn(signi(steps) if steps != 0 else 1)


func _turn(dir: int) -> void:
	if not can_use():
		return
	turns = posmod(turns + dir, 4)
	Sfx.play_at(&"tick", self, -2.0)
	var anchor := _anchor()
	if anchor:
		# Turn toward where this click leaves the piece, not 90 degrees on from wherever a
		# half-finished turn has got to, so quick clicks never overshoot.
		if _tween:
			_tween.kill()
		var target := -90.0 * turns
		var cur := anchor.rotation_degrees.z
		target = cur + wrapf(target - cur, -180.0, 180.0)
		_tween = create_tween()
		_tween.tween_property(anchor, "rotation_degrees:z", target, 0.15)
		_tween.tween_callback(apply)
	_board().check()


func apply() -> void:
	var anchor := _anchor()
	if anchor:
		anchor.rotation_degrees.z = -90.0 * turns
	for b in find_children("*", "CollisionObject3D", true, false):
		(b as CollisionObject3D).collision_layer = 2 if is_unlocked() else 0


func _anchor() -> Node3D:
	var sock := get_node_or_null(socket_path)
	return sock.get_node_or_null("Anchor") as Node3D if sock else null


func _board() -> NoteBoard:
	var p := get_parent()
	while p and not p is NoteBoard:
		p = p.get_parent()
	return p as NoteBoard


func save_state() -> Dictionary:
	return {"turns": turns}


func load_state(d: Dictionary) -> void:
	turns = int(d.get("turns", start_turns))
	apply()
