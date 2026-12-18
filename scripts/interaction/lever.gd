class_name Lever
extends PuzzlePart
## Lever with a "Handle" pivot that throws around local X. Drag down to pull.
##
## spring_return = true makes it a two-person part: it only stays on while someone keeps
## holding it, so the partner has to do the other half. In solo, latch_in_solo makes it
## click into place once pulled all the way, so one person can manage.

signal switched(on: bool)

@export var throw_degrees := 70.0
@export var spring_return := false
@export var latch_in_solo := true
@export var drag_pixels := 180.0
## GameState flag kept equal to the lever's on/off state.
@export var on_flag: StringName
@export var sfx_switch: StringName = &"lever"

var amount := 0.0
var is_on := false
var latched := false
var held_by: Node = null

@onready var handle: Node3D = $Handle
var _drag_dist := 0.0
var _tween: Tween


func _init() -> void:
	prompt = "Pull"


func _ready() -> void:
	add_to_group(&"persist")


func is_draggable() -> bool:
	return can_use() and not latched


func is_hold_part() -> bool:
	return spring_return


func save_state() -> Dictionary:
	# A spring lever someone was holding is let go when the game is saved and reloaded.
	return {"amount": 0.0 if spring_return and not latched else amount, "latched": latched}


func load_state(d: Dictionary) -> void:
	latched = bool(d.get("latched", false))
	_set_amount(float(d.get("amount", 0.0)))


func get_hint(player: Node) -> String:
	if not is_unlocked():
		return "Locked"
	if latched:
		return "Latched in place"
	var m := uses_mouse(player)
	if spring_return:
		var h := "Hold click and drag down to pull" if m else "Hold (A) and push the stick down to pull"
		if Settings.hold_toggle:
			h = ("Click, drag down, click again to let go" if m else "(A), stick down, (A) again to let go")
		if GameState.solo and latch_in_solo:
			h += " (it latches)"
		return h
	return "Drag down or click to throw" if m else "(A) to throw, or hold (A) + stick"


func interact(player: Node) -> void:  # walk mode
	if not spring_return and can_use():
		_animate_to(0.0 if is_on else 1.0)


func begin_drag(player: Node) -> void:
	held_by = player
	_drag_dist = 0.0
	if _tween:
		_tween.kill()


func drag(player: Node, delta: Vector2) -> void:
	if not can_use() or latched:
		return
	_drag_dist += absf(delta.x) + absf(delta.y)
	_set_amount(clampf(amount + delta.y / drag_pixels, 0.0, 1.0))
	if spring_return and latch_in_solo and GameState.solo and amount >= 0.98:
		latched = true
		Sfx.play_at(&"latch", self)
		player.notify("Click. The lever latches.")


func end_drag(_player: Node) -> void:
	held_by = null
	if latched:
		return
	if spring_return:
		_animate_to(0.0, 0.25)
	elif _drag_dist < 6.0:
		_animate_to(0.0 if is_on else 1.0)
	else:
		_animate_to(1.0 if amount >= 0.5 else 0.0)


func nudge(_player: Node, steps: int) -> void:
	if spring_return or latched or not can_use():
		return
	_animate_to(1.0 if steps > 0 else 0.0)


func _animate_to(target: float, dur := 0.18) -> void:
	if _tween:
		_tween.kill()
	if not is_inside_tree():
		_set_amount(target)
		return
	_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_method(_set_amount, amount, target, dur)


func _set_amount(a: float) -> void:
	amount = a
	if handle:
		handle.rotation_degrees.x = throw_degrees * amount
	var on := amount >= (0.85 if is_on else 0.95)
	if on != is_on:
		is_on = on
		Sfx.play_at(sfx_switch, self)
		if on_flag != &"":
			GameState.set_flag(on_flag, on)
		switched.emit(on)
