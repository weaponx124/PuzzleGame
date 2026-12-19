class_name Hint
extends Node
## Hints for one puzzle, from a gentle nudge to the full answer. Shown in the pause menu
## while the puzzle is "active": requires_flag is set (or empty) and done_flag is not.

@export var id: StringName
@export var title := "Puzzle"
@export var requires_flag: StringName
@export var done_flag: StringName
@export_multiline var tiers: PackedStringArray = []
## Where the "solved!" sparkles burst when done_flag turns on (scripts/fx/celebration.gd).
@export var spot: NodePath


func _ready() -> void:
	add_to_group(&"hints")
	if id == &"":
		id = StringName(name)


func is_active() -> bool:
	var ok := requires_flag == &"" or bool(GameState.get_flag(requires_flag))
	return ok and not bool(GameState.get_flag(done_flag))


func revealed() -> PackedStringArray:
	return tiers.slice(0, GameState.hint_tier(id))


func reveal_next() -> String:
	var t := GameState.reveal_hint(id, tiers.size())
	return tiers[t - 1] if t > 0 else ""
