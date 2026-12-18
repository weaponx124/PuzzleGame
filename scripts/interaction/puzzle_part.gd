class_name PuzzlePart
extends Interactable
## A manipulable piece of a puzzle: dial, button, lever, drawer, socket, pickup...
## In a close-up, players work parts with the cursor: click (press), drag, or nudge
## (scroll wheel, shoulder buttons, d-pad) for precise steps on a controller.
## Parts with require_inspect = false can also be used directly while walking (interact()).

## If true the part only responds while its Inspectable is being inspected.
@export var require_inspect := true
## The part does nothing until this GameState flag is set (e.g. a drawer locked by a key).
@export var requires_flag: StringName = &""

## Turned off by puzzle logic (e.g. dials freeze once a box is solved).
var enabled := true


func is_unlocked() -> bool:
	return requires_flag == &"" or bool(GameState.get_flag(requires_flag))


func can_use() -> bool:
	return enabled and is_unlocked()


## Whether the inspect cursor can hover this part at all.
func is_pickable() -> bool:
	return enabled


## Walk-mode use: by default the same as clicking it in a close-up.
func interact(player: Node) -> void:
	press(player)


func is_draggable() -> bool:
	return false


## True for parts the player must keep holding (two-person holds). With the
## hold-to-toggle setting, these stay gripped until the button is pressed again.
func is_hold_part() -> bool:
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
