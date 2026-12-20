class_name Swivel
extends PuzzlePart
## Something on a turntable (a garden gnome on its plinth): click while walking turns it one
## step, nudge turns it either way. Its "Turn" child spins around Y; the thing faces the Turn's
## local +Z, step 0 facing the Swivel's own +Z and each step turning it anticlockwise seen from
## above (+Y). A SwivelSet above it checks the whole group against their `target`s.

signal turned(step: int)

@export var steps := 8
@export var step := 0:
	set(v):
		step = posmod(v, steps)
		_angle = step * TAU / steps
		_apply()
@export var target := 0  ## The step it should end on (read by its SwivelSet).

@onready var turn: Node3D = get_node_or_null("Turn")
var _angle := 0.0
var _tween: Tween


func _init() -> void:
	require_inspect = false
	prompt = "Turn"


func _ready() -> void:
	add_to_group(&"persist")
	_apply()


func get_hint(player: Node) -> String:
	if not is_unlocked():
		return "It won't budge"
	return glyph(player) + prompt


func is_right() -> bool:
	return step == posmod(target, steps)


func press(_player: Node) -> void:
	_turn(1)


func nudge(_player: Node, s: int) -> void:
	_turn(s)


func _turn(s: int) -> void:
	if not can_use():
		Sfx.play_at(&"locked", self)
		return
	var from := _angle
	step = step + s
	var to := from + wrapf(_angle - from, -PI, PI)
	_angle = from
	if _tween:
		_tween.kill()
	Sfx.play_at(&"swivel", self, 0.0, 0.1)
	turned.emit(step)
	if not is_inside_tree():
		_angle = to
		_apply()
		return
	_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_method(func(a: float) -> void:
		_angle = a
		_apply(), from, to, 0.25)


func _apply() -> void:
	if turn:
		turn.rotation.y = _angle


func save_state() -> Dictionary:
	return {"step": step}


func load_state(d: Dictionary) -> void:
	step = int(d.get("step", step))
