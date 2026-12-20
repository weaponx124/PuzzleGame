class_name PressurePlate
extends Area3D
## A stepping stone or floor plate that sinks while a player stands on it. `pressed_flag`
## always equals whether it's weighted, so a FlagGate over several plates makes a "stand
## here together" puzzle. In solo, latch_in_solo makes it catch and stay down once stepped on
## (like Lever.latch_in_solo). Give it a CollisionShape3D child for the area players stand in,
## and a `Stone` child for the part that sinks.

signal changed(pressed: bool)

@export var pressed_flag: StringName
@export var latch_in_solo := true
@export var sink := 0.03
@export var stone_path: NodePath = ^"Stone"
@export var sfx_press: StringName = &"plate"
## A wrong stone: stepping on it lets the stones named here spring back up, latched or not
## (so a solo player can't simply latch every stone in turn).
@export var resets: Array[NodePath] = []
## A wrong stone also counts as a wrong try against this FlagGate's GuessGuard.
@export var wrong_gate: NodePath

var latched := false
var _sprung := false  # sprung back by a wrong stone: no latching until stepped on afresh
var is_pressed := false
var _on: Array[Node] = []
var _stone: Node3D
var _rest_y := 0.0
var _tween: Tween


func _ready() -> void:
	add_to_group(&"persist")
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	_stone = get_node_or_null(stone_path) as Node3D
	if _stone:
		_rest_y = _stone.position.y
	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)
	# Nobody is standing here when a room loads; a latched plate comes back in load_state.
	if pressed_flag != &"" and GameState.get_flag(pressed_flag):
		GameState.set_flag(pressed_flag, false)


func _on_enter(body: Node) -> void:
	if body is Player and not _on.has(body):
		_on.append(body)
		_sprung = false
		_update(true)


func _on_exit(body: Node) -> void:
	if _on.has(body):
		_on.erase(body)
		# Deferred: when the room is being unloaded, this plate is freed before it runs.
		_update.call_deferred(true)


func _update(animate: bool) -> void:
	if not is_inside_tree():
		return
	var now := latched or not _on.is_empty()
	if _sprung and _on.is_empty():
		_sprung = false
	if now and GameState.solo and latch_in_solo and not latched and not _sprung:
		latched = true
		if animate:
			Sfx.play_at(&"latch", self, -4.0)
	if now == is_pressed:
		return
	is_pressed = now
	if now and animate and not wrong_gate.is_empty():
		var gate := get_node_or_null(wrong_gate) as FlagGate
		if gate:
			gate.wrong(_on[0] if not _on.is_empty() else null)
	if now and animate:
		for path in resets:
			var other := get_node_or_null(path) as PressurePlate
			if other:
				other.unlatch()
	_move_stone(animate)
	if animate:
		Sfx.play_at(sfx_press, self, -2.0, 0.1 if now else 0.0)
	if pressed_flag != &"":
		GameState.set_flag(pressed_flag, now)
	changed.emit(now)


func _move_stone(animate: bool) -> void:
	if _stone == null:
		return
	var y := _rest_y - (sink if is_pressed else 0.0)
	if _tween:
		_tween.kill()
	if not animate or not is_inside_tree():
		_stone.position.y = y
		return
	_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_stone, "position:y", y, 0.15)


## Spring back up if nobody is standing on it.
func unlatch() -> void:
	if latched:
		latched = false
		_sprung = true
		_update(true)


func save_state() -> Dictionary:
	return {"latched": latched}


func load_state(d: Dictionary) -> void:
	latched = bool(d.get("latched", false))
	_update(false)
