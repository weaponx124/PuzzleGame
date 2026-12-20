class_name Celebration
extends Node
## Makes a fuss when a puzzle is solved: when any Hint's done_flag turns on, both players get a
## "Solved!" banner, a fanfare plays and gold sparkles burst at the Hint's `spot`. Every Level
## adds one, so rooms get it for free: give each Hint a `spot` for the sparkles.

signal celebrated(title: String)

var _hints: Dictionary = {}  ## done_flag -> Hint


func _ready() -> void:
	GameState.flag_changed.connect(_on_flag)
	_index.call_deferred()


func _index() -> void:
	for h in get_tree().get_nodes_in_group(&"hints"):
		var hint := h as Hint
		if hint and hint.done_flag != &"" and get_parent().is_ancestor_of(hint):
			_hints[hint.done_flag] = hint


func _on_flag(flag: StringName, value: Variant) -> void:
	if not value or not _hints.has(flag) or not is_inside_tree():
		return  # (a level on its way out still hears flags)
	var hint: Hint = _hints[flag]
	_hints.erase(flag)  # once per puzzle
	celebrate(hint.title, hint.get_node_or_null(hint.spot) as Node3D)


func celebrate(title: String, at: Node3D = null) -> void:
	Sfx.play_ui(&"solved", -4.0)
	var main := get_tree().get_first_node_in_group(&"main")
	if main:
		for pl: Player in main.players:
			if pl.view:
				pl.view.hud.banner(title)
	if at:
		burst(at.global_position)
	celebrated.emit(title)


## Gold confetti and sparkles at a point.
func burst(pos: Vector3) -> void:
	var host := get_parent() as Node3D
	if host == null:
		return
	var parts := CPUParticles3D.new()
	parts.one_shot = true
	parts.emitting = false
	parts.amount = 60
	parts.lifetime = 1.4
	parts.explosiveness = 0.95
	parts.direction = Vector3.UP
	parts.spread = 70.0
	parts.initial_velocity_min = 1.2
	parts.initial_velocity_max = 2.6
	parts.gravity = Vector3(0, -3.5, 0)
	parts.angular_velocity_min = -360.0
	parts.angular_velocity_max = 360.0
	parts.scale_amount_min = 0.6
	parts.scale_amount_max = 1.2
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.85, 0.3))
	grad.set_color(1, Color(1.0, 0.45, 0.6))
	parts.color_initial_ramp = grad
	var fade := Curve.new()
	fade.add_point(Vector2(0, 1))
	fade.add_point(Vector2(0.75, 1))
	fade.add_point(Vector2(1, 0))
	parts.scale_amount_curve = fade
	var quad := QuadMesh.new()
	quad.size = Vector2(0.035, 0.02)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.8, 0.4)
	mat.emission_energy_multiplier = 1.5
	quad.material = mat
	parts.mesh = quad
	host.add_child(parts)
	parts.global_position = pos
	parts.emitting = true
	get_tree().create_timer(parts.lifetime + 0.5).timeout.connect(parts.queue_free)
