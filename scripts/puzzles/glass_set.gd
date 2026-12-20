class_name GlassSet
extends Node3D
## Watches every TuneGlass below it. When each glass that counts holds its `target_water`, sets
## `solved_flag` (once) and the glasses can still be tapped but no longer poured.

signal solved

@export var solved_flag: StringName

var glasses: Array[TuneGlass] = []


func _ready() -> void:
	for n in find_children("*", "TuneGlass", true, false):
		var g := n as TuneGlass
		glasses.append(g)
		g.poured.connect(func(_w: int) -> void: _check())
	if solved_flag != &"" and GameState.get_flag(solved_flag):
		_lock()


func is_solved() -> bool:
	var any := false
	for g in glasses:
		if g.counts():
			any = true
			if not g.is_right():
				return false
	return any


func _check() -> void:
	if solved_flag != &"" and GameState.get_flag(solved_flag):
		return
	if is_solved():
		_lock()
		solved.emit()
		if solved_flag != &"":
			GameState.set_flag(solved_flag, true)


func _lock() -> void:
	for g in glasses:
		g.settled = true
