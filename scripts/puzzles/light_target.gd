class_name LightTarget
extends Node3D
## Lights up (and sets lit_flag, permanently) when a LightEmitter beam reaches it.
## Needs a collider on physics layer 3 ("light", value 4) under it.

signal lit

@export var lit_flag: StringName = &"target_lit"

var is_lit := false
@onready var glow: GeometryInstance3D = get_node_or_null("Glow")


func _ready() -> void:
	if GameState.get_flag(lit_flag):
		_set_lit(false)


func receive_light() -> void:
	if not is_lit:
		_set_lit(true)


func _set_lit(announce: bool) -> void:
	is_lit = true
	if glow and glow is MeshInstance3D:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1, 0.85, 0.4)
		mat.emission_enabled = true
		mat.emission = Color(1, 0.8, 0.35)
		mat.emission_energy_multiplier = 3.0
		(glow as MeshInstance3D).material_override = mat
	if announce:
		Sfx.play_at(&"unlock", self)
		GameState.set_flag(lit_flag, true)
		lit.emit()
