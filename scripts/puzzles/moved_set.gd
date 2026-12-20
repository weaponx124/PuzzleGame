class_name MovedSet
extends Node3D
## "What's been moved?": the `MovedObject` children are compared against an old photograph of the
## room. Once every one that really moved has been found and put back, `solved_flag` is set.

signal solved

@export var solved_flag: StringName


func objects() -> Array[MovedObject]:
	var out: Array[MovedObject] = []
	for n in get_children():
		if n is MovedObject:
			out.append(n as MovedObject)
	return out


func remaining() -> int:
	var n := 0
	for o in objects():
		if o.moved and not o.found:
			n += 1
	return n


func check() -> void:
	if solved_flag == &"" or GameState.get_flag(solved_flag):
		return
	if remaining() == 0:
		GameState.set_flag(solved_flag, true)
		solved.emit()


## Checking things that haven't moved counts against a GuessGuard, so clicking every object in
## the room in turn soon wears thin.
var guard: GuessGuard


func get_guard() -> GuessGuard:
	if guard == null:
		guard = GuessGuard.for_node(self)
		guard.jam_text = "Everything's starting to look the same. Look again in %d seconds."
	return guard
