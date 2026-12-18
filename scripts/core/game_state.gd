extends Node
## Global puzzle progress: named flags that puzzles set and other puzzles/doors react to.

signal flag_changed(flag: StringName, value: Variant)

var flags: Dictionary = {}


func set_flag(flag: StringName, value: Variant = true) -> void:
	if flags.has(flag) and flags[flag] == value:
		return
	flags[flag] = value
	flag_changed.emit(flag, value)


func get_flag(flag: StringName, default: Variant = false) -> Variant:
	return flags.get(flag, default)


func reset() -> void:
	flags.clear()
