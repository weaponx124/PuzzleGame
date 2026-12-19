class_name Swing
extends PuzzlePart
## Something on a hinge that swings when used: a painting, a cupboard door, a flap. It turns
## around its own origin (put the origin on the hinge) by `open_degrees`. Click toggles it,
## dragging sideways swings it, a nudge step opens (+) or closes (-) it.

signal opened

@export var open_degrees := Vector3(0, 80, 0)
@export var duration := 0.6
## Set (for good) the first time it opens.
@export var open_flag: StringName
@export var sfx_open: StringName = &"slide"

var is_open := false
var _rest := Vector3.ZERO
var _tween: Tween
var _drag := 0.0


func _init() -> void:
	require_inspect = false
	prompt = "Swing open"


func _ready() -> void:
	_rest = rotation_degrees
	add_to_group(&"persist")


func save_state() -> Dictionary:
	return {"open": is_open}


func load_state(d: Dictionary) -> void:
	if bool(d.get("open", false)) != is_open:
		_set_open(not is_open, false)


func get_hint(player: Node) -> String:
	if not is_unlocked():
		return "Locked"
	return glyph(player) + ("Close" if is_open else prompt)


## Walk-mode use. (In a close-up a click is a press plus a short drag, handled by end_drag.)
func interact(player: Node) -> void:
	toggle(player)


func toggle(player: Node) -> void:
	if not can_use():
		Sfx.play_at(&"locked", self)
		if player:
			player.notify("It won't move.")
		return
	_set_open(not is_open, true)


func is_draggable() -> bool:
	return can_use()


func begin_drag(_player: Node) -> void:
	_drag = 0.0


func drag(_player: Node, delta: Vector2) -> void:
	_drag += delta.x


func end_drag(player: Node) -> void:
	if absf(_drag) < 6.0:
		toggle(player)
	elif can_use():
		_set_open(_drag > 0.0, true)


func nudge(player: Node, steps: int) -> void:
	if not can_use():
		toggle(player)
		return
	_set_open(steps > 0, true)


func _set_open(o: bool, animate: bool) -> void:
	if o == is_open:
		return
	is_open = o
	var target := _rest + (open_degrees if o else Vector3.ZERO)
	if _tween:
		_tween.kill()
	if o:
		if open_flag != &"":
			GameState.set_flag(open_flag, true)
		opened.emit()
	if not animate or not is_inside_tree():
		rotation_degrees = target
		return
	Sfx.play_at(sfx_open, self)
	_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "rotation_degrees", target, duration)
