class_name TwoPartLock
extends Node
## "Together" puzzle: a lever must be held on at the moment a button is pressed.
## Place them far enough apart that one person can't do both. In solo the lever's
## latch_in_solo makes this a one-person job.

@export var hold_part: NodePath
@export var trigger_part: NodePath
@export var solved_flag: StringName = &"two_part_open"

@onready var lever: Lever = get_node(hold_part)
@onready var button: PushButton = get_node(trigger_part)


func _ready() -> void:
	button.pressed.connect(_on_trigger)


func _on_trigger(player: Node) -> void:
	if GameState.get_flag(solved_flag):
		return
	if lever.is_on:
		GameState.set_flag(solved_flag, true)
		Sfx.play_at(&"unlock", button)
	else:
		player.notify("Clunk... something resists. It needs a second pair of hands.")
