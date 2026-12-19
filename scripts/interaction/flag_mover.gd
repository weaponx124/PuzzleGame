class_name FlagMover
extends Node3D
## Moves and/or rotates itself when a GameState flag becomes true: hidden panels,
## compartment doors, exit doors. Put the visuals (and colliders) under it.

@export var flag: StringName
@export var move_by := Vector3.ZERO
@export var rotate_by_degrees := Vector3.ZERO
@export var duration := 1.0
@export var delay := 0.2
@export var sfx: StringName = &"reveal"
## Follow the flag both ways: move back to rest when it goes false again (water that runs
## only while something feeds it). Off by default: most reveals stay revealed.
@export var follow := false

var done := false
var _rest_pos := Vector3.ZERO
var _rest_rot := Vector3.ZERO


func _ready() -> void:
	_rest_pos = position
	_rest_rot = rotation_degrees
	GameState.flag_changed.connect(_on_flag_changed)
	if GameState.get_flag(flag):
		_finish(false)


func _on_flag_changed(f: StringName, value: Variant) -> void:
	if f == flag and value and not done:
		_finish(true)
	elif f == flag and not value and done and follow:
		_return()


func _return() -> void:
	done = false
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(self, "position", _rest_pos, duration * 0.6)
	t.tween_property(self, "rotation_degrees", _rest_rot, duration * 0.6)


func _finish(animate: bool) -> void:
	done = true
	if not animate or not is_inside_tree():
		position = _rest_pos + move_by
		rotation_degrees = _rest_rot + rotate_by_degrees
		return
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(self, "position", _rest_pos + move_by, duration).set_delay(delay)
	t.tween_property(self, "rotation_degrees", _rest_rot + rotate_by_degrees, duration).set_delay(delay)
	get_tree().create_timer(delay).timeout.connect(func() -> void: Sfx.play_at(sfx, self))
