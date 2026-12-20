class_name GearCrank
extends PuzzlePart
## The handle that drives a `GearBoard` (its parent or `board`). Click gives it a half turn,
## dragging turns it as far as you drag, nudge turns it a quarter each step.

@export var board: NodePath = ^".."
@export var sfx: StringName = &"tick"

const DRAG_RADIANS_PER_PIXEL := 0.02
var _handle: Node3D


func _ready() -> void:
	_handle = get_node_or_null("Handle")


func get_hint(player: Node) -> String:
	return glyph(player) + "Turn the crank"


func press(_player: Node) -> void:
	_turn(PI)


func is_draggable() -> bool:
	return can_use()


var _acc := 0.0


func begin_drag(_player: Node) -> void:
	_acc = 0.0


## Dragging turns it in quarter-turn bites, so a jam clunks once, not every frame.
func drag(_player: Node, delta: Vector2) -> void:
	_acc += (delta.x - delta.y) * DRAG_RADIANS_PER_PIXEL
	if absf(_acc) >= PI * 0.5:
		var bite := signf(_acc) * PI * 0.5
		_acc -= bite
		_turn(bite)


func nudge(_player: Node, steps: int) -> void:
	_turn(steps * PI * 0.5)


func _turn(angle: float) -> void:
	if not can_use() or is_zero_approx(angle):
		return
	var b := get_node_or_null(board) as GearBoard
	if b == null:
		return
	if _handle:
		var t := create_tween()
		t.tween_property(_handle, "rotation:z", _handle.rotation.z + angle, 0.25)
	Sfx.play_at(sfx, self, -6.0)
	b.crank(angle)
