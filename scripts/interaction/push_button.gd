class_name PushButton
extends PuzzlePart
## A button, switch, book to pull, tile to press... Animates its "Moving" child.
## toggle = false: momentary press. toggle = true: stays in/out (e.g. books on a shelf).

signal pressed(player: Node)
signal toggled(on: bool)

@export var toggle := false
@export var press_offset := Vector3(0, 0, -0.008)
@export var press_rotation_degrees := Vector3.ZERO
@export var sfx_press: StringName = &"button"

var is_on := false

@onready var moving: Node3D = get_node_or_null("Moving")
var _rest_pos := Vector3.ZERO
var _rest_rot := Vector3.ZERO
var _tween: Tween


func _init() -> void:
	prompt = "Press"


func _ready() -> void:
	if moving:
		_rest_pos = moving.position
		_rest_rot = moving.rotation_degrees
	if toggle:
		add_to_group(&"persist")


func save_state() -> Dictionary:
	return {"on": is_on}


func load_state(d: Dictionary) -> void:
	is_on = bool(d.get("on", false))
	if moving:
		moving.position = _rest_pos + (press_offset if is_on else Vector3.ZERO)
		moving.rotation_degrees = _rest_rot + (press_rotation_degrees if is_on else Vector3.ZERO)


func get_hint(player: Node) -> String:
	if not is_unlocked():
		return "Locked"
	return glyph(player) + prompt


func press(player: Node) -> void:
	if not can_use():
		Sfx.play_at(&"locked", self)
		return
	Sfx.play_at(sfx_press, self)
	if toggle:
		is_on = not is_on
		_pose(is_on, 0.12)
		toggled.emit(is_on)
	else:
		_pose(true, 0.06)
		_tween.tween_interval(0.08)
		_tween.chain().tween_callback(_pose.bind(false, 0.12))
	pressed.emit(player)


func _pose(down: bool, dur: float) -> void:
	if moving == null:
		return
	if _tween and _tween.is_running() and down:
		_tween.kill()
	_tween = create_tween().set_parallel()
	_tween.tween_property(moving, "position", _rest_pos + (press_offset if down else Vector3.ZERO), dur)
	_tween.tween_property(moving, "rotation_degrees", _rest_rot + (press_rotation_degrees if down else Vector3.ZERO), dur)
