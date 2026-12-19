class_name PlayerInput
extends RefCounted
## One player's input for the current frame, independent of which device produced it.
## Filled every frame by InputRouter; read by Player and UI.

const BUTTONS: Array[StringName] = [&"interact", &"back", &"pause", &"start", &"inventory", &"nudge_left", &"nudge_right", &"ping", &"journal", &"combine", &"crouch"]

var index: int
var device: int = -3  # InputRouter.NONE
var move := Vector2.ZERO  ## x = strafe right, y = forward. Length <= 1.
var look := Vector2.ZERO  ## Radians this frame. x = turn right, y = look up.
var cursor := Vector2.ZERO  ## Virtual-cursor movement in pixels this frame.
var nudge := 0  ## Step input this frame (scroll wheel, shoulder buttons, d-pad).
var using_mouse := true  ## Which prompts to show: keyboard/mouse or controller.

var _down: Dictionary = {}
var _prev: Dictionary = {}
var _suppressed: Dictionary = {}

# Virtual device state, used by tests and scripted captures.
var v_move := Vector2.ZERO
var v_look := Vector2.ZERO
var v_cursor := Vector2.ZERO
var v_down: Dictionary = {}


func _init(player_index: int) -> void:
	index = player_index


func begin_frame() -> void:
	_prev = _down
	_down = {}
	move = Vector2.ZERO
	look = Vector2.ZERO
	cursor = Vector2.ZERO
	nudge = 0


func set_down(button: StringName, down: bool) -> void:
	if _suppressed.has(button):
		if down:
			return
		_suppressed.erase(button)
	if down:
		_down[button] = true


func is_down(button: StringName) -> bool:
	return _down.has(button)


func just_pressed(button: StringName) -> bool:
	return _down.has(button) and not _prev.has(button)


func just_released(button: StringName) -> bool:
	return _prev.has(button) and not _down.has(button)


## Ignore every button that is currently held until it is released, so the press
## that claimed a device (or opened a menu) does not also trigger a game action.
func suppress_held() -> void:
	for b in BUTTONS:
		_suppressed[b] = true
	_down = {}
	_prev = {}


func clear() -> void:
	begin_frame()
	_prev = {}
	v_move = Vector2.ZERO
	v_look = Vector2.ZERO
	v_cursor = Vector2.ZERO
	v_down = {}
