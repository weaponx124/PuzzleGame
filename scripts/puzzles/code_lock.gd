class_name CodeLock
extends Node
## Solved when every Dial under `dials_root` (in name order) shows `code`.
## Works for number dials, letter rings, symbol wheels. Freezes the dials when solved.

signal solved

@export var dials_root: NodePath = ^".."
@export var code: PackedInt32Array = []
@export var solved_flag: StringName = &"code_lock_open"
@export var sfx_solved: StringName = &"unlock"

var dials: Array[Dial] = []
var is_solved := false


func _ready() -> void:
	# Deferred: generated dials (RingStack) are built in their parent's _ready, after ours.
	_collect.call_deferred()


func _collect() -> void:
	for d in get_node(dials_root).find_children("*", "Dial", true, false):
		dials.append(d)
	dials.sort_custom(func(a: Dial, b: Dial) -> bool: return String(a.name) < String(b.name))
	for d in dials:
		d.value_changed.connect(_check.unbind(1))
	if GameState.get_flag(solved_flag):
		_finish(false)


func _check() -> void:
	if is_solved or dials.size() != code.size():
		return
	for i in dials.size():
		if dials[i].value != code[i]:
			return
	_finish(true)


func _finish(announce: bool) -> void:
	is_solved = true
	for d in dials:
		d.enabled = false
	if announce:
		Sfx.play_at(sfx_solved, dials[0] if not dials.is_empty() else null)
		GameState.set_flag(solved_flag, true)
		solved.emit()
