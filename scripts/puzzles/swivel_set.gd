class_name SwivelSet
extends Node3D
## Watches every Swivel below it. When all of them face their target, sets `solved_flag` (once)
## and the swivels lock where they are.

signal solved

@export var solved_flag: StringName

var swivels: Array[Swivel] = []


func _ready() -> void:
	for n in find_children("*", "Swivel", true, false):
		var s := n as Swivel
		swivels.append(s)
		s.turned.connect(func(_st: int) -> void: _check())
	if solved_flag != &"" and GameState.get_flag(solved_flag):
		_lock()


func is_solved() -> bool:
	for s in swivels:
		if not s.is_right():
			return false
	return not swivels.is_empty()


func _check() -> void:
	if solved_flag != &"" and GameState.get_flag(solved_flag):
		return
	if is_solved():
		_lock()
		solved.emit()
		if solved_flag != &"":
			GameState.set_flag(solved_flag, true)


func _lock() -> void:
	for s in swivels:
		s.enabled = false
