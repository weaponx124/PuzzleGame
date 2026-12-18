class_name Level
extends Node3D
## Base for playable rooms. Provides spawn points: Spawns/Spawn1, Spawns/Spawn2.

@export var title := ""  ## Shown in the pause menu's Restart page.


func _ready() -> void:
	add_to_group(&"level")


func get_spawn(player_index: int) -> Transform3D:
	var m := get_node_or_null("Spawns/Spawn%d" % (player_index + 1)) as Node3D
	return m.global_transform if m else Transform3D.IDENTITY
