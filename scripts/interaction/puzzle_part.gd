class_name PuzzlePart
extends Interactable
## A manipulable piece of a puzzle: dial, button, lever, slider...
## Players work parts with the inspect cursor: click/press, drag, or nudge (scroll wheel,
## shoulder buttons, d-pad) for precise steps on a controller.

## If true the part only responds while its Inspectable is being inspected.
@export var require_inspect := true

var enabled := true


func is_draggable() -> bool:
	return false


func press(_player: Node) -> void:
	pass


func begin_drag(_player: Node) -> void:
	pass


## delta is the cursor movement in pixels this frame.
func drag(_player: Node, _delta: Vector2) -> void:
	pass


func end_drag(_player: Node) -> void:
	pass


func nudge(_player: Node, _steps: int) -> void:
	pass
