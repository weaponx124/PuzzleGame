class_name Mirror
extends PuzzlePart
## A mirror on a stand that turns in steps around its vertical axis and reflects
## LightEmitter beams. Its reflective face is local +Z (both sides reflect).
## Click/interact to turn one step; drag or nudge in a close-up.

@export var steps := 8
@export var step := 0:
	set(v):
		step = posmod(v, steps)
		_angle = step * TAU / steps
		_apply()
@export var drag_radians_per_pixel := 0.01

## The node that turns (holds the glass and its light collider). Defaults to "Pivot".
@onready var pivot: Node3D = get_node_or_null("Pivot")
var _angle := 0.0
var _tween: Tween


func _init() -> void:
	require_inspect = false
	prompt = "Turn mirror"


func _ready() -> void:
	add_to_group(&"persist")
	_apply()


func get_hint(player: Node) -> String:
	if not is_unlocked():
		return "It won't budge"
	return glyph(player) + prompt


func normal() -> Vector3:
	return (pivot if pivot else self).global_basis.z.normalized()


func press(_player: Node) -> void:
	_turn(1)


func is_draggable() -> bool:
	return false  # click turns it; drag is reserved for close-ups via nudge


func nudge(_player: Node, s: int) -> void:
	_turn(s)


func _turn(s: int) -> void:
	if not can_use():
		Sfx.play_at(&"locked", self)
		return
	var from := _angle
	step = step + s
	# Aim for the new step's exact angle, so quick repeated turns never drift.
	var target := from + wrapf(_angle - from, -PI, PI)
	_angle = from
	if _tween:
		_tween.kill()
	Sfx.play_at(&"tick", self)
	if not is_inside_tree():
		_angle = target
		_apply()
		return
	_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_method(func(a: float) -> void:
		_angle = a
		_apply(), from, target, 0.2)


func _apply() -> void:
	if pivot:
		pivot.rotation.y = -_angle


func save_state() -> Dictionary:
	return {"step": step}


func load_state(d: Dictionary) -> void:
	step = int(d.get("step", step))
