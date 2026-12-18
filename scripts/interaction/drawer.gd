class_name Drawer
extends PuzzlePart
## Anything that slides: drawers, sliding panels, hatches. Moves its "Moving" child along
## `axis` by up to `travel`. Click to open/close, or drag (in a close-up). Can be locked
## with requires_flag.

signal opened
signal closed

@export var travel := 0.3
@export var axis := Vector3(0, 0, 1)
## Screen direction that pulls it open (down = toward you, for a drawer seen from above).
@export var drag_direction := Vector2(0, 1)
@export var drag_pixels := 220.0
@export var open_flag: StringName
@export var sfx_slide: StringName = &"slide"

var amount := 0.0
var is_open := false

@onready var moving: Node3D = $Moving
var _rest := Vector3.ZERO
var _drag_dist := 0.0
var _tween: Tween


func _init() -> void:
	prompt = "Open"


func _ready() -> void:
	_rest = moving.position
	add_to_group(&"persist")


func save_state() -> Dictionary:
	return {"amount": amount}


func load_state(d: Dictionary) -> void:
	_set_amount(float(d.get("amount", 0.0)))


func get_hint(player: Node) -> String:
	if not is_unlocked():
		return "Locked"
	return glyph(player) + ("Close" if is_open else prompt)


func interact(player: Node) -> void:  # walk mode
	_toggle(player)


func is_draggable() -> bool:
	return enabled


func begin_drag(_player: Node) -> void:
	_drag_dist = 0.0
	if _tween:
		_tween.kill()


func drag(_player: Node, delta: Vector2) -> void:
	_drag_dist += delta.length()
	if not can_use():
		return
	_set_amount(clampf(amount + delta.dot(drag_direction.normalized()) / drag_pixels, 0.0, 1.0))


func end_drag(player: Node) -> void:
	if _drag_dist < 6.0:
		_toggle(player)
	elif can_use():
		_animate_to(1.0 if amount >= 0.5 else 0.0)


func nudge(player: Node, steps: int) -> void:
	if not can_use():
		_deny(player)
		return
	_animate_to(1.0 if steps > 0 else 0.0)


func _toggle(player: Node) -> void:
	if not can_use():
		_deny(player)
		return
	_animate_to(0.0 if is_open else 1.0)


func _deny(player: Node) -> void:
	Sfx.play_at(&"locked", self)
	if player:
		player.notify("It's locked.")


func _animate_to(target: float) -> void:
	if _tween:
		_tween.kill()
	Sfx.play_at(sfx_slide, self)
	if not is_inside_tree():
		_set_amount(target)
		return
	_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_method(_set_amount, amount, target, 0.35)


func _set_amount(a: float) -> void:
	amount = a
	moving.position = _rest + axis.normalized() * travel * amount
	var o := amount >= 0.6
	if o != is_open:
		is_open = o
		if open_flag != &"":
			GameState.set_flag(open_flag, o)
		if o:
			opened.emit()
		else:
			closed.emit()
